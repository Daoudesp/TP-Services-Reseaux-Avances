# TP SMARTTECH : services réseau intégrés autour du partage SMB/Samba

Infrastructure de la PME fictive **SMARTTECH** (domaine `glsi.lan`) : DHCP, DNS, SSH, RDP, noVNC et partage de fichiers SMB/Samba, avec automatisation et tests.

## Architecture
             Internet (box)
                  |
             [enp0s8 pont]
    +-------------+--------------+
    |        srv  192.168.56.10  |
    | Kea, BIND, SSH, xrdp,      |
    | noVNC, Samba               |
    +-------------+--------------+
             [enp0s3]
                  |
     réseau isolé 192.168.56.0/24
      (Kea = seul serveur DHCP)
      /                         \
PC-WIN 192.168.56.1 cli-linux 192.168.56.50
Windows 11, partage client Linux, tests
Direction (SMB) automatisés

| Machine   | Rôle                                        | Adresse                 |
|-----------|---------------------------------------------|-------------------------|
| srv       | Kea, BIND, SSH, xrdp, noVNC, Samba          | 192.168.56.10 (fixe)    |
| PC-WIN    | Partage Windows `Direction`, client         | 192.168.56.1 (fixe)     |
| cli-linux | Client, montage permanent, tests            | 192.168.56.50 (Kea)     |

Alias DNS : `fichiers.glsi.lan` et `bureau.glsi.lan` pointent vers `srv`.
Pool DHCP : 192.168.56.100 à 192.168.56.200.

**Adaptation de l'énoncé :** les trois machines sont des VM VirtualBox sur un Mac. Le réseau « hôte uniquement » de VirtualBox impose son propre DHCP, qui entrait en conflit avec Kea. Un **réseau interne VirtualBox** isolé, en 192.168.56.0/24, le remplace. Kea n'écoute que sur `enp0s3`, jamais sur la carte en pont.

## Matrice des droits

Source de vérité : `spec/matrice-droits.yaml`.

| Utilisateur | Groupes         | projets | direction | homes          |
|-------------|-----------------|---------|-----------|----------------|
| bouki       | glsi            | lecture/écriture | aucun | son dossier |
| toto        | glsi            | lecture/écriture | aucun | son dossier |
| dg          | glsi, direction | lecture/écriture | lecture/écriture | son dossier |

## Contenu du dépôt
config/ kea, dns (named.conf.*, zones), samba (smb.conf), ssh (sshd)
spec/ matrice-droits.yaml
scripts/ configurer-samba.py (utilisateurs, groupes, comptes Samba, dossiers)
          configurer-partage.ps1 (partage Windows Direction)
          restaurer-PC.ps1 (remise en état de PC-WIN)
tests/ test-reseau.sh (point d'entrée)
          tests_matrice.py (tests générés depuis le YAML)
          tests_complements.sh (DHCP, DNS inverse, ports, chiffrement)
docs/ preuves et captures

## Sécurité

- Samba : SMB3 minimum, signature obligatoire, aucun accès invité, écoute limitée à `192.168.56.10`.
- Partage `direction` : chiffrement exigé (`server smb encrypt = required`).
- Windows : SMBv1 désactivé, signature requise, chiffrement exigé sur `Direction`, profil réseau Private, droits NTFS limités au groupe `Direction`.
- SSH : clés uniquement, mots de passe et root interdits.
- Montage permanent sur cli-linux par `pc-win.glsi.lan`, SMB 3.1.1 chiffré (`seal`), identifiants dans un fichier root en `600` hors dépôt.
- **Aucun mot de passe dans le dépôt.** Les tests lisent `~/.smb-tests` (format `utilisateur:motdepasse`, droits `600`, hors dépôt).

## Utilisation

### Appliquer la matrice (srv)
```bash
sudo python3 scripts/configurer-samba.py spec/matrice-droits.yaml
```
Le script est relançable : il crée ou met à jour sans erreur ni doublon.
*(Vérifie les arguments réels avec `python3 scripts/configurer-samba.py --help`.)*

### Partage Windows (PC-WIN, PowerShell administrateur)
```powershell
C:\Scripts\configurer-partage.ps1
```

### Lancer les tests (cli-linux)
```bash
bash ~/TP-SMARTTECH/tests/test-reseau.sh
```
Une seule commande vérifie : adresse, DNS et domaine reçus par DHCP, résolutions directes, inverses et alias, SSH par clé, ports 22, 445, 3389 et 6080, chaque ligne de la matrice (lecture, écriture, refus `ACCESS_DENIED`, homes), refus de l'accès invité et chiffrement de `direction`.

### Ajouter un utilisateur (démonstration)
1. Ajouter l'utilisateur et ses droits dans `spec/matrice-droits.yaml`.
2. Relancer `configurer-samba.py` sur srv.
3. Sur cli-linux, ajouter sa ligne `nom:motdepasse` dans `~/.smb-tests`, copier le YAML à jour, puis relancer les tests.

### Remise en état de PC-WIN (fin de TP uniquement)
```powershell
C:\Scripts\restaurer-PC.ps1
```
Supprime le partage, la règle NRPT, les règles de pare-feu de partage, `dg`, le groupe `Direction`, `C:\Partages` et l'IP fixe de la carte du TP.

## Preuve du chiffrement

Capture `tcpdump` avant/après : voir `docs/`. Le serveur exige le chiffrement (`testparm` : `server smb encrypt = required`) ; un client SMB3 le négocie automatiquement, ce que confirme le test [8].

## Limites connues

- Les tests SMB passent par l'adresse IP de srv : `smbclient` échoue avec le nom `srv.glsi.lan` (cause non élucidée). Le montage permanent, lui, utilise bien `pc-win.glsi.lan`.
- Au démarrage, Kea, BIND et Samba peuvent démarrer avant `enp0s3` : vérifier `systemctl is-active kea-dhcp4-server named smbd` et relancer si besoin.
- xrdp lance XFCE (`~/.xsession`) ; ne pas ouvrir de session graphique locale de `vboxuser` sur srv avant le RDP.
