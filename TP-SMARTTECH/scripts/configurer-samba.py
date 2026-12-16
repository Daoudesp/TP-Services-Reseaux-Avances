#!/usr/bin/env python3

import yaml
import subprocess
import pwd
import grp
import os

FICHIER = "/home/vboxuser/TP-SMARTTECH/spec/matrice-droits.yaml"

with open(FICHIER, "r") as fichier:
    matrice = yaml.safe_load(fichier)

def executer(command):
    subprocess.run(command, check=True)

# 1. Création des groupes
for groupe in matrice["groupes"]:
    executer(["groupadd", "-f", groupe])
    print(f"Groupe vérifié : {groupe}")

# 2. Création des utilisateurs et affectation aux groupes
for utilisateur, informations in matrice["utilisateurs"].items():

    try:
        pwd.getpwnam(utilisateur)
        print(f"Utilisateur déjà présent : {utilisateur}")
    except KeyError:
        executer(["useradd", "-m", "-s", "/bin/bash", utilisateur])
        print(f"Utilisateur créé : {utilisateur}")

    for groupe in informations["groupes"]:
        executer(["usermod", "-aG", groupe, utilisateur])

# 3. Création et configuration des dossiers partagés
for partage, informations in matrice["partages"].items():

    if partage == "homes":
        continue

    chemin = f"/srv/samba/{partage}"
    groupe = informations["groupe"]

    os.makedirs(chemin, exist_ok=True)
    executer(["chown", f"root:{groupe}", chemin])
    executer(["chmod", "2770", chemin])

    print(f"Dossier configuré : {chemin}")

# 4. Vérification des comptes Samba
print("\nVérification des comptes Samba :")

resultat = subprocess.run(
    ["pdbedit", "-L"],
    capture_output=True,
    text=True
)

for utilisateur in matrice["utilisateurs"]:
    if any(ligne.startswith(utilisateur + ":")
           for ligne in resultat.stdout.splitlines()):
        print(f"{utilisateur} : compte Samba présent")
    else:
        print(f"{utilisateur} : compte Samba manquant")

print("\nConfiguration terminée.")
