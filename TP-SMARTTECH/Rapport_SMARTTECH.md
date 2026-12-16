<img src="./media-smarttech/image1.png" style="width:1.14599in;height:0.71736in" /> <img src="./media-smarttech/image2.png" style="width:1.27431in;height:0.77451in" /> <img src="./media-smarttech/image3.png" style="width:1.12569in;height:0.71497in" />

**République du Sénégal**

**Ministère de l’Enseignement Supérieur, de la Recherche et de l’Innovation**

**Université Cheikh Anta Diop de Dakar**

**École Supérieure Polytechnique**

**Département Génie Informatique**

**Services Réseaux Avancés**

| **<u>TP</u> : SMARTTECH** |
|---------------------------|

Réalisé par :

**Daouda CISSE**

> **Enseignant : Dr. Keba GUEYE**

**Année Universitaire : 2026/2027**

## Sommaire

Voir les titres ci-dessous (navigation par le plan GitHub).

# 1. Introduction

## 1.1 Contexte

La PME fictive SMARTTECH exploite un petit réseau local organisé autour du domaine DNS interne glsi.lan. Les services d’infrastructure suivants ont été installés lors de travaux pratiques précédents : un serveur DHCP (Kea), un serveur DNS (BIND9), l’accès distant sécurisé SSH, le bureau à distance RDP et l’accès graphique par navigateur VNC/noVNC. Ce rapport présente le travail réalisé pour les faire fonctionner ensemble autour d’un nouveau service : le partage de fichiers SMB/CIFS, côté Windows comme côté Linux (Samba).

## 1.2 Objectifs

- Intégrer les services existants (réservation DHCP, enregistrements DNS directs et inverses, alias, accès SSH par clé, RDP et noVNC, règle NRPT sous Windows).

- Partager un dossier « Direction » depuis le poste Windows (PC-WIN) et le monter de façon permanente sur cli-linux.

- Publier depuis le serveur srv, avec Samba, les partages projets, direction et les dossiers personnels, conformément à une matrice des droits.

- Sécuriser les échanges : SMB3 au minimum, signature obligatoire, chiffrement exigé sur le partage direction, aucun accès invité, Samba limité au réseau hôte uniquement.

- Automatiser la configuration (matrice YAML, scripts) et prouver le bon fonctionnement par des tests exécutables en une seule commande.

## 1.3 Environnement et outils

**Tableau 1 :** Composants de la maquette

| **Machine** | **Système**           | **Rôle**                                                                       |
|-------------|-----------------------|--------------------------------------------------------------------------------|
| PC-WIN      | Windows 11 (portable) | Poste d’administration, serveur de partage « Direction », client SSH/RDP/noVNC |
| srv         | Ubuntu (VM serveur)   | Kea DHCP4, BIND9, Samba, OpenSSH, xrdp, noVNC                                  |
| cli-linux   | Ubuntu (VM cliente)   | Client du réseau hôte uniquement, montage CIFS, exécution des tests            |

Les outils principaux sont Kea 4, BIND9, Samba 4.23.6, OpenSSH, xrdp, TigerVNC avec noVNC, PowerShell, Python 3, Bash, tcpdump et Git.

# 2. Architecture et plan d’adressage

## 2.1 Schéma de l’architecture

Les trois machines sont reliées par un réseau « hôte uniquement » (192.168.56.0/24). Le serveur srv possède en plus une carte en pont pour l’accès à Internet ; c’est la seule carte sur laquelle aucun service de la maquette (en particulier Kea) ne doit écouter.

<img src="./media-smarttech/image4.png" title="Architecture logique de la maquette SMARTTECH" style="width:5.83333in;height:3.64583in" alt="Architecture logique de la maquette SMARTTECH" />

**Figure 1 :** Architecture logique de la maquette SMARTTECH

## 2.2 Plan d’adressage

**Tableau 2 :** Plan d’adressage du réseau 192.168.56.0/24

| **Machine**           | **Interface** | **Adresse IPv4**      | **Origine / remarque**                   |
|-----------------------|---------------|-----------------------|------------------------------------------|
| PC-WIN                | Ethernet 2    | 192.168.56.1/24       | Statique (manuelle), profil réseau Privé |
| srv                   | enp0s3        | 192.168.56.10/24      | Statique, serveur DHCP/DNS/Samba         |
| cli-linux             | enp0s3        | 192.168.56.50/24      | Réservation Kea (MAC 08:00:27:40:78:ff)  |
| Clients DHCP          | –             | 192.168.56.100 – .200 | Pool dynamique Kea, bail 3600 s          |
| Passerelle de service | –             | –                     | Aucune : réseau isolé, sans routage      |

Les paramètres DHCP distribués sont : serveur DNS 192.168.56.10 et domaine de recherche glsi.lan. Les temporisations sont : durée de bail 3600 s, renouvellement (T1) 900 s, réassociation (T2) 1800 s.

## 2.3 Plan de nommage DNS

**Tableau 3 :** Enregistrements de la zone glsi.lan

| **Nom**            | **Type** | **Valeur**    | **Résolution inverse** |
|--------------------|----------|---------------|------------------------|
| srv.glsi.lan       | A        | 192.168.56.10 | Oui                    |
| pc-win.glsi.lan    | A        | 192.168.56.1  | Oui                    |
| cli-linux.glsi.lan | A        | 192.168.56.50 | Oui                    |
| fichiers.glsi.lan  | CNAME    | srv.glsi.lan  | –                      |
| bureau.glsi.lan    | CNAME    | srv.glsi.lan  | –                      |

