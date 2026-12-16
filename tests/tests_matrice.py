import sys, os, subprocess, tempfile, yaml

fichier, serveur, creds = sys.argv[1:4]
mdp = dict(l.strip().split(":", 1) for l in open(creds) if ":" in l)
with open(fichier) as f:
    matrice = yaml.safe_load(f)
open("/tmp/smb-test.txt", "w").write("test\n")
erreurs = 0

def smb(user, partage, cmd, chiffre=False):
    with tempfile.NamedTemporaryFile("w", delete=False) as t:
        t.write(f"username={user}\npassword={mdp[user]}\n")
    args = ["smbclient", f"//{serveur}/{partage}", "-A", t.name, "-m", "SMB3", "-c", cmd]
    if chiffre:
        args.append("--client-protection=encrypt")
    try:
        r = subprocess.run(args, capture_output=True, text=True, timeout=60)
        return r.returncode, r.stdout + r.stderr
    except subprocess.TimeoutExpired:
        return 99, "TIMEOUT"
    finally:
        os.unlink(t.name)

def verdict(ok, texte):
    global erreurs
    print(("OK : " if ok else "ECHEC : ") + texte)
    if not ok:
        erreurs += 1

for partage, conf in matrice["partages"].items():
    if partage == "homes":
        continue
    chiffre = (partage == "direction")
    for user, droit in conf.get("droits", {}).items():
        nom = f"test-{user}.tmp"
        rc_l, out_l = smb(user, partage, "ls", chiffre)
        rc_e, out_e = smb(user, partage, f"put /tmp/smb-test.txt {nom}; rm {nom}", chiffre)
        ecr_ok = rc_e == 0 and "NT_STATUS" not in out_e
        if droit == "lecture_ecriture":
            verdict(rc_l == 0, f"{user} lit {partage}")
            verdict(ecr_ok, f"{user} ecrit dans {partage}")
        elif droit == "lecture":
            verdict(rc_l == 0, f"{user} lit {partage}")
            verdict(not ecr_ok, f"{user} ne peut pas ecrire dans {partage}")
        elif droit == "aucun":
            verdict(rc_l != 0 and "NT_STATUS_ACCESS_DENIED" in out_l,
                    f"{user} refuse sur {partage} (ACCESS_DENIED)")
        else:
            verdict(False, f"droit inconnu '{droit}' pour {user}/{partage}")

for user in matrice["utilisateurs"]:
    rc, out = smb(user, user, "ls")
    verdict(rc == 0, f"{user} accede a son home")

for partage in matrice["partages"]:
    if partage == "homes":
        continue
    r = subprocess.run(["smbclient", f"//{serveur}/{partage}", "-N", "-m", "SMB3", "-c", "ls"],
                       capture_output=True, text=True, timeout=60)
    verdict(r.returncode != 0, f"acces invite refuse sur {partage}")

sys.exit(1 if erreurs else 0)
