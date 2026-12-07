#!/usr/bin/env python3
"""
cde-pfbackup : sauvegarde automatisée de la configuration pfSense.
Centre de divertissement de l'Estrie, tâche T5.1 (Fp8). Exécuté sur ctrl-iac.

  POO ................. Configuration, Source (SourceSSH, SourceFichier),
                        Sauvegarde, Depot, Comparateur, Planificateur, Application
  Config interactive .. menu (sans argument) et commande « configurer »
  Exécution différée .. cron (récurrent) et at (une seule fois)
  Journal ............. ~/.local/state/cde-pfbackup/journal.log

Python 3.10+, bibliothèque standard seulement.
"""
import argparse
import hashlib
import json
import logging
import logging.handlers
import os
import shlex
import shutil
import subprocess
import sys
import xml.etree.ElementTree as ET
from abc import ABC, abstractmethod
from dataclasses import asdict, dataclass
from datetime import datetime
from pathlib import Path

NOM = "cde-pfbackup"
FICHIER_CONFIG = Path.home() / ".config" / NOM / "config.json"
FICHIER_JOURNAL = Path.home() / ".local" / "state" / NOM / "journal.log"
log = logging.getLogger(NOM)


class ErreurSauvegarde(Exception):
    pass


def configurer_journal(silencieux: bool) -> None:
    FICHIER_JOURNAL.parent.mkdir(parents=True, exist_ok=True)
    fichier = logging.handlers.RotatingFileHandler(
        FICHIER_JOURNAL, maxBytes=1_000_000, backupCount=5, encoding="utf-8")
    fichier.setFormatter(logging.Formatter("%(asctime)s [%(levelname)s] %(message)s"))
    log.addHandler(fichier)
    if not silencieux:
        log.addHandler(logging.StreamHandler())
    log.setLevel(logging.INFO)


@dataclass
class Configuration:
    hote: str = "10.10.20.1"
    port: int = 22
    utilisateur: str = "admin"
    cle_ssh: str = str(Path.home() / ".ssh" / "pfsense_sauvegarde")
    dossier: str = str(Path.home() / "sauvegardes-pfsense")
    conserver: int = 30
    horaire_cron: str = "0 2 * * *"

    QUESTIONS = {"hote": "Adresse de pfSense", "port": "Port SSH",
                 "utilisateur": "Utilisateur SSH", "cle_ssh": "Clé SSH privée",
                 "dossier": "Dossier des sauvegardes",
                 "conserver": "Nombre de sauvegardes à conserver",
                 "horaire_cron": "Horaire cron (min h jour mois jour_sem)"}

    @classmethod
    def charger(cls) -> "Configuration":
        if FICHIER_CONFIG.exists():
            return cls(**json.loads(FICHIER_CONFIG.read_text(encoding="utf-8")))
        return cls()

    def assistant(self) -> None:
        print("\n=== Configuration (Entrée = garder la valeur) ===")
        for champ, question in self.QUESTIONS.items():
            actuel = getattr(self, champ)
            while True:
                reponse = input(f"{question} [{actuel}] : ").strip() or str(actuel)
                if not isinstance(actuel, int) or reponse.isdigit():
                    break
                print("  Il faut un nombre entier.")
            setattr(self, champ, int(reponse) if isinstance(actuel, int) else reponse)
        if len(self.horaire_cron.split()) != 5 or self.conserver < 1:
            print("Configuration refusée : horaire cron à 5 champs et au moins 1 copie.")
            return
        FICHIER_CONFIG.parent.mkdir(parents=True, exist_ok=True)
        FICHIER_CONFIG.write_text(json.dumps(asdict(self), indent=2), encoding="utf-8")
        log.info("Configuration enregistrée dans %s", FICHIER_CONFIG)


# --- Sources : d'où vient le config.xml (polymorphisme) ---------------------
class Source(ABC):
    @abstractmethod
    def recuperer(self) -> bytes: ...