# 3. Intégration des services existants

## 3.1 DHCP : Kea et réservation de cli-linux

Le fichier /etc/kea/kea-dhcp4.conf limite l’écoute à la seule interface enp0s3 (réseau hôte uniquement) et déclare le sous-réseau, le pool, la réservation par adresse MAC de cli-linux et les options distribuées.

<img src="./media-smarttech/image5.png" title="Configuration Kea (début) : interface d’écoute enp0s3 et réservation" style="width:4.89583in;height:4.0625in" alt="Configuration Kea (début) : interface d’écoute enp0s3 et réservation" />

**Figure 2 :** Configuration Kea (début) : interface d’écoute enp0s3 et réservation

<img src="./media-smarttech/image6.png" title="Configuration Kea (fin) : pool, réservation et options DNS/domaine" style="width:4.89583in;height:4.0625in" alt="Configuration Kea (fin) : pool, réservation et options DNS/domaine" />

**Figure 3 :** Configuration Kea (fin) : pool, réservation et options DNS/domaine

Le fichier est validé avec kea-dhcp4 -t : le journal confirme l’écoute sur l’interface enp0s3 uniquement. Le service est ensuite redémarré et actif.

<img src="./media-smarttech/image7.png" title="Validation de la configuration (« listening on interface enp0s3 »)" style="width:4.89583in;height:3.17708in" alt="Validation de la configuration (« listening on interface enp0s3 »)" />

**Figure 4 :** Validation de la configuration (« listening on interface enp0s3 »)

<img src="./media-smarttech/image8.png" title="Redémarrage et état du service kea-dhcp4-server" style="width:4.89583in;height:3.17708in" alt="Redémarrage et état du service kea-dhcp4-server" />

**Figure 5 :** Redémarrage et état du service kea-dhcp4-server

<img src="./media-smarttech/image9.png" title="Réservation retrouvée dans /etc/kea (MAC → 192.168.56.50)" style="width:4.375in;height:3.30208in" alt="Réservation retrouvée dans /etc/kea (MAC → 192.168.56.50)" />

**Figure 6 :** Réservation retrouvée dans /etc/kea (MAC → 192.168.56.50)

Côté client, cli-linux obtient bien l’adresse réservée, le serveur DNS et le domaine par DHCP.

<img src="./media-smarttech/image10.png" title="cli-linux : adresse 192.168.56.50/24, DNS 192.168.56.10, domaine glsi.lan" style="width:4.89583in;height:3.17708in" alt="cli-linux : adresse 192.168.56.50/24, DNS 192.168.56.10, domaine glsi.lan" />

**Figure 7 :** cli-linux : adresse 192.168.56.50/24, DNS 192.168.56.10, domaine glsi.lan

<img src="./media-smarttech/image11.png" title="Adressage de cli-linux (enp0s3 = 192.168.56.50)" style="width:4.375in;height:2.84375in" alt="Adressage de cli-linux (enp0s3 = 192.168.56.50)" />

**Figure 8 :** Adressage de cli-linux (enp0s3 = 192.168.56.50)

## 3.2 DNS : zones directe et inverse, alias

Les zones glsi.lan et 56.168.192.in-addr.arpa sont contrôlées avec named-checkzone (numéro de série 2026121301). Les interrogations dig montrent que l’alias fichiers.glsi.lan pointe vers srv et que la résolution inverse de 192.168.56.50 donne cli-linux.glsi.lan.

<img src="./media-smarttech/image12.png" title="Contrôle des zones directe et inverse avec named-checkzone" style="width:4.79167in;height:3.97917in" alt="Contrôle des zones directe et inverse avec named-checkzone" />

**Figure 9 :** Contrôle des zones directe et inverse avec named-checkzone

<img src="./media-smarttech/image13.png" title="Résolution de l’alias fichiers.glsi.lan et résolution inverse" style="width:4.79167in;height:3.97917in" alt="Résolution de l’alias fichiers.glsi.lan et résolution inverse" />

**Figure 10 :** Résolution de l’alias fichiers.glsi.lan et résolution inverse

Sur cli-linux, resolvectl confirme que le serveur DNS de la liaison enp0s3 est 192.168.56.10 avec le domaine glsi.lan ; la résolution de srv.glsi.lan fonctionne (ping).

<img src="./media-smarttech/image14.png" title="cli-linux : configuration DNS (resolvectl), ping et dig" style="width:4.89583in;height:3.64583in" alt="cli-linux : configuration DNS (resolvectl), ping et dig" />

**Figure 11 :** cli-linux : configuration DNS (resolvectl), ping et dig

Sous Windows, la résolution de l’alias fichiers.glsi.lan renvoie un enregistrement CNAME vers srv.glsi.lan puis l’adresse 192.168.56.10, avec l’enregistrement SOA de la zone.

<img src="./media-smarttech/image15.png" title="PC-WIN : résolution de fichiers.glsi.lan et ping" style="width:4.89583in;height:3.375in" alt="PC-WIN : résolution de fichiers.glsi.lan et ping" />

**Figure 12 :** PC-WIN : résolution de fichiers.glsi.lan et ping

## 3.3 Règle NRPT sous Windows

La carte « hôte uniquement » de PC-WIN n’a pas de serveur DNS propre : une règle NRPT (Name Resolution Policy Table) envoie uniquement les requêtes du suffixe .glsi.lan vers 192.168.56.10, sans modifier la résolution des autres noms. La règle est créée avec Add-DnsClientNrptRule et porte le commentaire « TP SMARTTECH », ce qui permet de la retrouver et de la supprimer lors de la remise en état.

