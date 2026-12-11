# Linux hosts from the network log (docs/10-network-log.md).
#
# VLAN 20 is untagged on vmbr1, so its hosts have no `vlan`. Hosts in
# another VLAN set `vlan` to its tag. The gateway and DNS server are fw01's
# address in the host's subnet (.1), computed from `ip` in vms.tf.
#
# The VM ID is the VLAN number followed by the last octet of the planned
# address (voip01, 10.10.20.20 -> 2020), so it never has to change.
#
# Hosts run Debian 13 unless they set `debian = 12`.
locals {
  vms = {
    pc-salle-01 = {
      vm_id       = 2051
      description = "Poste de projection, salle 1 (Jellyfin en kiosque)"
      ip          = "10.10.20.51"
      planned     = "10.10.20.51 (VLAN 20)"
      cores       = 2
      memory      = 4096
      disk        = 16
    }
    pc-salle-02 = {
      vm_id       = 2052
      description = "Poste de projection, salle 2 (Jellyfin en kiosque)"
      ip          = "10.10.20.52"
      planned     = "10.10.20.52 (VLAN 20)"
      cores       = 2
      memory      = 4096
      disk        = 16
    }
    # FreePBX 17 only supports Debian 12.
    voip01 = {
      vm_id       = 2020
      description = "FreePBX IP telephony (Asterisk)"
      ip          = "10.10.20.20"
      planned     = "10.10.20.20 (VLAN 20)"
      debian      = 12
      cores       = 2
      memory      = 4096
      disk        = 32
    }
    web01 = {
      vm_id       = 2021
      description = "LAMP web development server"
      ip          = "10.10.20.21"
      planned     = "10.10.20.21 (VLAN 20)"
      cores       = 2
      memory      = 2048
      disk        = 16
    }
    mon01 = {
      vm_id       = 2022
      description = "Netdata monitoring"
      ip          = "10.10.20.22"
      planned     = "10.10.20.22 (VLAN 20)"
      cores       = 2
      memory      = 2048
      disk        = 16
    }
    k3s01 = {
      vm_id       = 2031
      description = "Kubernetes (k3s)"
      ip          = "10.10.20.31"
      planned     = "10.10.20.31 (VLAN 20)"
      cores       = 4
      memory      = 8192
      disk        = 64
    }
    media01 = {
      vm_id       = 2040
      description = "Jellyfin, Radarr, Sonarr, Prowlarr, qBittorrent"
      ip          = "10.10.20.40"
      planned     = "10.10.20.40 (VLAN 20)"
      cores       = 4
      memory      = 4096
      disk        = 32
      media_disk  = 250
    }
    dash01 = {
      vm_id       = 2041
      description = "Homarr dashboard"
      ip          = "10.10.20.41"
      planned     = "10.10.20.41 (VLAN 20)"
      cores       = 2
      memory      = 2048
      disk        = 8
    }
    mqtt01 = {
      vm_id       = 6010
      description = "Mosquitto MQTT broker (TLS)"
      ip          = "10.10.60.10"
      vlan        = 60
      planned     = "10.10.60.10 (VLAN 60)"
      cores       = 1
      memory      = 512
      disk        = 4
    }
    proxy01 = {
      vm_id       = 8010
      description = "Caddy reverse proxy (HTTPS)"
      ip          = "10.10.80.10"
      vlan        = 80
      planned     = "10.10.80.10 (VLAN 80)"
      cores       = 1
      memory      = 512
      disk        = 4
    }
    game01 = {
      vm_id       = 8020
      description = "AMP game server panel"
      ip          = "10.10.80.20"
      vlan        = 80
      planned     = "10.10.80.20 (VLAN 80)"
      cores       = 4
      memory      = 16384
      disk        = 100
    }
  }
}