class SourceSSH(Source):
    def __init__(self, cfg: Configuration):
        self.cfg = cfg

    def __str__(self):
        return f"ssh {self.cfg.utilisateur}@{self.cfg.hote}"

    def recuperer(self) -> bytes:
        cmd = ["ssh", "-i", self.cfg.cle_ssh, "-p", str(self.cfg.port),
               "-o", "BatchMode=yes", "-o", "ConnectTimeout=10",
               f"{self.cfg.utilisateur}@{self.cfg.hote}", "cat /cf/conf/config.xml"]
        try:
            res = subprocess.run(cmd, capture_output=True, timeout=60)
        except subprocess.TimeoutExpired:
            raise ErreurSauvegarde(f"pfSense ({self.cfg.hote}) ne répond pas.")
        if res.returncode != 0:
            raise ErreurSauvegarde(f"SSH a échoué : {res.stderr.decode(errors='replace').strip()}")
        return res.stdout


class SourceFichier(Source):
    """Pour les tests, ou un config.xml exporté à la main depuis l'interface web."""

    def __init__(self, chemin: str):
        self.chemin = Path(chemin)

    def __str__(self):
        return f"fichier {self.chemin}"

    def recuperer(self) -> bytes:
        try:
            return self.chemin.read_bytes()
        except OSError as e:
            raise ErreurSauvegarde(str(e))


# --- Sauvegardes ---------------------------------------------------------------
def valider_xml(contenu: bytes) -> str | None:
    """Retourne None si le contenu est un config.xml pfSense, sinon la raison."""
    try:
        racine = ET.fromstring(contenu)
    except ET.ParseError as e:
        return f"XML invalide ({e})"
    return None if racine.tag == "pfsense" else f"racine <{racine.tag}> au lieu de <pfsense>"


class Sauvegarde:
    def __init__(self, chemin: Path):
        self.chemin = chemin
        self.nom = chemin.stem.removeprefix("config-")
        self.empreinte_fichier = chemin.with_suffix(".sha256")

    def contenu(self) -> bytes:
        return self.chemin.read_bytes()

    def empreinte(self) -> str:
        return hashlib.sha256(self.contenu()).hexdigest()

    def verifier(self) -> str | None:
        """Retourne None si la copie est intacte, sinon la raison."""
        if not self.empreinte_fichier.exists():
            return "empreinte absente"
        if self.empreinte_fichier.read_text().split()[0] != self.empreinte():
            return "empreinte différente : fichier modifié ou corrompu"
        return valider_xml(self.contenu())

    def resume(self) -> str:
        racine = ET.fromstring(self.contenu())
        return (f"{len(racine.findall('filter/rule'))} règles, "
                f"{len(racine.findall('aliases/alias'))} alias")


class Depot:
    """Le dossier des sauvegardes : ajout sans doublon, rétention, recherche."""

    def __init__(self, cfg: Configuration):
        self.dossier = Path(cfg.dossier).expanduser()
        self.conserver = cfg.conserver

    def lister(self) -> list[Sauvegarde]:
        return [Sauvegarde(p) for p in sorted(self.dossier.glob("config-*.xml"))]

    def trouver(self, nom: str) -> Sauvegarde:
        for s in reversed(self.lister()):
            if nom in ("derniere", s.nom):
                return s
        raise ErreurSauvegarde(f"Sauvegarde introuvable : {nom}")

    def ajouter(self, contenu: bytes) -> Sauvegarde | None:
        if raison := valider_xml(contenu):
            raise ErreurSauvegarde(f"Configuration reçue invalide : {raison}")
        self.dossier.mkdir(parents=True, exist_ok=True)
        os.chmod(self.dossier, 0o700)  # config.xml contient des secrets
        empreinte = hashlib.sha256(contenu).hexdigest()
        anciennes = self.lister()
        if anciennes and anciennes[-1].empreinte() == empreinte:
            return None  # identique à la précédente
        s = Sauvegarde(self.dossier / f"config-{datetime.now():%Y%m%d-%H%M%S}.xml")
        s.chemin.write_bytes(contenu)
        s.empreinte_fichier.write_text(f"{empreinte}  {s.chemin.name}\n")
        os.chmod(s.chemin, 0o600)
        for vieille in self.lister()[:-self.conserver]:
            vieille.chemin.unlink()
            vieille.empreinte_fichier.unlink(missing_ok=True)
            log.info("Rétention : %s supprimée.", vieille.nom)
        return s