<img src="./media-smarttech/image16.png" title="PC-WIN : adresse 192.168.56.1/24 sur Ethernet 2, profil Privé, ping de srv" style="width:4.89583in;height:3.33333in" alt="PC-WIN : adresse 192.168.56.1/24 sur Ethernet 2, profil Privé, ping de srv" />

**Figure 13 :** PC-WIN : adresse 192.168.56.1/24 sur Ethernet 2, profil Privé, ping de srv

<img src="./media-smarttech/image17.png" title="Règle NRPT : espace de noms .glsi.lan → 192.168.56.10" style="width:4.89583in;height:2.05208in" alt="Règle NRPT : espace de noms .glsi.lan → 192.168.56.10" />

**Figure 14 :** Règle NRPT : espace de noms .glsi.lan → 192.168.56.10

<img src="./media-smarttech/image18.png" title="Politique NRPT effective (Get-DnsClientNrptPolicy)" style="width:4.89583in;height:2.05208in" alt="Politique NRPT effective (Get-DnsClientNrptPolicy)" />

**Figure 15 :** Politique NRPT effective (Get-DnsClientNrptPolicy)

## 3.4 SSH par clé uniquement

Le démon sshd de srv refuse toute authentification par mot de passe et la connexion directe de root ; seule l’authentification par clé publique est acceptée.

<img src="./media-smarttech/image19.png" title="Paramètres effectifs de sshd (sshd -T)" style="width:4.89583in;height:3.17708in" alt="Paramètres effectifs de sshd (sshd -T)" />

**Figure 16 :** Paramètres effectifs de sshd (sshd -T)

Depuis Windows, une clé ed25519 est générée, puis sa partie publique est installée dans ~/.ssh/authorized_keys de srv (la saisie du mot de passe n’est nécessaire qu’une seule fois, pour cette installation). La connexion en mode non interactif (BatchMode) réussit ensuite. Un essai en forçant le mot de passe est refusé (« Permission denied (publickey) »).

<img src="./media-smarttech/image20.png" title="PC-WIN : installation de la clé publique sur srv" style="width:4.89583in;height:3.35417in" alt="PC-WIN : installation de la clé publique sur srv" />

**Figure 17 :** PC-WIN : installation de la clé publique sur srv

<img src="./media-smarttech/image21.png" title="PC-WIN : connexion par clé acceptée, connexion par mot de passe refusée" style="width:4.89583in;height:2.07292in" alt="PC-WIN : connexion par clé acceptée, connexion par mot de passe refusée" />

**Figure 18 :** PC-WIN : connexion par clé acceptée, connexion par mot de passe refusée

Le même résultat est obtenu depuis cli-linux (connexion sans mot de passe avec PasswordAuthentication=no).

<img src="./media-smarttech/image22.png" title="cli-linux : connexion SSH par clé vers srv" style="width:4.375in;height:3.26042in" alt="cli-linux : connexion SSH par clé vers srv" />

**Figure 19 :** cli-linux : connexion SSH par clé vers srv

## 3.5 RDP et noVNC via bureau.glsi.lan

Le service xrdp écoute sur le port 3389 et noVNC (websockify) sur le port 6080, en relais du serveur TigerVNC local (port 5902). Les deux services sont atteints depuis Windows par le nom bureau.glsi.lan, alias de srv.

<img src="./media-smarttech/image23.png" title="srv : ports 3389 (xrdp), 6080 (websockify) et 5902 (Xtigervnc) ; unité novnc.service" style="width:4.89583in;height:3.17708in" alt="srv : ports 3389 (xrdp), 6080 (websockify) et 5902 (Xtigervnc) ; unité novnc.service" />

**Figure 20 :** srv : ports 3389 (xrdp), 6080 (websockify) et 5902 (Xtigervnc) ; unité novnc.service

<img src="./media-smarttech/image24.png" title="PC-WIN : Test-NetConnection bureau.glsi.lan sur 3389 et 6080 (TcpTestSucceeded : True)" style="width:4.89583in;height:2.5in" alt="PC-WIN : Test-NetConnection bureau.glsi.lan sur 3389 et 6080 (TcpTestSucceeded : True)" />

**Figure 21 :** PC-WIN : Test-NetConnection bureau.glsi.lan sur 3389 et 6080 (TcpTestSucceeded : True)

<img src="./media-smarttech/image25.png" title="Accès au bureau XFCE par noVNC dans le navigateur (bureau.glsi.lan:6080)" style="width:4.89583in;height:2.83333in" alt="Accès au bureau XFCE par noVNC dans le navigateur (bureau.glsi.lan:6080)" />

**Figure 22 :** Accès au bureau XFCE par noVNC dans le navigateur (bureau.glsi.lan:6080)

<img src="./media-smarttech/image26.png" title="Connexion RDP vers bureau.glsi.lan depuis PC-WIN" style="width:4.89583in;height:3.16667in" alt="Connexion RDP vers bureau.glsi.lan depuis PC-WIN" />

**Figure 23 :** Connexion RDP vers bureau.glsi.lan depuis PC-WIN

# 4. Partage Windows vers Linux : le partage « Direction »

## 4.1 Configuration sur PC-WIN

