#!/usr/bin/env python3

import getpass
import os
import subprocess
import sys

import yaml

SPEC = sys.argv[1] if len(sys.argv) > 1 else "spec/matrice-droits.yaml"
PWFILE = "/root/.tp-smarttech-passwords"      # HORS dépôt, chmod 600
PERM = {"rw": "rwx", "r": "r-x"}


def sh(cmd, inp=None):
    return subprocess.run(cmd, input=inp, text=True, capture_output=True)


def must(cmd, inp=None):
    r = sh(cmd, inp)
    if r.returncode != 0:
        sys.exit(f"ERREUR {' '.join(cmd)} : {r.stderr.strip()}")
    return r


def load_pw():
    d = {}
    if os.path.exists(PWFILE):
        for line in open(PWFILE):
            line = line.rstrip("\n")
            if ":" in line:
                u, p = line.split(":", 1)
                d[u] = p
    return d


def save_pw(d):
    fd = os.open(PWFILE, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as f:
        for u, p in d.items():
            f.write(f"{u}:{p}\n")
    os.chmod(PWFILE, 0o600)


if os.geteuid() != 0:
    sys.exit("Lancez le script avec sudo")

spec = yaml.safe_load(open(SPEC))
pw = load_pw()
managed = set(spec["groups"])

# Groupes
for g in spec["groups"]:
    if sh(["getent", "group", g]).returncode != 0:
        must(["groupadd", g])
        print(f"+ groupe {g} créé")

# Utilisateurs, groupes d'appartenance, comptes Samba
for u in spec["users"]:
    name = u["name"]
    if sh(["id", "-u", name]).returncode != 0:
        must(["useradd", "-m", "-s", "/usr/sbin/nologin", name])
        print(f"+ utilisateur {name} créé")
    os.chmod(f"/home/{name}", 0o700)

    # Les groupes de la matrice sont exacts ; les autres groupes sont conservés
    current = set(must(["id", "-nG", name]).stdout.split())
    wanted = (current - managed) | set(u["groups"])
    if wanted != current:
        must(["usermod", "-G", ",".join(sorted(wanted)), name])
        print(f"~ groupes de {name} : {', '.join(u['groups'])}")

    # Mot de passe : fichier d'abord, sinon saisie au clavier
    if name not in pw:
        pw[name] = getpass.getpass(f"Mot de passe Samba pour {name} : ")
        save_pw(pw)
        print(f"+ mot de passe de {name} enregistré dans {PWFILE}")

    # Toujours appliqué : le fichier fait foi, relancer ne crée aucun doublon
    must(["smbpasswd", "-a", "-s", name], inp=f"{pw[name]}\n{pw[name]}\n")
    print(f"= compte Samba {name}")

# Partages : dossiers et droits (ACL POSIX remises à zéro, le YAML fait foi)
for share, cfg in spec["shares"].items():
    path = cfg["path"]
    os.makedirs(path, exist_ok=True)
    must(["chown", "root:root", path])
    os.chmod(path, 0o770)
    must(["setfacl", "-b", path])
    for g, access in cfg["access"].items():
        must(["setfacl", "-m", f"g:{g}:{PERM[access]}", path])
        must(["setfacl", "-d", "-m", f"g:{g}:{PERM[access]}", path])
    print(f"= partage {share} : {path} {cfg['access']}")

print("Terminé.")