class Comparateur:
    """Liste les règles de pare-feu et alias ajoutés, retirés ou modifiés."""

    @staticmethod
    def _elements(contenu: bytes) -> dict[str, str]:
        racine = ET.fromstring(contenu)
        bout = lambda n: " ".join(f"{e.tag}={e.text}" if e.text else e.tag for e in n) if n is not None else "?"
        elements = {}
        for i, r in enumerate(racine.findall("filter/rule")):
            elements[f"règle {r.findtext('tracker') or i}"] = (
                f"{r.findtext('type', 'pass')} {r.findtext('interface')} "
                f"{bout(r.find('source'))} -> {bout(r.find('destination'))} "
                f"« {r.findtext('descr', '')} »" + (" [désactivée]" if r.find("disabled") is not None else ""))
        for a in racine.findall("aliases/alias"):
            elements[f"alias {a.findtext('name')}"] = a.findtext("address", "")
        return elements

    @classmethod
    def comparer(cls, avant: bytes, apres: bytes) -> list[str]:
        a, b = cls._elements(avant), cls._elements(apres)
        lignes = [f"  + {b[k]}" for k in b if k not in a]
        lignes += [f"  - {a[k]}" for k in a if k not in b]
        lignes += [f"  ~ {k} : {a[k]}  =>  {b[k]}" for k in b if k in a and a[k] != b[k]]
        return lignes


# --- Exécution différée --------------------------------------------------------
class Planificateur:
    MARQUEUR = f"# {NOM}"

    def __init__(self):
        script = shlex.quote(str(Path(__file__).resolve()))
        self.commande = f"{shlex.quote(sys.executable)} {script} sauvegarder --silencieux"

    def _crontab(self) -> list[str]:
        res = subprocess.run(["crontab", "-l"], capture_output=True, text=True)
        return [l for l in res.stdout.splitlines() if self.MARQUEUR not in l]

    def installer(self, horaire: str) -> None:
        lignes = self._crontab() + [f"{horaire} {self.commande} >/dev/null 2>&1 {self.MARQUEUR}"]
        subprocess.run(["crontab", "-"], input="\n".join(lignes) + "\n", text=True, check=True)
        log.info("Sauvegarde planifiée avec cron : « %s ».", horaire)

    def retirer(self) -> None:
        subprocess.run(["crontab", "-"], input="\n".join(self._crontab()) + "\n", text=True, check=True)
        log.info("Planification cron retirée.")

    def une_fois(self, quand: str) -> None:
        res = subprocess.run(["at", quand], input=self.commande + "\n", capture_output=True, text=True)
        if res.returncode != 0:
            raise ErreurSauvegarde(f"at a refusé « {quand} » : {res.stderr.strip()}")
        log.info("Sauvegarde unique planifiée avec at : %s", quand)