Le poste Windows héberge un partage « Direction » dont le contenu est le dossier C:\Partages\Direction. La démarche suit le principe AGDLP simplifié : un utilisateur local (dg) est membre d’un groupe local (Direction), et c’est ce groupe qui reçoit les droits.

- Création du groupe local « Direction » et de l’utilisateur local dg, membre du groupe.

- Création du dossier C:\Partages\Direction.

- Droits NTFS : le groupe Direction a le droit Modification ; SYSTEM et Administrateurs ont le contrôle total.

- Partage SMB « Direction » : accès Contrôle total accordé au groupe Direction (les restrictions fines restant portées par NTFS), chiffrement des données activé.

- Durcissement du serveur SMB : SMB1 désactivé, SMB2/3 activé, signature obligatoire.

- Pare-feu : règles du groupe « Partage de fichiers et d’imprimantes » activées sur le profil Privé uniquement (carte hôte uniquement).

<img src="./media-smarttech/image27.png" title="Membre du groupe local Direction : PC-WIN\dg" style="width:4.89583in;height:1.79167in" alt="Membre du groupe local Direction : PC-WIN\dg" />

**Figure 24 :** Membre du groupe local Direction : PC-WIN\dg

<img src="./media-smarttech/image28.png" title="Droits NTFS sur C:\Partages\Direction (icacls)" style="width:4.89583in;height:1.45833in" alt="Droits NTFS sur C:\Partages\Direction (icacls)" />

**Figure 25 :** Droits NTFS sur C:\Partages\Direction (icacls)

<img src="./media-smarttech/image29.png" title="Partage « Direction » : chemin, accès du groupe, EncryptData = True" style="width:4.89583in;height:1.76042in" alt="Partage « Direction » : chemin, accès du groupe, EncryptData = True" />

**Figure 26 :** Partage « Direction » : chemin, accès du groupe, EncryptData = True

<img src="./media-smarttech/image30.png" title="Serveur SMB de PC-WIN : SMB1 désactivé, SMB2 activé, signature requise" style="width:4.89583in;height:1.78125in" alt="Serveur SMB de PC-WIN : SMB1 désactivé, SMB2 activé, signature requise" />

**Figure 27 :** Serveur SMB de PC-WIN : SMB1 désactivé, SMB2 activé, signature requise

<img src="./media-smarttech/image31.png" title="Règles de pare-feu de partage activées sur le profil Privé" style="width:4.375in;height:2.35417in" alt="Règles de pare-feu de partage activées sur le profil Privé" />

**Figure 28 :** Règles de pare-feu de partage activées sur le profil Privé

## 4.2 Montage permanent sur cli-linux

cli-linux monte le partage par son nom DNS (pc-win.glsi.lan) et non par son adresse IP. Les identifiants ne figurent pas dans /etc/fstab : ils sont lus dans un fichier réservé à root (/root/.smbcred-direction, droits -rw-------). Le montage utilise SMB 3.1.1 avec chiffrement (option seal).

<img src="./media-smarttech/image32.png" title="Fichier d’identifiants protégé (droits 600, propriétaire root)" style="width:4.89583in;height:3.17708in" alt="Fichier d’identifiants protégé (droits 600, propriétaire root)" />

**Figure 29 :** Fichier d’identifiants protégé (droits 600, propriétaire root)

```
//pc-win.glsi.lan/Direction /mnt/direction cifs credentials=/root/.smbcred-direction,
vers=3.1.1,seal,uid=1000,gid=1000,_netdev,nofail,x-systemd.automount,
x-systemd.mount-timeout=30 0 0
```

Les options **\_netdev** et **nofail** empêchent un blocage du démarrage si PC-WIN est éteint ; **x-systemd.automount** monte le partage à la première utilisation.

<img src="./media-smarttech/image33.png" title="Entrée fstab finale, rechargement de systemd et vérification du montage (autofs + cifs vers=3.1.1, seal)" style="width:4.89583in;height:3.17708in" alt="Entrée fstab finale, rechargement de systemd et vérification du montage (autofs + cifs vers=3.1.1, seal)" />

**Figure 30 :** Entrée fstab finale, rechargement de systemd et vérification du montage (autofs + cifs vers=3.1.1, seal)

# 5. Partage Linux vers Windows : Samba sur srv

## 5.1 Comptes, groupes et dossiers

Le script configurer-samba.py crée, de façon idempotente, les groupes (glsi, direction), les utilisateurs Unix et leurs comptes Samba (bouki, toto, dg) et les dossiers /srv/samba/projets et /srv/samba/direction. Sa relance affiche « déjà présent » ou « vérifié » pour chaque élément sans rien dupliquer ni casser.

<img src="./media-smarttech/image34.png" title="Relance du script de configuration : idempotence vérifiée" style="width:4.89583in;height:3.69792in" alt="Relance du script de configuration : idempotence vérifiée" />

**Figure 31 :** Relance du script de configuration : idempotence vérifiée

<img src="./media-smarttech/image35.png" title="Comptes Samba existants (pdbedit -L) : bouki, dg, toto" style="width:4.375in;height:3.30208in" alt="Comptes Samba existants (pdbedit -L) : bouki, dg, toto" />

**Figure 32 :** Comptes Samba existants (pdbedit -L) : bouki, dg, toto

## 5.2 Partages

**Tableau 4 :** Partages Samba publiés par srv

