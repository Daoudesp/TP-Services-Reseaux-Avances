# TP SMARTTECH – Intégration des services réseau et partage de fichiers

## 1. Présentation du projet

Ce projet consiste à intégrer les services réseau DHCP, DNS, SSH, RDP et VNC/noVNC autour d'un service de partage de fichiers SMB/Samba pour la PME SMARTTECH.

Le domaine utilisé est `glsi.lan`.

Les objectifs sont :
- Assurer la communication entre les machines Windows et Linux.
- Configurer les partages de fichiers.
- Gérer les droits d'accès des utilisateurs.
- Sécuriser les communications.
- Automatiser la configuration avec des scripts.
- Vérifier le fonctionnement avec des tests.

## 2. Architecture réseau

Le réseau utilise un réseau interne VirtualBox de type hôte uniquement.

| Machine | Adresse IP | Rôle |
|---|---|---|
| srv | 192.168.56.10 | Serveur Linux |
| PC-WIN | 192.168.56.1 | Client Windows 11 |
| cli-linux | 192.168.56.50 | Client Linux |

- Domaine DNS : `glsi.lan`
- Serveur DNS : `192.168.56.10`
- Réseau interne : `192.168.56.0/24`

Le serveur `srv` possède également une interface réseau en pont pour accéder à Internet. Le service Kea DHCP fonctionne uniquement sur le réseau interne.

## 3. Services réseau

### DHCP – Kea
- Réservation de l'adresse `192.168.56.50` pour `cli-linux`.
- Distribution du serveur DNS `192.168.56.10`.
- Distribution du domaine `glsi.lan`.

### DNS – BIND9
Configuration des enregistrements directs et inverses pour :
- `srv.glsi.lan`
- `pc-win.glsi.lan`
- `cli-linux.glsi.lan`

Alias configurés :
- `fichiers.glsi.lan`
- `bureau.glsi.lan`

### SSH
- Connexion par clé SSH.
- Authentification par mot de passe désactivée sur le serveur.

### RDP et VNC/noVNC
Les services d'accès distant sont accessibles à travers le nom `bureau.glsi.lan`.

### Résolution DNS sous Windows
Une règle NRPT a été configurée pour diriger les requêtes du domaine `glsi.lan` vers le serveur DNS `192.168.56.10`.

## 4. Partage de fichiers

### Windows vers Linux

Un partage Windows nommé `Direction` est configuré sur `PC-WIN`.

- Dossier partagé : `C:\Partages\Direction`
- Groupe local : `Direction`
- Utilisateur : `dg`
- Droits de partage et permissions NTFS configurés.
- SMBv1 désactivé.

Le partage est monté de façon permanente depuis `cli-linux` avec CIFS et un fichier d'identifiants protégé.

### Linux vers Windows

Le serveur `srv` utilise Samba avec trois partages :
- `projets`
- `direction`
- `homes`

## 5. Matrice des droits

| Utilisateur | Groupe(s) | projets | direction | homes |
|---|---|---|---|---|
| bouki | glsi | Lecture/écriture | Aucun accès | Dossier personnel |
| toto | glsi | Lecture/écriture | Aucun accès | Dossier personnel |
| dg | glsi, direction | Lecture/écriture | Lecture/écriture | Dossier personnel |

La matrice est définie dans `spec/matrice-droits.yaml`.

## 6. Sécurité Samba

Les paramètres de sécurité appliqués sont :
- SMB3 minimum.
- Signature SMB obligatoire.
- Chiffrement obligatoire sur le partage `direction`.
- Accès invité interdit.
- Samba limité au réseau interne.

Une capture réseau avec `tcpdump` a permis de vérifier le chiffrement des échanges sur le partage `direction`.

## 7. Automatisation

Les fichiers principaux sont :

| Fichier | Fonction |
|---|---|
| `spec/matrice-droits.yaml` | Définition des utilisateurs, groupes et droits |
| `scripts/configurer-samba.py` | Automatisation de la configuration Samba |
| `config/kea/kea-dhcp4.conf` | Configuration DHCP |
| `config/dns/named.conf.local` | Déclaration des zones DNS |
| `config/dns/db.glsi.lan` | Zone DNS directe |
| `config/dns/db.56` | Zone DNS inverse |
| `config/samba/smb.conf` | Configuration Samba |
| `config/ssh/sshd_config` | Configuration SSH |

Un script PowerShell configure le partage Windows. Un autre script permet de supprimer le partage lors de la restauration.

## 8. Tests réalisés

Les vérifications effectuées comprennent :
- Attribution de l'adresse IP par DHCP.
- Distribution du DNS et du domaine.
- Résolution DNS des machines.
- Connexion SSH par clé.
- Vérification des ports réseau.
- Accès aux partages Samba.
- Vérification des droits des utilisateurs.
- Refus de l'accès invité.
- Vérification du chiffrement du partage `direction`.
- Accès au partage Linux depuis Windows.
- Accès au service distant via `bureau.glsi.lan`.

Un script de tests est disponible dans le dossier `tests` sur la machine cliente Linux.

## 9. Versionnement Git

Le projet utilise Git pour versionner les scripts, les spécifications et les fichiers de configuration.

Les mots de passe et les fichiers contenant des identifiants confidentiels ne doivent pas être ajoutés au dépôt.

## 10. Conclusion

Ce projet permet de mettre en place un environnement réseau intégré pour SMARTTECH, avec des services DHCP, DNS, SSH et des partages de fichiers entre Windows et Linux.

La gestion des droits, la sécurisation des communications et l'automatisation facilitent l'administration du réseau.
