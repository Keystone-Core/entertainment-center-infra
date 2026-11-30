# Deploying Services on k3s

`k3s01` runs a single-node Kubernetes cluster (k3s), installed by the `k3s` Ansible role ([`ansible/k3s.yml`](../../ansible/k3s.yml)). This guide explains how to run a service on it and publish it over HTTPS through `proxy01`.

Every service in the [network log](../10-network-log.md) already has its own VM. Run a service on k3s only if it isn't planned on a VM, or after agreeing with the owner of that service.

Today the cluster runs one application: the centre's public website, in the `web` namespace ([`k8s/web/`](../../k8s/web/), described in its [README](../../k8s/web/README.md)). ctrl-iac backs up its database and posters every night (`ansible/sauvegarde-site.yml`).

## The cluster

| Item          | Value                                                                                  |
| ------------- | -------------------------------------------------------------------------------------- |
| Node          | `k3s01` (VM 2031), `10.10.20.31`, 4 vCPU, 8 GB RAM, 64 GB disk                          |
| Version       | k3s `v1.36.5+k3s1` (`k3s_version` in the role defaults)                                 |
| API           | `https://10.10.20.31:6443`                                                             |
| kubectl       | `/usr/local/bin/kubectl` and `/root/.kube/config` on `ctrl-iac`                         |
| Ingress       | Traefik 3.7 (k3s's bundled chart), IngressClass `traefik` (default), listening on `10.10.20.31:80` and `:443` |
| Storage       | StorageClass `local-path` (default), volumes stored on `k3s01` in `/var/lib/rancher/k3s/storage` |
| Load balancer | ServiceLB, which opens `LoadBalancer` ports on `10.10.20.31`                           |
| Helm          | Built-in Helm controller (`HelmChart` resources), no `helm` CLI needed                 |
| Other parts   | CoreDNS, metrics-server (`kubectl top`), flannel for the pod network (`10.42.0.0/16`)   |

## How a request reaches a service

```mermaid
flowchart LR
    user[Browser] -- "HTTPS 443" --> proxy01["proxy01<br>Caddy"]
    proxy01 -- "HTTP 80" --> traefik["k3s01<br>Traefik"]
    traefik -- "Ingress host" --> svc[Service]
    svc --> pod[Pod]
```

Caddy on `proxy01` handles TLS and forwards the request to Traefik on port 80, keeping the original `Host` header. Traefik picks the Ingress whose `host` matches it and sends the request to that Ingress's Service. Every service on k3s therefore shares the same upstream, and only the hostname tells them apart.

Firewall rule 4 allows only `proxy01` to reach port 80 on `k3s01` from the other VLANs (see section 10.2 of the network log). Inside VLAN 20, traffic doesn't go through fw01 and `k3s01` has no host firewall, so the other VLAN 20 hosts can still reach port 80 directly. Ingresses don't need TLS: Caddy already handles it.

ServiceLB forwards the requests to Traefik with the node's address, so an application sees every client as `10.42.0.1`. Read the client's real address from the `X-Forwarded-For` header that Caddy and Traefik add.

## Getting a shell with kubectl

kubectl is set up on `ctrl-iac` by the `k3s` role. From VLAN 10 or the Xray VPN, SSH straight to it; otherwise go through the Proxmox host ([details](terraform-and-ansible.md#reaching-it)):

```bash
ssh root@10.10.10.20          # ctrl-iac, from VLAN 10 or the VPN
# or: ssh root@10.85.2.127, then pct exec 110 -- bash -l
kubectl get nodes
```

The kubeconfig holds the cluster admin key. Never copy it into the repository or paste it anywhere.

## Workflow

The workflow is the same as for Terraform: edit the manifests on your own computer, push them, then pull and apply them from `ctrl-iac`. Keep one file per service in `k8s/` at the root of the repository, for example `k8s/whoami.yaml`.

```bash
cd /root/entertainment-center-infra && git pull
kubectl apply -f k8s/<service>.yaml
```

`kubectl apply` is idempotent: running it again applies only what changed in the file.

A service that needs more than manifests, such as application code or an SQL schema, gets its own folder instead: `k8s/<service>/`, with a `kustomization.yaml` that lists the manifests and turns the other files into ConfigMaps. Apply the whole folder with `kubectl apply -k k8s/<service>/`. [`k8s/web/`](../../k8s/web/) is a complete example: a PHP site with a MariaDB database, a Secret, two volumes and two Ingresses.

## Deploying a service

This example deploys [`traefik/whoami`](https://hub.docker.com/r/traefik/whoami), a tiny web server that echoes the request back. It's a good way to check the whole path before deploying a real application.

### 1. Write the manifest

`k8s/whoami.yaml`:

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: whoami
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: whoami
  namespace: whoami
spec:
  replicas: 1
  selector:
    matchLabels:
      app: whoami
  template:
    metadata:
      labels:
        app: whoami
    spec:
      containers:
        - name: whoami
          image: traefik/whoami:v1.12.0
          ports:
            - containerPort: 80
---
apiVersion: v1
kind: Service
metadata:
  name: whoami
  namespace: whoami
spec:
  selector:
    app: whoami
  ports:
    - port: 80
      targetPort: 80
---
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: whoami
  namespace: whoami
spec:
  ingressClassName: traefik
  rules:
    - host: whoami.divertissementestrie.ca   # the name proxy01 serves
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: whoami
                port:
                  number: 80
```

| Object     | Role                                                                                 |
| ---------- | ------------------------------------------------------------------------------------ |
| Namespace  | Groups everything that belongs to the service. Deleting it deletes all of it.       |
| Deployment | Runs the container and restarts it if it fails.                                      |
| Service    | Gives the pods a stable address inside the cluster. Its `selector` must match the pod labels. |
| Ingress    | Tells Traefik which hostname goes to the Service.                                    |

Pin image versions (`v1.12.0`, not `latest`) so a restart never pulls a different version than the one you tested.

### 2. Apply it

On `ctrl-iac`:

```bash
kubectl apply -f k8s/whoami.yaml
kubectl -n whoami get pods,svc,ingress
```

Wait until the pod is `Running` and `1/1` ready.

### 3. Test it directly

The firewall only lets `proxy01` reach Traefik's port 80, so test it from `k3s01` itself, through SSH from `ctrl-iac`:

```bash
ssh -i ~/.ssh/ansible_cde ansible@10.10.20.31 curl -s -H 'Host: whoami.divertissementestrie.ca' http://127.0.0.1/
```

Or stay on `ctrl-iac` and use HTTPS: rule 1 lets VLAN 10 reach `k3s01` on 443, where Traefik answers with its own self-signed certificate, hence `-k`:

```bash
curl -k --resolve whoami.divertissementestrie.ca:443:10.10.20.31 https://whoami.divertissementestrie.ca/
```

whoami answers with the request it received. A `404 page not found` means that Traefik found no route for that hostname (see [Troubleshooting](#troubleshooting)).

### 4. Publish it through proxy01

Add the site to `caddy_sites` in [`ansible/inventory/host_vars/proxy01.yml`](../../ansible/inventory/host_vars/proxy01.yml), with Traefik as upstream, like `www` and `phpmyadmin`:

```yaml
  - nom: whoami
    upstream: 10.10.20.31:80
    reseaux: *vlans_internes
```

Then add the internal DNS records and run `caddy.yml`, as described in [publishing services with Caddy](publishing-services-with-caddy.md#publishing-a-service). `k3s01` is already in `SERVICES_HTTP` and port 80 in `PORTS_HTTP`, so the firewall needs no change.

Caddy passes the `Host` header through by default, so the Ingress `host` must be exactly the name of the Caddy site (`whoami.divertissementestrie.ca`). An Ingress can list a second, internal name too, as `k8s/web` does with `web.cde.lan`.

## Keeping data

A container's file system is erased whenever the pod is recreated. To keep data, request a volume with a PersistentVolumeClaim (PVC) and mount it in the container:

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: data
  namespace: myapp
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 5Gi
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: myapp
  namespace: myapp
spec:
  replicas: 1
  strategy:
    type: Recreate                  # never run two copies on the same data
  selector:
    matchLabels:
      app: myapp
  template:
    metadata:
      labels:
        app: myapp
    spec:
      containers:
        - name: myapp
          image: <image>:<version>
          volumeMounts:
            - name: data
              mountPath: /data
      volumes:
        - name: data
          persistentVolumeClaim:
            claimName: data
```

- The volume is a folder on the disk of `k3s01`. It isn't replicated, and VM 2031 isn't backed up (Proxmox has no backup job, and Veeam doesn't cover it): back the data up yourself, as `ansible/sauvegarde-site.yml` does for the website.
- `local-path` doesn't enforce the requested size: a volume can grow until the 64 GB disk of `k3s01` is full.
- The `local-path` reclaim policy is `Delete`: deleting the PVC, or the namespace that contains it, permanently deletes the data.
- The PVC stays `Pending` until a pod uses it. This is normal.

## Passwords and other secrets

Never commit a password to the repository. Create the Secret directly in the cluster from `ctrl-iac`, without leaving the value in the shell history:

```bash
read -rs DB_PASSWORD
kubectl -n myapp create secret generic myapp-db --from-literal=password="$DB_PASSWORD"
unset DB_PASSWORD
```

Then read it from the manifest:

```yaml
          env:
            - name: DB_PASSWORD
              valueFrom:
                secretKeyRef:
                  name: myapp-db
                  key: password
```

The Secret exists only in the cluster. Mention its name in a comment in the manifest so the next person knows to create it.

## Installing a Helm chart

Many applications are distributed as Helm charts. k3s installs them itself from a `HelmChart` resource, which goes in `k8s/` like any other manifest:

```yaml
apiVersion: helm.cattle.io/v1
kind: HelmChart
metadata:
  name: <app>
  namespace: kube-system
spec:
  repo: <chart repository URL>
  chart: <chart name>
  version: <chart version>
  targetNamespace: <app>
  createNamespace: true
  valuesContent: |-
    # the chart's values, as in a values.yaml file
```

- k3s runs the installation in a `helm-install-<app>` job. Follow it with `kubectl -n kube-system logs -f job/helm-install-<app>`.
- Changing `valuesContent` or `version` and applying the file again upgrades the release.
- Deleting the `HelmChart` uninstalls the release.

Most charts have an `ingress` section in their values. Set its class to `traefik` and its host to the name served by `proxy01`.

## Services that don't use HTTP

An Ingress only carries HTTP. For another protocol, use a Service of type `LoadBalancer`: ServiceLB then opens the port on `10.10.20.31`.

```yaml
apiVersion: v1
kind: Service
metadata:
  name: myapp
  namespace: myapp
spec:
  type: LoadBalancer
  selector:
    app: myapp
  ports:
    - port: 5000
      targetPort: 5000
      protocol: TCP
```

Ports 80, 443 and 6443 are already used. A new port also needs a firewall rule, and it must be added to the [network log](../10-network-log.md) in the same commit.

## Updating and removing a service

| Task                     | Command                                                         |
| ------------------------ | --------------------------------------------------------------- |
| Change the configuration | Edit the file, push, pull, then `kubectl apply -f k8s/<service>.yaml` |
| Upgrade the application  | Change the image tag, then apply the file again                 |
| Restart the pods         | `kubectl -n <namespace> rollout restart deployment/<name>`       |
| Remove the service       | `kubectl delete -f k8s/<service>.yaml` (this also deletes its volumes) |

## Troubleshooting

Start with `kubectl -n <namespace> get pods` and `kubectl -n <namespace> describe pod <pod>`: the events at the bottom of `describe` usually give the cause.

| Symptom                                   | Likely cause and check                                                                 |
| ----------------------------------------- | -------------------------------------------------------------------------------------- |
| Pod stays `Pending`                       | Its PVC can't be created, or the node is out of CPU or memory. Read the events.        |
| `ErrImagePull` or `ImagePullBackOff`      | Wrong image name or tag, or `k3s01` can't reach the registry on the Internet.          |
| `CrashLoopBackOff`                        | The application itself fails. Read `kubectl -n <namespace> logs <pod> --previous`.     |
| `curl` returns `404 page not found`       | No Ingress matches the `Host` header, or the Service has no ready pod. Check `kubectl get ingress -A` and `kubectl -n <namespace> get endpointslices`. |
| `curl` returns `502 Bad Gateway`          | The Service's `targetPort` doesn't match the port the container listens on.            |
| Works with `curl`, not through `proxy01`  | Check the Caddy site block, the DNS record and firewall rule 4.                         |