| **Partage** | **Chemin**                         | **Principe d’accès**                                                      |
|-------------|------------------------------------|---------------------------------------------------------------------------|
| projets     | /srv/samba/projets                 | Groupe glsi : lecture et écriture                                         |
| direction   | /srv/samba/direction               | Groupe direction uniquement (valid users = @direction), chiffrement exigé |
| homes       | Dossier personnel de l’utilisateur | Accès réservé au propriétaire                                             |

<img src="./media-smarttech/image36.png" title="Définition du partage direction (testparm)" style="width:4.89583in;height:3.69792in" alt="Définition du partage direction (testparm)" />

**Figure 33 :** Définition du partage direction (testparm)

<img src="./media-smarttech/image37.png" title="Liste des partages vus par bouki (projets, direction, dossier personnel) ; SMB1 désactivé" style="width:4.89583in;height:3.17708in" alt="Liste des partages vus par bouki (projets, direction, dossier personnel) ; SMB1 désactivé" />

**Figure 34 :** Liste des partages vus par bouki (projets, direction, dossier personnel) ; SMB1 désactivé

## 5.3 Accès depuis Windows

Depuis PC-WIN, le partage projets est accessible par \\srv.glsi.lan\projets avec le compte bouki (le mot de passe est saisi de façon interactive et n’apparaît pas).

<img src="./media-smarttech/image38.png" title="PC-WIN : contenu de \\srv.glsi.lan\projets" style="width:4.89583in;height:1.33333in" alt="PC-WIN : contenu de \\srv.glsi.lan\projets" />

**Figure 35 :** PC-WIN : contenu de \\srv.glsi.lan\projets

# 6. Matrice des droits

La matrice ci-dessous résume les droits implémentés. Elle est décrite dans le fichier spec/matrice-droits.yaml, qui sert à la fois à configurer le serveur et à générer les tests.

**Tableau 5 :** Matrice des droits sur srv (RW = lecture et écriture)

| **Utilisateur**  | **Groupes**     | **projets** | **direction** | **Dossier personnel** |
|------------------|-----------------|-------------|---------------|-----------------------|
| bouki            | glsi            | RW          | Refusé        | RW (le sien)          |
| toto             | glsi            | RW          | Refusé        | RW (le sien)          |
| dg               | glsi, direction | RW          | RW            | RW (le sien)          |
| Invité (anonyme) | –               | Refusé      | Refusé        | Refusé                |

**Tableau 6 :** Droits du partage Direction hébergé sur PC-WIN

| **Sujet**               | **Droit NTFS** | **Droit de partage**             |
|-------------------------|----------------|----------------------------------|
| Groupe Direction (dg)   | Modification   | Contrôle total (filtré par NTFS) |
| SYSTEM, Administrateurs | Contrôle total | –                                |
| Autres comptes          | Aucun          | Aucun                            |

## 6.1 Preuves : accès autorisés

<img src="./media-smarttech/image39.png" title="bouki écrit dans projets (test-bouki.txt)" style="width:4.375in;height:2.84375in" alt="bouki écrit dans projets (test-bouki.txt)" />

**Figure 36 :** bouki écrit dans projets (test-bouki.txt)

<img src="./media-smarttech/image40.png" title="toto accède à projets ; accès à direction refusé" style="width:4.375in;height:2.84375in" alt="toto accède à projets ; accès à direction refusé" />

**Figure 37 :** toto accède à projets ; accès à direction refusé

<img src="./media-smarttech/image41.png" title="dg écrit dans direction (test-dg.txt)" style="width:4.375in;height:2.84375in" alt="dg écrit dans direction (test-dg.txt)" />

**Figure 38 :** dg écrit dans direction (test-dg.txt)

## 6.2 Preuves : accès refusés

<img src="./media-smarttech/image42.png" title="bouki refusé sur direction (NT_STATUS_ACCESS_DENIED)" style="width:4.375in;height:2.84375in" alt="bouki refusé sur direction (NT_STATUS_ACCESS_DENIED)" />

**Figure 39 :** bouki refusé sur direction (NT_STATUS_ACCESS_DENIED)

<img src="./media-smarttech/image43.png" title="bouki accède à son dossier personnel ; toto est refusé sur celui de bouki" style="width:4.375in;height:2.84375in" alt="bouki accède à son dossier personnel ; toto est refusé sur celui de bouki" />

**Figure 40 :** bouki accède à son dossier personnel ; toto est refusé sur celui de bouki

<img src="./media-smarttech/image44.png" title="Accès anonyme refusé sur projets ; accès nominatif fonctionnel" style="width:4.375in;height:2.84375in" alt="Accès anonyme refusé sur projets ; accès nominatif fonctionnel" />

**Figure 41 :** Accès anonyme refusé sur projets ; accès nominatif fonctionnel

# 7. Sécurité

**Tableau 7 :** Mesures de sécurité mises en œuvre

| **Exigence**                                                  | **Mise en œuvre**                                                                                                        | **Preuve**                                             |
|---------------------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------|--------------------------------------------------------|
| SMB3 minimum, SMB1 désactivé                                  | SMB1 désactivé sur PC-WIN ; client Samba : « SMB1 disabled »                                                             | Figures sur Get-SmbServerConfiguration et smbclient -L |
| Signature obligatoire                                         | RequireSecuritySignature = True côté Windows                                                                             | Figure sur le serveur SMB de PC-WIN                    |
| Chiffrement                                                   | server smb encrypt = required sur direction ; EncryptData = True sur Direction (Windows) ; option seal côté montage CIFS | Figures testparm, Get-SmbShare, mount                  |
| Aucun accès invité                                            | Accès anonyme refusé sur projets et direction                                                                            | Figure NT_STATUS_ACCESS_DENIED et tests                |
| Samba limité au réseau hôte uniquement                        | smbd écoute sur 192.168.56.10 et sur la boucle locale seulement                                                          | Figure ss -tulpn                                       |
| Pas de mot de passe dans le dépôt, les captures ou le rapport | Fichier d’identifiants en 600 hors dépôt ; mots de passe saisis de façon interactive                                     | Contrôle des captures                                  |