# --- Application -----------------------------------------------------------------
class Application:
    def __init__(self, cfg: Configuration, source: Source):
        self.cfg, self.source = cfg, source
        self.depot = Depot(cfg)
        self.planif = Planificateur()

    def sauvegarder(self) -> int:
        log.info("Sauvegarde depuis %s", self.source)
        try:
            precedente = (self.depot.lister() or [None])[-1]
            nouvelle = self.depot.ajouter(self.source.recuperer())
        except ErreurSauvegarde as e:
            log.error("ÉCHEC : %s", e)
            return 1
        if nouvelle is None:
            log.info("Aucun changement depuis %s.", precedente.nom)
            return 0
        log.info("Sauvegarde %s enregistrée (%s).", nouvelle.nom, nouvelle.resume())
        if precedente:
            changements = Comparateur.comparer(precedente.contenu(), nouvelle.contenu())
            for ligne in changements or ["  (changement hors règles et alias)"]:
                log.info(ligne)
        return 0

    def lister(self) -> int:
        for s in self.depot.lister():
            print(f"  {s.nom}   {s.resume()}")
        return 0

    def verifier(self) -> int:
        erreurs = 0
        for s in self.depot.lister():
            raison = s.verifier()
            print(f"  {'ÉCHEC' if raison else 'OK   '}  {s.nom}  {raison or ''}")
            erreurs += bool(raison)
        log.info("Vérification d'intégrité : %d copie(s) en erreur.", erreurs)
        return 1 if erreurs else 0

    def comparer(self, a: str, b: str = "derniere") -> int:
        sa, sb = self.depot.trouver(a), self.depot.trouver(b)
        print(f"{sa.nom} -> {sb.nom}")
        print("\n".join(Comparateur.comparer(sa.contenu(), sb.contenu())) or "  Aucune différence.")
        return 0

    def menu(self) -> int:
        actions = {
            "1": ("Sauvegarder maintenant", self.sauvegarder),
            "2": ("Lister les sauvegardes", self.lister),
            "3": ("Vérifier l'intégrité", self.verifier),
            "4": ("Comparer avec la dernière", lambda: self.comparer(input("Nom de la sauvegarde : "))),
            "5": ("Planifier (cron)", lambda: self.planif.installer(self.cfg.horaire_cron)),
            "6": ("Planifier une seule fois (at)", lambda: self.planif.une_fois(input("Quand ? (ex. 23:30) : "))),
            "7": ("Retirer la planification", self.planif.retirer),
            "8": ("Modifier la configuration", self.cfg.assistant),
        }
        while True:
            print(f"\n=== {NOM} : pfSense {self.cfg.hote} ===")
            for cle, (libelle, _) in actions.items():
                print(f"  {cle}) {libelle}")
            choix = input("  q) Quitter\nChoix : ").strip().lower()
            if choix == "q":
                return 0
            try:
                actions[choix][1]()
            except KeyError:
                print("Choix invalide.")
            except ErreurSauvegarde as e:
                log.error("%s", e)


def main() -> int:
    p = argparse.ArgumentParser(prog=NOM, description="Sauvegarde de pfSense. Sans commande : menu.")
    p.add_argument("commande", nargs="?", choices=["configurer", "sauvegarder", "lister", "verifier",
                                                   "comparer", "planifier", "une-fois", "retirer"])
    p.add_argument("arguments", nargs="*", help="comparer : NOM [NOM] ; une-fois : QUAND")
    p.add_argument("--source-fichier", metavar="XML", help="lire un config.xml local (tests)")
    p.add_argument("--silencieux", action="store_true", help="journal seulement (cron)")
    args = p.parse_args()
    if args.commande in ("comparer", "une-fois") and not args.arguments:
        p.error(f"{args.commande} demande un argument")
    configurer_journal(args.silencieux)

    cfg = Configuration.charger()
    if args.commande == "configurer":
        cfg.assistant()
        return 0
    source = SourceFichier(args.source_fichier) if args.source_fichier else SourceSSH(cfg)
    app = Application(cfg, source)
    try:
        match args.commande:
            case None: return app.menu()
            case "sauvegarder": return app.sauvegarder()
            case "lister": return app.lister()
            case "verifier": return app.verifier()
            case "comparer": return app.comparer(*args.arguments[:2])
            case "planifier": app.planif.installer(cfg.horaire_cron)
            case "une-fois": app.planif.une_fois(" ".join(args.arguments))
            case "retirer": app.planif.retirer()
    except ErreurSauvegarde as e:
        log.error("%s", e)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