## 7.1 Samba limité au réseau hôte uniquement

La commande ss montre que smbd n’écoute que sur 192.168.56.10 (ports 139 et 445), sur 127.0.0.1 et sur ::1 ; il n’est donc pas joignable depuis la carte en pont (192.168.1.14).

<img src="./media-smarttech/image45.png" title="Sockets d’écoute de smbd" style="width:4.89583in;height:3.69792in" alt="Sockets d’écoute de smbd" />

**Figure 42 :** Sockets d’écoute de smbd

## 7.2 Chiffrement exigé sur direction

Le partage direction impose server smb encrypt = required. Un client qui demande le chiffrement (--client-protection=encrypt) peut y écrire ; le fichier preuve-chiffrement.txt a ainsi été déposé.

<img src="./media-smarttech/image46.png" title="Écriture dans direction avec chiffrement client exigé" style="width:4.375in;height:2.84375in" alt="Écriture dans direction avec chiffrement client exigé" />

**Figure 43 :** Écriture dans direction avec chiffrement client exigé

## 7.3 Preuve par capture réseau (tcpdump)

Pour prouver que le trafic est chiffré, une capture est lancée sur l’interface enp0s3 du serveur avec le filtre « tcp port 445 », puis relue avec tcpdump (option -r, avec -A pour afficher le contenu) pour comparer une session sans chiffrement et une session avec chiffrement.

<img src="./media-smarttech/image47.png" title="Lancement de la capture tcpdump sur le port 445" style="width:4.375in;height:3.30208in" alt="Lancement de la capture tcpdump sur le port 445" />

**Figure 44 :** Lancement de la capture tcpdump sur le port 445

Procédure : le même texte (« CONTENU-CONFIDENTIEL-SMARTTECH ») est envoyé depuis cli-linux d’abord vers le partage projets, non chiffré (capture avant.pcap), puis vers le partage direction avec chiffrement exigé (capture apres.pcap). Chaque capture est ensuite relue sur srv avec tcpdump -r -A et on compte les occurrences du texte.

```
$ echo "avant : $(sudo tcpdump -r /tmp/avant.pcap -A 2>/dev/null | grep -a -c CONTENU) occurrence(s)"
avant : 1 occurrence(s)
$ echo "apres : $(sudo tcpdump -r /tmp/apres.pcap -A 2>/dev/null | grep -a -c CONTENU) occurrence(s)"
apres : 0 occurrence(s)
$ sudo tcpdump -r /tmp/avant.pcap -A | grep -a CONTENU
...SMB@...CONTENU-CONFIDENTIEL-SMARTTECH
```

Avant : le contenu du fichier est lisible en clair dans la trame SMB. Après : le même contenu n’apparaît plus dans la capture, car la session SMB3 est chiffrée. Le chiffrement du partage direction est donc prouvé.

# 8. Automatisation

## 8.1 Matrice YAML et scripts

**Tableau 8 :** Éléments d’automatisation du dépôt

| **Élément**                       | **Rôle**                                                                                            |
|-----------------------------------|-----------------------------------------------------------------------------------------------------|
| spec/matrice-droits.yaml          | Source unique : utilisateurs, groupes, partages et droits attendus                                  |
| scripts/configurer-samba.py       | Crée groupes, utilisateurs, comptes Samba et dossiers ; idempotent                                  |
| tests/tests_matrice.py            | Génère et exécute un test par ligne de la matrice YAML                                              |
| tests/tests_complements.sh        | Tests complémentaires (DHCP, DNS inverse, alias, ports, chiffrement)                                |
| tests/test-reseau.sh              | Lanceur unique des tests, depuis cli-linux                                                          |
| C:\Scripts\configurer-partage.ps1 | Configure PC-WIN : groupe, utilisateur, dossier, droits NTFS, partage chiffré, SMB1 désactivé, NRPT |
| C:\Scripts\restaurer-PC.ps1       | Remise en état de PC-WIN à la fin du TP                                                             |

Cette organisation évite toute divergence entre la configuration et la vérification : modifier une ligne du YAML modifie à la fois ce qui est appliqué et ce qui est testé.

## 8.2 Script de remise en état de PC-WIN

À la fin du TP, le script restaurer-PC.ps1 supprime le partage, la règle NRPT portant le commentaire « TP SMARTTECH », le groupe et l’utilisateur locaux, le dossier C:\Partages, désactive les règles de partage du pare-feu et remet la carte Ethernet 2 en DHCP.

<img src="./media-smarttech/image48.png" title="Contenu du script restaurer-PC.ps1" style="width:4.89583in;height:1.72917in" alt="Contenu du script restaurer-PC.ps1" />

**Figure 45 :** Contenu du script restaurer-PC.ps1

## 8.3 Matrice des droits (extrait du fichier YAML)

```
groupes:
  - glsi
  - direction

utilisateurs:
  bouki:
    groupes:
      - glsi
  toto:
    groupes:
      - glsi
  dg:
    groupes:
      - glsi
      - direction

partages:
  projets:
    groupe: glsi
    droits:
      bouki: lecture_ecriture
      toto: lecture_ecriture
      dg: lecture_ecriture

  direction:
    groupe: direction
    droits:
      dg: lecture_ecriture
      bouki: aucun
      toto: aucun

  homes:
    droits:
      chaque_utilisateur: acces_a_son_propre_dossier
```

Le script configurer-samba.py lit ce fichier pour créer groupes, utilisateurs, comptes Samba et dossiers ; tests_matrice.py le lit aussi pour générer un test par droit déclaré.

## 8.4 Script PowerShell de configuration de PC-WIN

Le script configurer-partage.ps1 est relançable : il ne crée que ce qui manque. Le mot de passe de dg est saisi à l’exécution et n’est jamais écrit dans le fichier.

```
#Requires -RunAsAdministrator
# TP SMARTTECH - Configuration de PC-WIN (partage Direction). Relancable sans erreur.
$ErrorActionPreference = 'Stop'
$base  = 'C:\Partages\Direction'
$iface = 'Ethernet 2'

# 1. Groupe et utilisateur locaux (le mot de passe est saisi, jamais ecrit dans le script)
if (-not (Get-LocalGroup -Name 'Direction' -ErrorAction SilentlyContinue)) {
    New-LocalGroup -Name 'Direction' -Description 'Groupe Direction' | Out-Null
}
if (-not (Get-LocalUser -Name 'dg' -ErrorAction SilentlyContinue)) {
    $mdp = Read-Host 'Mot de passe du compte dg' -AsSecureString
    New-LocalUser -Name 'dg' -Password $mdp -PasswordNeverExpires | Out-Null
}
if (-not (Get-LocalGroupMember -Group 'Direction' -Member 'dg' -ErrorAction SilentlyContinue)) {
    Add-LocalGroupMember -Group 'Direction' -Member 'dg'
}

# 2. Dossier et droits NTFS (groupe Direction : Modification)
New-Item -ItemType Directory -Path $base -Force | Out-Null
icacls $base /inheritance:r | Out-Null
icacls $base /grant 'SYSTEM:(OI)(CI)F' 'BUILTIN\Administrators:(OI)(CI)F' "$env:COMPUTERNAME\Direction:(OI)(CI)M" | Out-Null

# 3. Partage SMB chiffre
if (Get-SmbShare -Name 'Direction' -ErrorAction SilentlyContinue) { Remove-SmbShare -Name 'Direction' -Force }
New-SmbShare -Name 'Direction' -Path $base -FullAccess "$env:COMPUTERNAME\Direction" -EncryptData $true | Out-Null

# 4. Serveur SMB : SMB1 desactive, signature obligatoire
Set-SmbServerConfiguration -EnableSMB1Protocol $false -EnableSMB2Protocol $true -RequireSecuritySignature $true -Force

# 5. Reseau : adresse fixe, profil Prive, pare-feu de partage (groupe Partage de fichiers et d'imprimantes)
if (-not (Get-NetIPAddress -InterfaceAlias $iface -IPAddress '192.168.56.1' -ErrorAction SilentlyContinue)) {
    Set-NetIPInterface -InterfaceAlias $iface -Dhcp Disabled
    New-NetIPAddress -InterfaceAlias $iface -IPAddress '192.168.56.1' -PrefixLength 24 | Out-Null
}
Set-NetConnectionProfile -InterfaceAlias $iface -NetworkCategory Private
Set-NetFirewallRule -Group '@FirewallAPI.dll,-28502' -Profile Private -Enabled True

# 6. Resolution des noms glsi.lan par une regle NRPT ciblee
if (-not (Get-DnsClientNrptRule | Where-Object { $_.Comment -eq 'TP SMARTTECH' })) {
    Add-DnsClientNrptRule -Namespace '.glsi.lan' -NameServers '192.168.56.10' -Comment 'TP SMARTTECH'
}
Clear-DnsClientCache
Write-Host 'PC-WIN configure.'
```

# 9. Tests automatisés et rapport de tests

Tous les tests sont lancés depuis cli-linux par une seule commande : bash ~/TP-SMARTTECH/tests/test-reseau.sh. Le script affiche « OK » ou « ECHEC » pour chaque contrôle et termine par un bilan.

**Tableau 9 :** Résultats des tests automatisés

| **N°** | **Famille**        | **Contrôle**                                                                  | **Résultat** |
|--------|--------------------|-------------------------------------------------------------------------------|--------------|
| 1      | DNS                | Résolution directe de srv, pc-win et cli-linux (.glsi.lan)                    | OK           |
| 2      | SSH                | Connexion par clé vers srv (hostname) sans mot de passe                       | OK           |
| 3      | Ports              | Ports 22 et 445 ouverts sur srv.glsi.lan                                      | OK           |
| 4      | Matrice des droits | bouki, toto et dg lisent et écrivent dans projets                             | OK           |
| 4      | Matrice des droits | dg lit et écrit dans direction                                                | OK           |
| 4      | Matrice des droits | bouki et toto refusés sur direction (ACCESS_DENIED)                           | OK           |
| 4      | Matrice des droits | bouki, toto et dg accèdent à leur dossier personnel                           | OK           |
| 4      | Matrice des droits | Accès invité refusé sur projets et direction                                  | OK           |
| 5      | DHCP               | Adresse 192.168.56.50 (réservation), DNS reçu 192.168.56.10, domaine glsi.lan | OK           |
| 6      | DNS                | Inverses 192.168.56.10, .1 et .50 ; alias fichiers et bureau → srv            | OK           |
| 7      | Ports              | RDP (3389) et noVNC (6080) joignables                                         | OK           |
| 8      | Chiffrement        | Chiffrement exigé sur direction ; accès avec chiffrement accepté              | OK           |
| Bilan  | –                  | 0 échec                                                                       | OK           |

<img src="./media-smarttech/image49.png" title="Exécution des tests (début) : DNS, SSH, ports, droits des partages générés depuis le YAML" style="width:4.89583in;height:3.17708in" alt="Exécution des tests (début) : DNS, SSH, ports, droits des partages générés depuis le YAML" />

**Figure 46 :** Exécution des tests (début) : DNS, SSH, ports, droits des partages générés depuis le YAML

<img src="./media-smarttech/image50.png" title="Exécution des tests (suite) : droits, accès invité, DHCP, DNS inverse et alias" style="width:4.89583in;height:3.17708in" alt="Exécution des tests (suite) : droits, accès invité, DHCP, DNS inverse et alias" />

**Figure 47 :** Exécution des tests (suite) : droits, accès invité, DHCP, DNS inverse et alias

<img src="./media-smarttech/image51.png" title="Exécution des tests (fin) : ports RDP/noVNC, chiffrement et bilan « 0 ECHEC(S) »" style="width:4.89583in;height:3.17708in" alt="Exécution des tests (fin) : ports RDP/noVNC, chiffrement et bilan « 0 ECHEC(S) »" />

**Figure 48 :** Exécution des tests (fin) : ports RDP/noVNC, chiffrement et bilan « 0 ECHEC(S) »

Une série de tests manuels équivalents a également été exécutée depuis cli-linux avec smbclient : accès au partage projets, accès au partage direction avec dépôt de fichier, et refus de bouki sur direction.

<img src="./media-smarttech/image52.png" title="Test intermédiaire : partages projets et direction, refus de bouki" style="width:4.89583in;height:3.17708in" alt="Test intermédiaire : partages projets et direction, refus de bouki" />

**Figure 49 :** Test intermédiaire : partages projets et direction, refus de bouki

# 10. Gestion de version (Git)

Les fichiers de configuration, les scripts, la matrice des droits, les tests et le README sont versionnés avec Git sur la branche master. Trois commits successifs retracent l’avancement : configuration Samba et matrice, configurations DHCP/DNS/Samba/SSH, puis tests automatisés et README. L’arbre de travail est propre (« nothing to commit »). Aucun mot de passe n’est stocké dans le dépôt.

<img src="./media-smarttech/image53.png" title="Historique Git du dépôt TP-SMARTTECH" style="width:4.89583in;height:3.17708in" alt="Historique Git du dépôt TP-SMARTTECH" />

**Figure 50 :** Historique Git du dépôt TP-SMARTTECH

# 11. Difficultés rencontrées et enseignements

- **Montage par adresse puis par nom.** Le montage CIFS a d’abord été réalisé avec l’adresse IP de PC-WIN pour valider la chaîne SMB3 chiffrée, puis remplacé par le nom pc-win.glsi.lan une fois la résolution DNS opérationnelle (règle NRPT et alias).

- **Démarrage et disponibilité de PC-WIN.** Un poste portable peut être éteint : les options \_netdev, nofail et x-systemd.automount évitent un blocage du démarrage de cli-linux.

- **Profil réseau Windows.** La carte hôte uniquement était d’abord classée en réseau Public, ce qui bloquait les règles de partage ; elle a été passée en profil Privé.

- **Cohérence entre configuration et tests.** Générer les tests depuis le fichier YAML évite d’oublier une ligne de la matrice lors d’une modification.

- **Secrets.** Les mots de passe sont saisis de manière interactive ou stockés dans un fichier en 600 hors dépôt, et les captures ont été vérifiées pour n’en montrer aucun.

## Conclusion

Le TP a permis de faire coopérer DHCP, DNS, SSH, RDP et noVNC autour d’un service de partage de fichiers SMB dans les deux sens : Windows vers Linux avec le partage Direction monté en permanence, et Linux vers Windows avec Samba. Les exigences de sécurité (SMB3, signature, chiffrement, absence d’accès invité, écoute limitée au réseau hôte uniquement) sont en place, la configuration est automatisée à partir d’une matrice unique, et la suite de tests exécutée depuis cli-linux se termine avec 0 échec. Le poste Windows peut être remis en état grâce au script dédié.

Une amélioration possible serait d’intégrer les comptes à un annuaire (Samba AD ou LDAP) plutôt que de gérer des comptes locaux sur chaque machine.

# Annexe A. Éléments complémentaires

## A.1 Adressage des interfaces de srv

<img src="./media-smarttech/image54.png" title="Interfaces de srv (enp0s3 en hôte uniquement, enp0s8 en pont)" style="width:4.375in;height:2.84375in" alt="Interfaces de srv (enp0s3 en hôte uniquement, enp0s8 en pont)" />

**Figure 51 :** Interfaces de srv (enp0s3 en hôte uniquement, enp0s8 en pont)

# Annexe B. Références

- Documentation Kea DHCP : kea.readthedocs.io

- Documentation BIND 9 : bind9.readthedocs.io

- Documentation Samba (smb.conf) : samba.org

- Microsoft Learn : Add-DnsClientNrptRule, New-SmbShare, Set-SmbServerConfiguration

- Énoncé du TP SMARTTECH
