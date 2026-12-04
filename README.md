<img src="media/media/image1.png" style="width:1.14599in;height:0.71736in" /> <img src="media/media/image2.png" style="width:1.27431in;height:0.77451in" /> <img src="media/media/image3.png" style="width:1.12569in;height:0.71497in" />

**République du Sénégal**

**Ministère de l’Enseignement Supérieur, de la Recherche et de l’Innovation**

**Université Cheikh Anta Diop de Dakar**

**École Supérieure Polytechnique**

**Département Génie Informatique**

**Services Réseaux Avancés**

<table>
<colgroup>
<col style="width: 100%" />
</colgroup>
<thead>
<tr class="header">
<th><p><strong><u>Rapports de travaux pratiques</u></strong></p>
<p><strong>Partie I :</strong> Mise en place du protocole SSH</p>
<p><strong>Partie II :</strong> Configuration et utilisation de Remote Desktop Protocol (RDP)</p>
<p><strong>Partie III :</strong> Configuration et Utilisation de VNC et NoVNC</p>
<p><strong>Partie IV :</strong> Déploiement d’un serveur DHCP Kea</p></th>
</tr>
</thead>
<tbody>
</tbody>
</table>

Réalisé par :

**Daouda CISSE**

> **Enseignant : Dr. Keba GUEYE**

**Année Universitaire : 2026/2027**

**PARTIE I  
Mise en place du protocole SSH**

**1. Introduction générale :**

L’administration à distance des systèmes est une tâche quotidienne pour un administrateur réseau. Les protocoles historiques comme Telnet, FTP ou rlogin font transiter identifiants et données **en clair** : toute personne capable d’écouter le réseau peut les intercepter. Le protocole **SSH (Secure Shell)** répond à ce problème en établissant un canal chiffré, authentifié et protégé contre l’altération entre deux machines.

Ce rapport présente les manipulations réalisées dans le cadre du TP « Mise en place du protocole SSH » du cours Services Réseaux Avancés (L3 GLSI, 2026-2027). Il suit l’ordre du sujet : installation du serveur SSH, connexion depuis un client, authentification par clés et enfin tunnels SSH (redirection locale de port) appliqués à un serveur web Apache et à une base de données MariaDB. Les résultats présentés proviennent exclusivement des captures d’écran réalisées pendant le TP, sur une machine Ubuntu et sur un Mac.

# 2. Environnement de travail et architecture réseau :

## 2.1 Machines utilisées :

Le sujet prévoit deux machines reliées par le réseau, sous Linux ou Windows. Dans ce TP, le serveur est une machine virtuelle Ubuntu et le client est un Mac. Les adresses IP relevées sur les captures diffèrent de celles de l’exemple du professeur (192.168.1.169 et 192.168.1.168), qui n’ont servi que de référence.

**Le serveur** est une machine virtuelle VirtualBox sous Ubuntu 26.04.1 LTS « Resolute » (noyau Linux 7.0.0-43-generic). Son nom d’hôte est Daouda, le compte utilisé est vboxuser et son adresse IP est 192.168.1.19 sur l’interface enp0s3. Son interpréteur de commandes est bash 5.3.9. Elle héberge le serveur OpenSSH (sshd), le serveur web Apache2 et la base de données MariaDB 11.8.6.

**Le client** est un Mac sous macOS, dont le nom d’hôte est également Daouda. Le compte utilisé est air, l’adresse IP est 192.168.1.17 et l’interpréteur de commandes est zsh. Il fournit les clients ssh, scp et mariadb, ainsi que le navigateur Safari utilisé pour tester le tunnel web.

Le serveur et le client appartiennent au même réseau local 192.168.1.x, ce qui permet la communication directe sur le port 22 sans routage particulier.

## 2.2 Architecture et rôles :

<img src="media/media/image4.png" title="Figure 2" style="width:5.41667in;height:2.33333in" alt="Architecture du TP : le client macOS atteint les services Apache et MariaDB d’Ubuntu à travers un tunnel SSH." />

**Figure 1 :** Architecture du TP : le client macOS atteint les services Apache et MariaDB d’Ubuntu à travers un tunnel SSH.

# 3. Déroulement des manipulations :

## 3.1 Étape 1 – Installation du serveur SSH :

### 3.1.1 Notions de base :

**SSH** est un protocole de la couche application qui fonctionne sur TCP, par défaut sur le **port 22**. Il repose sur une architecture client-serveur : le **serveur SSH** est un démon (sshd) qui écoute les connexions entrantes et authentifie les utilisateurs ; le **client SSH** (commande ssh) initie la connexion. Une fois la session négociée, tout le trafic est chiffré. **OpenSSH** est l’implémentation libre de référence, fournie sur Ubuntu par le paquet openssh-server.

### 3.1.2 Installation et vérification du paquet :

**Objectif.** disposer d’un serveur SSH opérationnel sur la machine Ubuntu.

Le paquet openssh-server est vérifié à l'aide du gestionnaire de paquets apt afin de confirmer sa présence. sur u.<img src="media/media/image5.png" style="width:3.84892in;height:2.23681in" />

**Figure 2 :** Vérification du paquet openssh-server avec apt policy sur Ubuntu.

**Résultat et interprétation.** la ligne Installed: 1:10.2p1-2ubuntu3.8 confirme que le paquet est installé, en version OpenSSH 10.2p1. La version installée est identique à la version candidate (Candidate) : le paquet est à jour par rapport aux dépôts resolute-updates et resolute-security.

### 3.1.3 Activation et démarrage du service :

**Objectif.** faire démarrer sshd automatiquement au démarrage du système, puis le lancer immédiatement.

**Principe technique.** Ubuntu utilise systemd pour gérer les services. enable crée les liens qui lancent le service au démarrage ; start le lance dans la session en cours.

<img src="media/media/image6.png" style="width:3.74101in;height:2.51736in" />

**Figure 3 :** Activation du service avec sudo systemctl enable ssh (demande du mot de passe sudo).

Le message « Synchronizing state of ssh.service with SysV service script… » est normal : systemd synchronise son état avec le script d’initialisation SysV du paquet en appelant systemd-sysv-install enable ssh. La commande se termine sans erreur.

<img src="media/media/image7.png" style="width:4.22292in;height:2.4964in" />

**Figure 4 :** Démarrage du service et contrôle de son état avec service ssh status.

**Résultat et interprétation.** le statut indique Loaded … enabled; preset: enabled, donc le démarrage automatique est bien actif, et Active: active (running) depuis le 18/11/2026 à 17:06:46 UTC, donc le démon tourne (processus principal sshd, PID 1364). Les journaux confirment Server listening on 0.0.0.0 port 22 (IPv4) et Server listening on :: port 22 (IPv6). La mention TriggeredBy: ssh.socket signale que, sur cette version d’Ubuntu, le service est aussi relié à une unité socket systemd. L’indication « 0 of 10-100 startups » correspond au compteur de connexions non authentifiées en cours (paramètre MaxStartups).

### 3.1.4 Vérification de l’ouverture du port 22 :

**Objectif.** confirmer que le serveur écoute bien sur le port 22.

<img src="media/media/image8.png" style="width:3.61111in;height:2.23022in" />

**Figure 5 :** Résultat de netstat -anp \| grep -w 22 : le port 22 est en écoute en IPv4 et en IPv6.

**Résultat et interprétation.** deux lignes à l’état LISTEN apparaissent : tcp 0.0.0.0:22 (toutes les interfaces IPv4) et tcp6 :::22 (IPv6). Le serveur accepte donc des connexions SSH sur toutes ses interfaces. La colonne du processus affiche - et un avertissement précise que les informations sur les processus non possédés ne sont visibles que pour root : la commande a été lancée sans sudo, ce qui n’empêche pas la vérification du port.

## 3.2 Étape 2 – Connexion SSH depuis le client :

**Objectif.** Établir une connexion à distance avec le serveur Ubuntu depuis une autre machine, en utilisant le protocole SSH.

**Principe technique.** Le client SSH, installé sur le Mac, contacte le serveur Ubuntu à son adresse IP 192.168.1.19, sur le port TCP 22, qui est le port par défaut de SSH. La commande utilisée respecte la syntaxe indiquée dans le sujet : ssh username@adresse_ip_du_serveur

La commande exécutée depuis le terminal du Mac est donc :

ssh vboxuser@192.168.1.19

Le serveur demande ensuite le mot de passe du compte distant afin de vérifier l'identité de l'utilisateur et d'autoriser l'accès. Après validation du mot de passe, une session distante sécurisée est établie.

<img src="media/media/image9.png" style="width:3.5161in;height:3.7482in" />

**Figure 6 :** Connexion SSH du Mac vers le serveur Ubuntu avec authentification par mot de passe.

**Résultat et interprétation.** L'affichage de la demande de mot de passe (vboxuser@192.168.1.19's password:), suivi du message Welcome to Ubuntu 26.04.1 LTS, confirme que l'authentification a réussi et que la connexion SSH est établie. Le prompt vboxuser@Daouda:~\$ indique que les commandes saisies depuis le terminal du Mac sont désormais exécutées dans l'environnement du serveur Ubuntu.

Le message Last login fournit des informations sur la précédente connexion au compte. Le message Script started, output log file is .../intervention.log provient d'un mécanisme de journalisation configuré sur le serveur et ne constitue pas une erreur SSH.

## 3.3 Étape 3 – Configuration des clés SSH :

### 3.3.1 Notions de base :

L’**authentification par clés** repose sur la cryptographie asymétrique. L’utilisateur génère une **paire de clés** : la **clé privée** (id_rsa), qui doit rester secrète sur sa machine, et la **clé publique** (id_rsa.pub), qui peut être librement distribuée. La clé publique est inscrite dans le fichier ~/.ssh/authorized_keys du compte cible. À la connexion, le serveur soumet un défi que seul le détenteur de la clé privée correspondante peut résoudre : la clé privée ne circule jamais sur le réseau et aucun mot de passe n’est demandé. Cette méthode est plus robuste qu’un mot de passe face aux attaques par force brute.

Le sujet propose les algorithmes **RSA** et **Ed25519** ; ce TP utilise RSA. Le protocole **SCP (Secure Copy)** sert au transfert des fichiers : il s’appuie sur SSH et chiffre donc aussi bien l’authentification que les données transférées.

### 3.3.2 Génération de la paire de clés sur Ubuntu :

**Objectif.** créer une paire de clés sur la machine serveur, comme demandé par le sujet.

<img src="media/media/image10.png" style="width:3.66875in;height:2.10791in" />

**Figure 7 :** Génération de la paire de clés RSA sur Ubuntu avec ssh-keygen -t rsa.

**Résultat et interprétation.** l’outil propose l’emplacement par défaut /home/vboxuser/.ssh/id_rsa, puis demande une passphrase (optionnelle) saisie sans écho. Il confirme l’enregistrement de la clé privée dans id_rsa et de la clé publique dans id_rsa.pub, affiche l’empreinte SHA256 de la clé et son « randomart » (représentation graphique de l’empreinte, utile pour la comparer visuellement). L’en-tête \[RSA 3072\] confirme le type et la taille de la clé.

### 3.3.3 Vérification des fichiers générés :

<img src="media/media/image11.png" style="width:3.27255in;height:1.82014in" />

**Figure 8 :** Le dossier caché .ssh apparaît dans le répertoire personnel (ls -a).

<img src="media/media/image12.png" style="width:3.42431in;height:1.88489in" />

**Figure 9 :** Contenu du dossier ~/.ssh sur Ubuntu.

La présence de id_rsa et id_rsa.pub confirme la génération de la paire de clés.

### 3.3.4 Copie de la clé publique d’Ubuntu vers le Mac avec SCP :

**Objectif.** transférer la clé publique du serveur vers l’autre machine. Cette étape suppose que le Mac accepte les connexions SSH (activation de la « Connexion à distance », voir la section 5).

<img src="media/media/image13.png" style="width:3.13611in;height:2.23741in" />

**Figure 10 :** Transfert de id_rsa.pub d’Ubuntu vers le Mac avec scp.

**Résultat et interprétation.** comme il s’agit de la première connexion à 192.168.1.17, le message The authenticity of host … can’t be established présente l’empreinte ED25519 de l’hôte. Après la réponse yes, l’hôte est ajouté à known_hosts (« Permanently added »), puis le mot de passe du compte air est demandé. La ligne finale id_rsa.pub 100% 569 indique que le fichier de 569 octets a été entièrement transféré. À ce stade, l’authentification se fait donc encore par mot de passe.

<img src="media/media/image14.png" style="width:3.76806in;height:1.8705in" />

**Figure 11 :** Contrôle sur le Mac : le fichier id_rsa.pub est présent dans le répertoire personnel (ls).

### 3.3.5 Enregistrement de la clé publique d’Ubuntu dans authorized_keys du Mac :

**Objectif et principe.** autoriser le compte air du Mac à accepter les connexions authentifiées par la clé privée d’Ubuntu. Il suffit d’ajouter la clé publique reçue à la fin de ~/.ssh/authorized_keys.

<img src="media/media/image15.png" style="width:3.86615in;height:1.5036in" />

**Figure 12 :** Ajout de la clé publique d’Ubuntu à authorized_keys et réglage des permissions sur le Mac.

### 3.3.6 Test de connexion par clé (Ubuntu vers Mac)  :

**Objectif.** vérifier que la connexion s’établit sans mot de passe.

<img src="media/media/image16.png" style="width:3.66181in;height:2.20144in" />

**Figure 13 :** Connexion d’Ubuntu vers le Mac par clé : aucune demande de mot de passe.

**Résultat et interprétation.** la commande est suivie immédiatement de la ligne Last login: Wed Nov 18 17:22:36 2026, de la bannière d’accueil personnalisée du Mac, puis du prompt air@Daouda ~ % (interpréteur zsh de macOS). Aucune invite de mot de passe n’apparaît : l’authentification par clé publique a réussi. La La comparaison avec la capture du transfert SCP (figure 10), qui demandait le mot de passe, montre bien l'effet de la configuration des clés..

## 4. Étape 4 – Tunnel SSH en ligne de commande :

### 4.1 Notions de base :

Un **tunnel SSH** encapsule le trafic d’un autre protocole dans une connexion SSH chiffrée. La **redirection locale de port** (option -L) ouvre un port d’écoute sur le client : toute connexion à ce port est transportée par SSH jusqu’au serveur, qui la relaie vers une machine et un port de destination. Le trafic est ainsi chiffré entre le client et le serveur, et seul le port 22 est utilisé sur le réseau. Sa syntaxe générale est :

> ssh -L \[adresse_locale:\]port_local:hôte_destination:port_destination utilisateur@serveur_ssh

L’hôte de destination est résolu **du point de vue du serveur SSH** : 127.0.0.1 désigne donc le serveur lui-même, et non le client.

Deux services sont utilisés pour les tests. **HTTP** est le protocole du Web : il transporte les pages en clair, ce qui justifie le recours à un tunnel. **Apache2** est le serveur web installé sur Ubuntu, qui écoute sur le port 80 et sert une page d’accueil par défaut. **MariaDB** est un système de gestion de bases de données relationnelles (dérivé de MySQL) qui écoute par défaut sur le port 3306 ; son protocole n’est pas chiffré par défaut non plus.

**4.2 Tunnel vers le serveur web Apache :**

**Objectif.** accéder depuis le Mac à la page web d’Apache2, hébergée sur Ubuntu, via le port local 1024.

<img src="media/media/image17.png" style="width:3.75417in;height:3.71942in" />

**Figure 14 :** Ouverture du tunnel sur le Mac : la session SSH est établie avec le serveur Ubuntu.

La session ouverte sur Ubuntu doit rester active : tant qu’elle l’est, le port local 1024 est relié au port 80 du serveur. Le navigateur est ensuite lancé sur le Mac pour tester la redirection.

<img src="media/media/image18.png" style="width:4.26597in;height:3.18705in" />

**Figure 15 :** Saisie de l’adresse 127.0.0.1:1024 dans la barre d’adresse du navigateur.

<img src="media/media/image19.png" style="width:4.30208in;height:3.1223in" />

**Figure 16 :** Page « Apache2 Ubuntu Default Page : It works! » affichée sur le Mac à travers le tunnel SSH.

**Résultat et interprétation.** la page d’accueil par défaut d’Apache2 s’affiche sur le Mac (titre « Apache2 Ubuntu Default Page » et message « It works! »). Cette page est servie par le serveur Apache d’Ubuntu, alors que le navigateur ne contacte que 127.0.0.1:1024 en local : la requête HTTP est donc transportée dans le tunnel SSH. La barre d’adresse compacte de Safari n’affiche ici que l’hôte ; la saisie complète avec le port apparaît sur la figure 15.

### 4.3 Tunnel vers la base de données MariaDB :

**Objectif.** se connecter depuis le Mac à MariaDB, hébergée sur Ubuntu, sans exposer directement le port 3306 sur le réseau.

<img src="media/media/image20.png" style="width:3.20144in;height:3.87677in" />

**Figure 17 :** Ouverture du tunnel 3307 → 127.0.0.1:3306 vers le serveur Ubuntu.

Le tunnel étant actif, un second terminal du Mac se connecte à MariaDB en visant le port local :

<img src="media/media/image21.png" style="width:3.85612in;height:2.56042in" />

**Figure 18 :** Connexion à MariaDB depuis le Mac à travers le tunnel SSH.

**Résultat et interprétation.** après saisie du mot de passe, le message Welcome to the MariaDB monitor s’affiche, avec l’identifiant de connexion 36 et la version du serveur 11.8.6-MariaDB-5ubuntu0.1 from Ubuntu. Le prompt MariaDB \[(none)\]\> signifie qu’aucune base n’est sélectionnée. Le client du Mac a donc bien atteint le serveur MariaDB d’Ubuntu, dont la version est celle d’Ubuntu, par le tunnel. Aucune requête SQL n’a été exécutée après la connexion : le test se limite à l’établissement de la session.

# 5. Difficultés rencontrées et solutions :

Trois difficultés ont été rencontrées au cours du TP :

**Connexion par clé publique inopérante au départ :** La clé publique n'était pas encore enregistrée dans le fichier authorized_keys du compte destinataire sur le Mac et les permissions du répertoire SSH n'étaient pas adaptées. J'ai transféré id_rsa.pub avec SCP, ajouté son contenu dans ~/.ssh/authorized_keys, puis appliqué les permissions chmod 700 ~/.ssh et chmod 600 ~/.ssh/authorized_keys sur le Mac. La connexion sans mot de passe a ensuite fonctionné.

**Erreur « Connection refused » lors du scp vers le Mac.** Le service SSH du Mac n’était pas activé : aucun processus n’écoutait sur le port 22. J’ai activé la « Connexion à distance » dans Réglages Système → Général → Partage, et le transfert a ensuite abouti.

**Accès refusé à MariaDB avec le compte root depuis le Mac.** Après vérification, la configuration d’authentification du compte root ne permet pas ce type de connexion (sur Ubuntu, root est en général lié à une authentification locale par socket Unix). J’ai donc créé un utilisateur dédié, tpuser, utilisé pour les tests.

Une dernière observation concerne l’avertissement sur l’**authenticité de l’hôte**: il s’affiche normalement à la première connexion vers une machine inconnue. Après vérification de l’empreinte, la réponse yes l’enregistre dans known_hosts et l’avertissement ne réapparaît plus.

# 6. Conclusion générale :

Ce TP a permis de mettre en œuvre l’ensemble de la chaîne SSH : installation et contrôle d’un serveur OpenSSH sur Ubuntu, connexion depuis un client macOS, authentification par clés et enfin tunnels SSH. Les captures montrent un service actif, un port 22 en écoute, un transfert scp réussi et une connexion par clé sans mot de passe, de même que l’accès à une page Apache et à une base MariaDB à travers un tunnel chiffré.

Plusieurs points techniques ont été consolidés : le rôle des permissions sur ~/.ssh et authorized_keys, la nécessité d’activer le service SSH sur chaque machine jouant le rôle de serveur, la lecture de la syntaxe -L (la destination est interprétée côté serveur) et la limite des comptes administrateurs de bases de données pour les connexions distantes. Les difficultés rencontrées, notamment l’authentification par clé, l’erreur « Connection refused » et le refus d’accès de root, ont toutes trouvé une solution.

Pour aller plus loin, on pourrait protéger la clé privée par une passphrase, préférer l’algorithme Ed25519, désactiver l’authentification par mot de passe dans sshd_config, et exécuter des requêtes SQL à travers le tunnel afin de valider complètement la chaîne de bout en bout. Ces pistes ne font pas partie des manipulations réalisées. La connexion SSH classique a été réalisée du Mac vers Ubuntu avec authentification par mot de passe, tandis que le test d'authentification par clé publique a été effectué d'Ubuntu vers le Mac, sans demande de mot de passe.

**PARTIE II  
Configuration et utilisation de Remote Desktop Protocol (RDP)**

**Introduction et objectif**

Ce TP a pour objectif de configurer et d’utiliser RDP pour accéder à distance à un ordinateur Windows de manière sécurisée. RDP fonctionne sur le modèle client-serveur : le client envoie ses saisies (clavier, souris) et le serveur renvoie l’affichage, par défaut sur le port TCP 3389. Seule une connexion réseau IP entre les deux machines est nécessaire ; Internet n’est pas indispensable.

Le rapport suit les quatre parties de l’énoncé : activation du Bureau à distance sur le serveur Windows, connexion depuis un client Windows, connexion depuis un client Linux (Remmina), puis activation du serveur RDP de VirtualBox.

## Environnement de travail

| **Élément**                 | **Détail**                                                                                         |
|-----------------------------|----------------------------------------------------------------------------------------------------|
| Serveur RDP (parties 1 à 3) | PC Windows 11 Professionnel, nom « DAOUDA », port 3389                                             |
| Réseau de test              | Point d’accès sans fil mobile du PC, réseau 192.168.137.0/24, serveur en 192.168.137.1             |
| Client Windows              | Connexion Bureau à distance (mstsc)                                                                |
| Client Linux                | Machine virtuelle Ubuntu sous VirtualBox (accès par pont), client Remmina, hébergée sur un MacBook |
| Partie 4                    | Serveur RDP de VirtualBox sur la VM Ubuntu ; le client est le PC Windows                           |

# Partie 1 : activer le Bureau à distance sur le serveur Windows

## 1. Vérification de la version de Windows

Le serveur doit être en édition Pro, Enterprise ou Education : la version Home ne peut pas servir de serveur RDP. Les informations système indiquent Windows 11 Professionnel (version 25H2), l’édition convient donc.

<img src="media/media/image22.png" title="Figure 1" style="width:4.16667in;height:2.92708in" alt="Informations système : Windows 11 Professionnel" />

Figure 1 : Informations système : Windows 11 Professionnel

## 2. Activation du Bureau à distance

Dans Paramètres \> Système \> Bureau à distance, l’option a été activée. L’authentification au niveau du réseau (NLA) est exigée, le port est 3389 et le nom du PC est DAOUDA.

<img src="media/media/image23.png" title="Figure 2" style="width:5in;height:2.63542in" alt="Bureau à distance activé sur le serveur" />

Figure 2 : Bureau à distance activé sur le serveur

L’adresse IP du serveur a été relevée avec ipconfig. Le serveur a deux adresses utiles : celle de la carte du point d’accès mobile (192.168.137.1), utilisée pour la connexion des clients, et celle de sa carte Wi-Fi (ici 10.7.5.20). Le point d’accès sans fil mobile du PC est activé et crée le réseau « DAOUDA 0877 » ; le mot de passe du réseau est masqué sur la capture.

<img src="media/media/image24.png" title="Figure 3" style="width:5in;height:2.71875in" alt="ipconfig sur le serveur : 192.168.137.1 (point d’accès mobile)" />

Figure 3 : ipconfig sur le serveur : 192.168.137.1 (point d’accès mobile)

<img src="media/media/image25.png" title="Figure 4" style="width:3.75in;height:2.91667in" alt="Point d’accès sans fil mobile activé sur le serveur" />

Figure 4 : Point d’accès sans fil mobile activé sur le serveur

## 3. Autorisation des utilisateurs

Par défaut, seuls les administrateurs peuvent se connecter en RDP. Le compte à utiliser a été ajouté dans « Utilisateurs du Bureau à distance ».

<img src="media/media/image26.png" title="Figure 5" style="width:3.33333in;height:2.97917in" alt="Utilisateurs autorisés à utiliser le Bureau à distance" />

Figure 5 : Utilisateurs autorisés à utiliser le Bureau à distance

## 4. Vérification du pare-feu

Dans le pare-feu Windows Defender avec sécurité avancée, les règles de trafic entrant « Bureau à distance - Mode utilisateur » (TCP-In et UDP-In) sont activées et autorisent le trafic sur tous les profils. La règle WebSocket (TCP-WSS) est désactivée, ce qui n’empêche pas la connexion RDP classique.

<img src="media/media/image27.png" title="Figure 6" style="width:5in;height:3.21875in" alt="Règles de trafic entrant « Bureau à distance »" />

Figure 6 : Règles de trafic entrant « Bureau à distance »

# Partie 2 : connexion au serveur depuis un client Windows

## 1. Ouverture de l’outil de connexion

L’outil « Connexion Bureau à distance » (mstsc) a été lancé sur la machine cliente windows.

## 2. Saisie des informations de connexion

L’adresse IP du serveur, 192.168.137.1, est saisie dans le champ Ordinateur, puis on clique sur Connexion.

<img src="media/media/image28.png" title="Figure 7" style="width:3.54167in;height:2.15625in" alt="Connexion Bureau à distance : saisie de l’adresse du serveur" />

Figure 7 : Connexion Bureau à distance : saisie de l’adresse du serveur

Windows signale qu’il ne peut pas vérifier l’identité de l’ordinateur distant : le certificat n’émane pas d’une autorité de certification de confiance. Le certificat est auto-signé (délivré à DAOUDA par DAOUDA, valide du 22/11/2026 au 24/05/2027), ce qui est normal pour une machine de test. On accepte avec « Oui ». En environnement réel, il faudrait vérifier l’empreinte avant d’accepter.

<img src="media/media/image29.png" title="Figure 8" style="width:3.54167in;height:3.63542in" alt="Avertissement sur le certificat du serveur" />

Figure 8 : Avertissement sur le certificat du serveur

<img src="media/media/image30.png" title="Figure 9" style="width:3.125in;height:3.94792in" alt="Détails du certificat auto-signé" />

Figure 9 : Détails du certificat auto-signé

Les informations d’identification d’un compte autorisé (adresse e-mail du compte Microsoft et mot de passe) sont ensuite demandées.

<img src="media/media/image31.png" title="Figure 10" style="width:3.54167in;height:2.78125in" alt="Saisie des identifiants" />

Figure 10 : Saisie des identifiants

## 3. Gestion des options de connexion

**Affichage :** la taille du Bureau à distance se règle avec le curseur (ici plein écran) et la profondeur de couleur est de 32 bits (qualité optimale).

<img src="media/media/image32.png" title="Figure 11" style="width:2.91667in;height:3.5625in" alt="Onglet Affichage" />

Figure 11 : Onglet Affichage

**Ressources locales :** le son, le clavier, les imprimantes et le presse-papiers sont partagés avec la session ; le bouton « Autres… » permet de partager aussi les lecteurs locaux, utile pour transférer des fichiers. Le bouton « Paramètres » règle la lecture et l’enregistrement audio.

<img src="media/media/image33.png" title="Figure 12" style="width:2.91667in;height:3.52083in" alt="Onglet Ressources locales" />

Figure 12 : Onglet Ressources locales

<img src="media/media/image34.png" title="Figure 13" style="width:3.125in;height:2.5625in" alt="Paramètres audio de l’ordinateur distant" />

Figure 13 : Paramètres audio de l’ordinateur distant

**Expérience :** la qualité est adaptée à la bande passante. Ici, la détection automatique de la qualité de la connexion est active, avec la mise en cache des bitmaps et le rétablissement de la connexion en cas d’interruption.

<img src="media/media/image35.png" title="Figure 14" style="width:2.91667in;height:3.52083in" alt="Onglet Expérience" />

Figure 14 : Onglet Expérience

## 4. Prise de contrôle à distance

Une fois connecté, le bureau du serveur s’affiche comme si l’on y était physiquement présent. Des tests ont été faits : navigateur, invite de commandes (ipconfig), Explorateur de fichiers et paramètres système.

<img src="media/media/image36.png" title="Figure 15" style="width:5in;height:2.82292in" alt="Session RDP ouverte : le bureau du serveur s’affiche chez le client" />

Figure 15 : Session RDP ouverte : le bureau du serveur s’affiche chez le client

<img src="media/media/image37.png" title="Figure 16" style="width:5in;height:3.0625in" alt="ipconfig exécuté dans la session distante" />

Figure 16 : ipconfig exécuté dans la session distante

<img src="media/media/image38.png" title="Figure 17" style="width:5in;height:2.83333in" alt="Explorateur de fichiers du serveur depuis la session" />

Figure 17 : Explorateur de fichiers du serveur depuis la session

<img src="media/media/image39.png" title="Figure 18" style="width:5in;height:3.35417in" alt="Paramètres système du serveur depuis la session" />

Figure 18 : Paramètres système du serveur depuis la session

# Partie 3 : connexion au serveur depuis un client Linux

## 1. Installation du client Remmina

Remmina et son plugin RDP ont été installés sur la VM Ubuntu :

sudo apt update && sudo apt install remmina remmina-plugin-rdp

<img src="media/media/image40.png" title="Figure 19" style="width:4.375in;height:2.84375in" alt="Installation de remmina-plugin-rdp et de ses dépendances" />

Figure 19 : Installation de remmina-plugin-rdp et de ses dépendances

## 2. Lancement de Remmina et configuration de la connexion

Un profil a été créé : protocole RDP, adresse du serveur, nom d’utilisateur et mot de passe. La première tentative utilisait l’adresse 172.20.10.2 (réseau du partage de connexion d’un téléphone) et a échoué avec « Failed to connect to the RDP server ».

<img src="media/media/image41.png" title="Figure 20" style="width:4.16667in;height:3.3125in" alt="Premier profil Remmina (serveur 172.20.10.2)" />

Figure 20 : Premier profil Remmina (serveur 172.20.10.2)

## 3. Dépannage

Le ping fonctionnait mais pas la connexion. Le diagnostic a consisté à tester le port avec nc -zv IP 3389 depuis la VM, puis Test-NetConnection localhost -Port 3389 sur Windows (TcpTestSucceeded : True, donc RDP écoute bien), puis à chercher ce qui bloquait entre les deux machines.

| **Problème observé**                         | **Cause identifiée**                                                                                            | **Solution appliquée**                                         |
|----------------------------------------------|-----------------------------------------------------------------------------------------------------------------|----------------------------------------------------------------|
| Port 3389 en timeout alors que le ping passe | Le pare-feu actif était celui d’Avast : Microsoft Defender était inactif, donc ses règles n’avaient aucun effet | Désactivation temporaire du pare-feu Avast pour le test        |
| Blocage persistant sans pare-feu             | Le partage de connexion du téléphone isole les appareils entre eux                                              | Utilisation du point d’accès mobile Windows (192.168.137.0/24) |
| Plus de connexion après redémarrage          | Le Mac s’était reconnecté à l’ancien Wi-Fi                                                                      | Reconnexion du Mac au réseau du point d’accès                  |
| Identifiants refusés                         | Avec un compte Microsoft, il faut l’adresse e-mail et le mot de passe du compte, pas le code PIN                | Saisie de l’e-mail complet et du mot de passe Microsoft        |
| Connexion coupée (« Reconnection attempt »)  | Le point d’accès Windows s’arrête quand le PC perd sa connexion                                                 | Garder le PC connecté à un réseau pendant la session           |

Le ipconfig du serveur montre bien 172.20.10.2 sur sa carte Wi-Fi et 192.168.137.1 sur la carte du point d’accès : l’adresse de la première tentative était correcte, le blocage venait du réseau.

<img src="media/media/image42.png" title="Figure 21" style="width:5in;height:2.63542in" alt="ipconfig du serveur : 172.20.10.2 (Wi-Fi) et 192.168.137.1 (point d’accès)" />

Figure 21 : ipconfig du serveur : 172.20.10.2 (Wi-Fi) et 192.168.137.1 (point d’accès)

Avec le point d’accès, le test du port depuis la VM réussit : le port 3389 est joignable.

<img src="media/media/image43.png" title="Figure 22" style="width:3.95833in;height:2.57292in" alt="nc -zv 192.168.137.1 3389 : connexion réussie" />

Figure 22 : nc -zv 192.168.137.1 3389 : connexion réussie

## 4. Test de la connexion

Le profil final utilise le serveur 192.168.137.1 et le compte Microsoft, avec le champ Domain vide.

<img src="media/media/image44.png" title="Figure 23" style="width:4.16667in;height:3.3125in" alt="Profil Remmina final" />

Figure 23 : Profil Remmina final

Remmina affiche le certificat du serveur (sujet et émetteur DAOUDA), qui est accepté comme dans la partie 2.

<img src="media/media/image45.png" title="Figure 24" style="width:4.16667in;height:2.66667in" alt="Demande d’acceptation du certificat dans Remmina" />

Figure 24 : Demande d’acceptation du certificat dans Remmina

La connexion s’établit et le bureau Windows s’affiche dans Remmina ; une invite de commandes exécutée à distance le confirme.

<img src="media/media/image46.png" title="Figure 25" style="width:5in;height:3.26042in" alt="Session RDP dans Remmina : invite de commandes du serveur" />

Figure 25 : Session RDP dans Remmina : invite de commandes du serveur

## 5. Options de Remmina : affichage et son

Au départ, le bureau distant n’occupait qu’une partie de la fenêtre. En réglant la résolution (taille de la fenêtre) et le plein écran, l’affichage s’adapte à la fenêtre. Le son est lui aussi redirigé : Windows indique « Sortie audio de l’ordinateur distant ». La qualité et la profondeur de couleur se règlent dans le profil (onglets Basic et Advanced).

<img src="media/media/image47.png" title="Figure 26" style="width:5in;height:3.14583in" alt="Bureau Windows affiché dans Remmina" />

Figure 26 : Bureau Windows affiché dans Remmina

<img src="media/media/image48.png" title="Figure 27" style="width:5in;height:3.01042in" alt="Redirection audio : sortie audio de l’ordinateur distant" />

Figure 27 : Redirection audio : sortie audio de l’ordinateur distant

## 6. Transfert de fichiers

Le dossier personnel de la VM (/home/vboxuser/) est partagé avec Windows grâce au champ « Share folder » du profil Remmina.

<img src="media/media/image49.png" title="Figure 28" style="width:4.16667in;height:3.3125in" alt="Champ Share folder renseigné dans le profil" />

Figure 28 : Champ Share folder renseigné dans le profil

Dans la session, l’Explorateur Windows affiche ce dossier dans « Dossiers et des lecteurs redirigés », sous le nom « \_home_vboxuser\_ sur Daouda ».

<img src="media/media/image50.png" title="Figure 29" style="width:4.16667in;height:3.125in" alt="Lecteur redirigé de la VM dans l’Explorateur Windows" />

Figure 29 : Lecteur redirigé de la VM dans l’Explorateur Windows

- **Windows vers Ubuntu :** le transfert a fonctionné.

- **Ubuntu vers Windows :** le transfert a fonctionné.

# Partie 4 : activation du service RDP sous VirtualBox

VirtualBox peut offrir un accès distant à une machine virtuelle via RDP. Ici, c’est le PC Windows qui joue le rôle de client et la VM Ubuntu celle de serveur.

## 1. Activation du serveur RDP de la VM

Avec la VM éteinte, dans Configuration \> Affichage \> Bureau à distance, le serveur a été activé avec les paramètres suivants :

- Port du serveur : 3389

- Méthode de sécurité : NEGOTIATE (valeur par défaut)

- Méthode d’authentification : Aucune (Null), comme dans l’énoncé

- Délai d’authentification : 5000

<img src="media/media/image51.png" title="Figure 30" style="width:5in;height:3.07292in" alt="Configuration du Bureau à distance dans VirtualBox" />

Figure 30 : Configuration du Bureau à distance dans VirtualBox

## 2. Adresse IP de la machine physique

Pour se connecter, il faut l’adresse IP de la machine physique qui héberge VirtualBox (le MacBook), et non celle de la VM. Elle est relevée avec ifconfig sur le Mac : 192.168.137.196 (interface en0, sur le réseau du point d’accès).

<img src="media/media/image52.png" title="Figure 31" style="width:4.375in;height:3.09375in" alt="ifconfig sur le Mac : adresse 192.168.137.196" />

Figure 31 : ifconfig sur le Mac : adresse 192.168.137.196

## 3. Test de bon fonctionnement

Depuis le PC Windows, mstsc est lancé avec l’adresse de la machine physique.

<img src="media/media/image53.png" title="Figure 32" style="width:3.54167in;height:2.10417in" alt="Connexion Bureau à distance vers 192.168.137.196" />

Figure 32 : Connexion Bureau à distance vers 192.168.137.196

Windows signale une incohérence de nom (le certificat est au nom de DAOUDA alors que l’adresse demandée est 192.168.137.196) et un certificat non approuvé. Comme pour les autres tests, la connexion est acceptée.

<img src="media/media/image54.png" title="Figure 33" style="width:3.54167in;height:4.26042in" alt="Avertissement sur le certificat" />

Figure 33 : Avertissement sur le certificat

Le bureau de la VM Ubuntu s’affiche dans la fenêtre « Connexion Bureau à distance », sans demande de mot de passe puisque l’authentification est sur Aucune.

<img src="media/media/image55.png" title="Figure 34" style="width:5in;height:3.03125in" alt="Bureau de la VM Ubuntu affiché via RDP" />

Figure 34 : Bureau de la VM Ubuntu affiché via RDP

Un terminal ouvert dans la VM à distance confirme l’adresse de la VM (192.168.137.143), qui est différente de l’adresse de la machine physique utilisée pour la connexion.

<img src="media/media/image56.png" title="Figure 35" style="width:5in;height:3.05208in" alt="ip addr exécuté dans la VM, via la session RDP" />

Figure 35 : ip addr exécuté dans la VM, via la session RDP

# Conclusion

Ce TP a permis de mettre en œuvre RDP dans les deux sens : accès à un serveur Windows depuis un client Windows et depuis un client Linux (Remmina), puis accès à une machine virtuelle grâce au serveur RDP de VirtualBox. L’accès dépend de plusieurs couches : service activé, utilisateur autorisé, pare-feu réellement actif (ici celui d’Avast) et réseau qui laisse passer le port 3389 (ici, le partage de connexion isolait les appareils). Tester le ping, puis le port, puis l’authentification a permis de localiser chaque blocage.

Côté sécurité, il ne faut pas exposer le port 3389 directement sur Internet : on préfère un VPN ou une passerelle RD Gateway, avec l’authentification NLA et des mots de passe robustes. Dans la partie 4, l’authentification « Aucune » permet de se connecter sans mot de passe : elle n’est acceptable que pour un test en réseau local et le serveur doit être désactivé ensuite. Enfin, le pare-feu Avast, désactivé pour les tests, doit être réactivé à la fin du TP.

**PARTIE III  
Configuration et Utilisation de VNC et NoVNC**

**1. Introduction**

Ce TP a pour objectif de mettre en place une **prise de contrôle à distance** d’une machine Linux grâce au protocole VNC, puis de la rendre accessible **depuis un simple navigateur web** avec noVNC. Il comporte deux volets : (i) l’installation d’un serveur VNC (TigerVNC) avec le bureau XFCE, la connexion d’un client natif et la sécurisation par tunnel SSH ; (ii) l’ajout de noVNC et de Websockify, puis la vérification de la stabilité du service après redémarrage.

Le sujet a été rédigé pour un environnement Ubuntu 20.04 sous Xorg. Mon environnement est plus récent (**Ubuntu 26.04 sous Wayland**, TigerVNC 1.15, SSH durci par défaut). Plusieurs étapes ont donc dû être **adaptées**. Ce rapport décrit la réalisation, illustrée par mes captures d’écran.

# 2. Environnement de travail

| **Élément**        | **Valeur utilisée**                                                     |
|--------------------|-------------------------------------------------------------------------|
| Serveur            | VM VirtualBox, Ubuntu 26.04.1 LTS, noyau 7.0.0-44, nom d’hôte Daouda    |
| Réseau du serveur  | 192.168.1.5/24 (interface enp0s3), mode accès par pont (Bridged)        |
| Client             | Mac, adresse 192.168.1.3 (visible dans le journal SSH)                  |
| Serveur VNC        | TigerVNC 1.15.0 (tigervnc-standalone-server)                            |
| Bureau distant     | XFCE 4                                                                  |
| Clients utilisés   | TigerVNC Viewer 1.16.2 (macOS) et navigateur web (noVNC)                |
| noVNC / Websockify | noVNC cloné depuis GitHub dans /opt/noVNC ; Websockify installé par apt |
| Compte dédié       | vncuser (sans droits sudo)                                              |
| Display / port VNC | :2 / TCP 5902 (au lieu de :1 / 5901 dans le sujet)                      |
| Port noVNC         | TCP 6080                                                                |

# 3. Partie 1 – Installation et configuration du serveur VNC

## 3.1 Mise à jour, installation de TigerVNC et de XFCE

Le système a d’abord été mis à jour, puis TigerVNC et XFCE ont été installés. Bien que ma VM possède déjà un bureau (GNOME), XFCE est nécessaire : le serveur VNC crée un **écran virtuel vide et indépendant** de l’écran réel, et XFCE, léger et stable avec VNC, y est lancé. Les deux bureaux cohabitent sans conflit.

<img src="media/media/image57.jpg" title="Figure 1" style="width:4.89583in;height:3.17708in" alt="Mise à jour du système." />

**Figure 1 –** Mise à jour du système.

<img src="media/media/image58.jpg" title="Figure 2" style="width:4.89583in;height:3.17708in" alt="Installation du serveur VNC TigerVNC (paquet standalone : serveur VNC et serveur X intégrés)." />

**Figure 2 –** Installation du serveur VNC TigerVNC (paquet standalone : serveur VNC et serveur X intégrés).

<img src="media/media/image59.jpg" title="Figure 3" style="width:4.89583in;height:3.17708in" alt="Installation de XFCE et de ses compléments." />

**Figure 3 –** Installation de XFCE et de ses compléments.

En cours d’installation, le choix du gestionnaire de connexion est proposé. J’ai conservé **gdm3**, déjà utilisé par Ubuntu : ce choix concerne uniquement l’écran de connexion de la session réelle et n’a aucun effet sur la session VNC.

<img src="media/media/image60.jpg" title="Figure 4" style="width:4.89583in;height:3.17708in" alt="Information sur le gestionnaire de connexion (display manager)." />

**Figure 4 –** Information sur le gestionnaire de connexion (display manager).

<img src="media/media/image61.jpg" title="Figure 5" style="width:4.89583in;height:3.17708in" alt="Sélection de gdm3 comme gestionnaire par défaut." />

**Figure 5 –** Sélection de gdm3 comme gestionnaire par défaut.

## 3.2 Initialisation du serveur et choix du display

Le serveur est lancé une première fois pour créer la configuration initiale et définir le mot de passe VNC. Le display :1 prévu par le sujet étant déjà utilisé par la session graphique de la VM, le display :2 est utilisé, soit le port 5902.

## 3.3 Personnalisation du fichier xstartup

Le fichier de démarrage est édité avec le contenu du sujet pour lancer XFCE, puis rendu exécutable. Cette version de TigerVNC lit son fichier dans ~/.config/tigervnc/.

<img src="media/media/image62.jpg" title="Figure 8" style="width:4.89583in;height:3.17708in" alt="Édition du fichier xstartup avec le contenu demandé dans le sujet." />

**Figure 6 –** Édition du fichier xstartup avec le contenu demandé dans le sujet.

<img src="media/media/image63.jpg" title="Figure 9" style="width:4.89583in;height:3.17708in" alt="Le fichier xstartup est rendu exécutable." />

**Figure 7 –** Le fichier xstartup est rendu exécutable.

## 3.4 Adaptation du fichier xstartup

Le contenu du sujet est adapté à l’environnement de la VM (session Wayland) afin que XFCE s’exécute uniquement dans l’écran VNC et non dans la session graphique réelle : les variables héritées de la session GNOME (WAYLAND_DISPLAY, DBUS_SESSION_BUS_ADDRESS, SESSION_MANAGER) sont supprimées, la session est forcée en X11, puis XFCE est lancé via dbus-launch (paquet dbus-x11) avec exec pour que la session reste active tant que le bureau tourne.

<img src="media/media/image64.jpg" title="Figure 12" style="width:4.89583in;height:3.16667in" alt="Session VNC active (display :2, port 5902) et contenu final du xstartup de vncuser." />

**Figure 8 –** Session VNC active (display :2, port 5902) et contenu final du xstartup de vncuser.

## 3.5 Isolation par un utilisateur dédié

Pour isoler la session VNC de la session graphique de la VM, j’ai créé un utilisateur vncuser, sans droits sudo : la session VNC est ainsi totalement isolée de la session réelle, et un attaquant qui prendrait le contrôle de VNC n’aurait pas de droits d’administration (principe du moindre privilège). Un mot de passe VNC propre à cet utilisateur a été défini ; TigerVNC (authentification VncAuth) n’en retient que les 8 premiers caractères, d’où l’avertissement visible sur la capture.

<img src="media/media/image65.jpg" title="Figure 13" style="width:4.89583in;height:3.17708in" alt="Premier lancement sous vncuser : définition du mot de passe VNC (limité à 8 caractères) et création du serveur sur :2." />

**Figure 9 –** Premier lancement sous vncuser : définition du mot de passe VNC (limité à 8 caractères) et création du serveur sur :2.

<img src="media/media/image66.jpg" title="Figure 14" style="width:4.375in;height:2.19792in" alt="Arrêt du serveur (étape 5 du sujet, rejouée sous vncuser)." />

**Figure 10 –** Arrêt du serveur (étape 5 du sujet, rejouée sous vncuser).

<img src="media/media/image67.jpg" title="Figure 15" style="width:4.89583in;height:3.17708in" alt="Relance du serveur VNC (étape 7) : plus de message « exited too early », aucune fenêtre d’erreur sur GNOME." />

**Figure 11 –** Relance du serveur VNC (étape 7).

# 4. Partie 2 – Connexion depuis une machine cliente

## 4.1 Adresse du serveur et ouverture au réseau

L’adresse IP du serveur est **192.168.1.5**, ce qui confirme le mode accès par pont : le Mac peut joindre la VM sur le réseau local.

<img src="media/media/image68.jpg" title="Figure 16" style="width:4.375in;height:2.84375in" alt="Adresse IP de la VM." />

**Figure 12 –** Adresse IP de la VM.

Par défaut, les versions récentes de TigerVNC n’écoutent que sur **localhost** (127.0.0.1), ce qui bloque toute connexion directe depuis un autre poste. Pour réaliser cette partie telle que le sujet la décrit, le serveur a été relancé en autorisant les connexions réseau. Le port 5902 écoute alors sur toutes les interfaces (0.0.0.0).

<img src="media/media/image69.jpg" title="Figure 17" style="width:4.89583in;height:3.17708in" alt="Serveur relancé en acceptant le réseau : le port 5902 écoute sur 0.0.0.0 et [::]." />

**Figure 13 –** Serveur relancé en acceptant le réseau : le port 5902 écoute sur 0.0.0.0 et \[::\].

## 4.2 Choix et installation du client VNC

TigerVNC Viewer 1.16.2, l’une des alternatives citées par le sujet, est utilisé comme client VNC sur le Mac : il se connecte directement par adresse IP et n’exige aucun compte.

## 4.3 Connexion et tests

La connexion se fait en saisissant l’adresse du serveur suivie du numéro de display (192.168.1.5:2 correspond au port 5902), puis le mot de passe VNC principal.

<img src="media/media/image70.jpg" title="Figure 19" style="width:3.75in;height:1.90625in" alt="TigerVNC Viewer : adresse du serveur saisie." />

**Figure 14 –** TigerVNC Viewer : adresse du serveur saisie.

<img src="media/media/image71.jpg" title="Figure 20" style="width:5.20833in;height:3.07292in" alt="Connexion réussie : le bureau XFCE de vncuser s’affiche (titre Daouda:2 (vncuser))." />

**Figure 15 –** Connexion réussie : le bureau XFCE de vncuser s’affiche (titre Daouda:2 (vncuser)).

Plusieurs interactions ont été testées dans la session distante : un terminal (l’utilisateur est bien vncuser et l’interface porte l’adresse 192.168.1.5), le gestionnaire de fichiers Thunar sur le répertoire personnel, puis le menu des applications.

<img src="media/media/image72.jpg" title="Figure 21" style="width:5.20833in;height:3.07292in" alt="Terminal distant : identité vncuser et configuration réseau de la VM." />

**Figure 16 –** Terminal distant : identité vncuser et configuration réseau de la VM.

<img src="media/media/image73.jpg" title="Figure 22" style="width:5.20833in;height:3.07292in" alt="Gestionnaire de fichiers Thunar : accès aux fichiers de vncuser." />

**Figure 17 –** Gestionnaire de fichiers Thunar : accès aux fichiers de vncuser.

<img src="media/media/image74.jpg" title="Figure 23" style="width:5.20833in;height:3.07292in" alt="Menu des applications XFCE." />

**Figure 18 –** Menu des applications XFCE.

Remarque : le fond d’écran est noir au lieu du bleu des captures du sujet ; il s’agit du fond par défaut de XFCE sur cette version, sans incidence sur le fonctionnement. Dans cette partie, le trafic VNC circule **en clair** sur le réseau, ce que corrige la partie suivante.

# 5. Partie 3 – Sécurisation par tunnel SSH

## 5.1 Préparation du serveur SSH

Le serveur SSH est actif sur le port 22. Deux réglages ont été appliqués à sa configuration :

- Authentification par mot de passe : l’option PasswordAuthentication a été passée à yes dans /etc/ssh/sshd_config (syntaxe vérifiée, service redémarré). Sur une machine de production, on préférerait conserver les clés SSH.

- **Liste blanche des comptes : l’utilisateur vncuser a été ajouté à la directive AllowUsers, qui limite les comptes autorisés à se connecter en SSH.**

## 5.2 Création du tunnel et connexion

Le tunnel redirige le port 5902 du Mac vers le port 5902 de la VM à travers SSH. Une fois la session ouverte, elle doit rester active pour maintenir le tunnel. Le serveur VNC est revenu en mode par défaut (écoute sur localhost uniquement) : le port VNC n’est plus exposé au réseau, seul SSH l’est.

<img src="media/media/image75.jpg" title="Figure 24" style="width:4.58333in;height:3.17708in" alt="Ouverture du tunnel SSH depuis le Mac ; le prompt vncuser@Daouda confirme la connexion." />

**Figure 19 –** Ouverture du tunnel SSH depuis le Mac ; le prompt vncuser@Daouda confirme la connexion.

Le client VNC se connecte ensuite à localhost:5902 au lieu de l’adresse IP du serveur.

<img src="media/media/image76.jpg" title="Figure 25" style="width:3.75in;height:1.90625in" alt="TigerVNC Viewer pointé sur localhost:5902 (entrée du tunnel)." />

**Figure 20 –** TigerVNC Viewer pointé sur localhost:5902 (entrée du tunnel).

<img src="media/media/image77.jpg" title="Figure 26" style="width:5.20833in;height:3.07292in" alt="Bureau XFCE obtenu à travers le tunnel SSH." />

**Figure 21 –** Bureau XFCE obtenu à travers le tunnel SSH.

Le client TigerVNC peut signaler une connexion « non chiffrée » : il ne voit que le lien local vers localhost, alors que le trafic est bien chiffré par SSH entre le Mac et la VM.

## 5.3 Vérification du chiffrement

Le journal d’authentification de la VM contient la ligne surlignée ci-dessous : la connexion de vncuser a été acceptée via **SSH** (ssh2) depuis l’adresse du Mac (192.168.1.3), et une session a été ouverte.

<img src="media/media/image78.jpg" title="Figure 27" style="width:4.89583in;height:3.16667in" alt="Journal SSH : connexion de vncuser acceptée via ssh2 depuis 192.168.1.3 (lignes surlignées)." />

**Figure 22 –** Journal SSH : connexion de vncuser acceptée via ssh2 depuis 192.168.1.3 (lignes surlignées).

# 6. TP noVNC – Accès au bureau depuis un navigateur

## 6.1 Installation de noVNC et de Websockify

Le système a été mis à jour et TigerVNC était déjà installé (version 1.15.0). Git a ensuite été installé et noVNC cloné dans /opt.

<img src="media/media/image79.jpg" title="Figure 28" style="width:4.375in;height:2.83333in" alt="Mise à jour du système (aucun paquet à mettre à jour)." />

**Figure 23 –** Mise à jour du système (aucun paquet à mettre à jour).

<img src="media/media/image80.jpg" title="Figure 29" style="width:4.375in;height:2.83333in" alt="TigerVNC déjà installé dans sa dernière version." />

**Figure 24 –** TigerVNC déjà installé dans sa dernière version.

<img src="media/media/image81.jpg" title="Figure 30" style="width:4.375in;height:2.83333in" alt="Installation de git." />

**Figure 25 –** Installation de git.

<img src="media/media/image82.jpg" title="Figure 31" style="width:4.375in;height:2.83333in" alt="Clonage du dépôt noVNC dans /opt." />

**Figure 26 –** Clonage du dépôt noVNC dans /opt.

<img src="media/media/image83.jpg" title="Figure 32" style="width:4.375in;height:2.83333in" alt="Contenu du répertoire /opt/noVNC (vnc.html, vnc_lite.html, utils…)." />

**Figure 27 –** Contenu du répertoire /opt/noVNC (vnc.html, vnc_lite.html, utils…).

Websockify est la passerelle entre le navigateur et le serveur VNC. Il est installé par le gestionnaire de paquets du système (apt), méthode la plus sûre sur Ubuntu.

<img src="media/media/image84.jpg" title="Figure 33" style="width:4.375in;height:2.83333in" alt="Installation de python3-pip." />

**Figure 28 –** Installation de python3-pip.

<img src="media/media/image85.jpg" title="Figure 34" style="width:4.375in;height:2.83333in" alt="Installation de Websockify via apt." />

**Figure 29 –** Installation de Websockify via apt.

## 6.2 Session VNC

La session VNC de vncuser (display :2, port 5902) et son xstartup ont été vérifiés (Figure 8), puis la session a été redémarrée pour appliquer la configuration.

<img src="media/media/image86.jpg" title="Figure 35" style="width:4.375in;height:2.83333in" alt="Arrêt de la session VNC." />

**Figure 30 –** Arrêt de la session VNC.

<img src="media/media/image87.jpg" title="Figure 36" style="width:4.375in;height:2.83333in" alt="Relance de la session VNC sur le display :2." />

**Figure 31 –** Relance de la session VNC sur le display :2.

## 6.3 Lancement de noVNC

Le proxy noVNC est lancé vers le port VNC **5902** (au lieu de 5901). Il écoute sur le port **6080** et sert la page web vnc.html. L’avertissement « could not find self.pem » indique l’absence de certificat : le service fonctionne donc en HTTP, sans HTTPS.

<img src="media/media/image88.jpg" title="Figure 37" style="width:4.375in;height:2.83333in" alt="Lancement de noVNC : écoute sur :6080 et relais vers localhost:5902." />

**Figure 32 –** Lancement de noVNC : écoute sur :6080 et relais vers localhost:5902.

## 6.4 Accès depuis le navigateur

Depuis le Mac, la page noVNC est ouverte à l’adresse http://192.168.1.5:6080/vnc.html. Le navigateur signale « Non sécurisé » et noVNC recommande HTTPS, ce qui est cohérent avec l’absence de certificat. Après clic sur « Connecter » et saisie du mot de passe VNC, le bureau XFCE s’affiche dans le navigateur, sans aucun logiciel client installé.

<img src="media/media/image89.jpg" title="Figure 38" style="width:5.20833in;height:3.46875in" alt="Page noVNC via l’adresse IP : navigateur « non sécurisé » et avertissement HTTPS." />

**Figure 33 –** Page noVNC via l’adresse IP : navigateur « non sécurisé » et avertissement HTTPS.

<img src="media/media/image90.jpg" title="Figure 39" style="width:5.20833in;height:3.52083in" alt="Bureau de vncuser affiché dans le navigateur (onglet « Daouda:2 (vncuser) – noVNC »)." />

**Figure 34 –** Bureau de vncuser affiché dans le navigateur (onglet « Daouda:2 (vncuser) – noVNC »).

## 6.5 Sécurisation par tunnel SSH

Cette étape optionnelle du sujet applique le même principe qu’en partie 3, cette fois sur le port 6080 : le trafic entre le navigateur et la VM passe dans un tunnel SSH chiffré, et la page est consultée à l’adresse http://localhost:6080/vnc.html.

<img src="media/media/image91.jpg" title="Figure 40" style="width:4.58333in;height:3.17708in" alt="Tunnel SSH vers le port 6080 ouvert depuis le Mac." />

**Figure 35 –** Tunnel SSH vers le port 6080 ouvert depuis le Mac.

<img src="media/media/image92.jpg" title="Figure 41" style="width:5.20833in;height:3.52083in" alt="Page noVNC ouverte via le tunnel (localhost:6080)." />

**Figure 36 –** Page noVNC ouverte via le tunnel (localhost:6080).

<img src="media/media/image93.jpg" title="Figure 42" style="width:5.20833in;height:3.52083in" alt="Session noVNC via le tunnel : terminal distant (vncuser, adresse 192.168.1.5)." />

**Figure 37 –** Session noVNC via le tunnel : terminal distant (vncuser, adresse 192.168.1.5).

# 7. Stabilité du service : démarrage automatique

## 7.1 Test sans configuration

Pour vérifier si VNC et noVNC redémarrent seuls, la machine a été redémarrée, puis les ports 5902 et 6080 ont été contrôlés. **Aucun des deux n’écoute** : les services avaient été lancés à la main et rien ne les relance au démarrage.

<img src="media/media/image94.jpg" title="Figure 43" style="width:4.375in;height:2.83333in" alt="Redémarrage de la machine." />

**Figure 38 –** Redémarrage de la machine.

<img src="media/media/image95.jpg" title="Figure 44" style="width:4.375in;height:2.84375in" alt="Après redémarrage : aucun port 5902 ou 6080 en écoute (sortie vide)." />

**Figure 39 –** Après redémarrage : aucun port 5902 ou 6080 en écoute (sortie vide).

## 7.2 Service systemd pour VNC

Un service systemd modèle (vncserver@.service) a été créé : il lance le serveur sous l’utilisateur vncuser pour le display demandé (instance vncserver@2). Son état est « active (running) » et le port 5902 écoute sur 127.0.0.1 (accès local uniquement, ce qui convient à noVNC et au tunnel SSH). L’échec signalé pour la commande préparatoire (ExecStartPre, code 1) est sans conséquence : elle tente d’arrêter une session éventuellement existante, et le préfixe « - » du fichier d’unité tolère son échec lorsqu’il n’y en a pas.

<img src="media/media/image96.jpg" title="Figure 45" style="width:4.375in;height:2.84375in" alt="Fichier d’unité vncserver@.service." />

**Figure 40 –** Fichier d’unité vncserver@.service.

<img src="media/media/image97.jpg" title="Figure 46" style="width:4.375in;height:2.84375in" alt="État du service VNC : actif, activé au démarrage." />

**Figure 41 –** État du service VNC : actif, activé au démarrage.

<img src="media/media/image98.jpg" title="Figure 47" style="width:4.375in;height:2.84375in" alt="Port 5902 en écoute sur localhost." />

**Figure 42 –** Port 5902 en écoute sur localhost.

## 7.3 Service systemd pour noVNC

Le service novnc.service lance le proxy noVNC sous vncuser. Il **dépend** du service VNC (Requires et After), donc ne démarre qu’après lui, et il est relancé automatiquement en cas d’échec (Restart=on-failure).

<img src="media/media/image99.jpg" title="Figure 48" style="width:4.375in;height:2.84375in" alt="Fichier d’unité novnc.service." />

**Figure 43 –** Fichier d’unité novnc.service.

<img src="media/media/image100.jpg" title="Figure 49" style="width:4.375in;height:2.84375in" alt="État du service noVNC : actif et activé au démarrage." />

**Figure 44 –** État du service noVNC : actif et activé au démarrage.

<img src="media/media/image101.jpg" title="Figure 50" style="width:4.375in;height:2.84375in" alt="Les ports 5902 (localhost) et 6080 sont en écoute." />

**Figure 45 –** Les ports 5902 (localhost) et 6080 sont en écoute.

## 7.4 Test final après redémarrage

Après un second redémarrage, **sans rien lancer manuellement**, les deux ports écoutent : VNC sur 127.0.0.1:5902 et noVNC sur 0.0.0.0:6080. Les services démarrent donc bien automatiquement. Comparée à la sortie vide du paragraphe 7.1, cette capture démontre l’effet des services systemd.

<img src="media/media/image102.jpg" title="Figure 51" style="width:4.375in;height:3.01042in" alt="Après redémarrage : VNC et noVNC sont de nouveau en écoute, sans intervention." />

**Figure 46 –** Après redémarrage : VNC et noVNC sont de nouveau en écoute, sans intervention.

# 8. Questions de réflexion

## 8.1 Quelle est l’utilité de Websockify dans l’architecture de noVNC ?

Un navigateur ne sait parler qu’en HTTP et WebSocket : il ne peut pas ouvrir de connexion TCP brute. Or un serveur VNC utilise le protocole RFB sur TCP. **Websockify joue le rôle de passerelle** : il accepte les connexions WebSocket du navigateur et les convertit en connexions TCP vers le serveur VNC (ici localhost:5902), et inversement. Dans ce TP, il sert aussi de serveur web qui délivre la page vnc.html (« Web root : /opt/noVNC »).

## 8.2 Quelles différences entre noVNC et les clients VNC standards ?

- noVNC est un client **web** (HTML5/JavaScript) qui s’exécute dans le navigateur ; les clients standards (TigerVNC, RealVNC) sont des **applications natives** à installer.

- noVNC nécessite une **passerelle** (Websockify) entre le navigateur et le serveur ; un client natif se connecte directement au port VNC.

- noVNC est **multiplateforme par nature** : tout appareil doté d’un navigateur moderne suffit.

## 8.3 Avantages et inconvénients de noVNC par rapport à une application VNC native

|               | **noVNC**                                                                                                                   | **Client natif**                                                                                                                 |
|---------------|-----------------------------------------------------------------------------------------------------------------------------|----------------------------------------------------------------------------------------------------------------------------------|
| Avantages     | Aucune installation ; accessible depuis n’importe quel navigateur ; pratique pour un dépannage ponctuel                     | Plus performant et plus fluide ; meilleure gestion du clavier et du presse-papiers ; options avancées (compression, plein écran) |
| Inconvénients | Composant supplémentaire à installer et sécuriser (Websockify) ; performances moindres ; HTTP en clair sans HTTPS ni tunnel | Logiciel à installer et maintenir sur chaque poste ; contrainte de compte pour certaines versions (RealVNC)                      |

**Retour d’expérience.** Sans certificat, noVNC fonctionne en HTTP et le navigateur affiche « Non sécurisé » : le tunnel SSH de l’étape 6.5 est donc indispensable dès que la connexion sort d’un réseau de confiance.

# 9. Bilan sécurité

- **VNC en clair** : sans tunnel, le trafic n’est pas chiffré (partie 2). Le tunnel SSH règle ce point (partie 3).

- **Mot de passe VNC** : limité à 8 caractères avec l’authentification VncAuth, donc faible ; à ne pas utiliser seul sur un réseau non maîtrisé.

- **Port noVNC** : le service écoute sur toutes les interfaces (0.0.0.0:6080) en HTTP. Le tunnel protège mon chemin d’accès mais ne ferme pas ce port ; il faudrait restreindre l’écoute à 127.0.0.1 ou activer HTTPS.

- **SSH** : l’authentification par mot de passe a été activée pour le TP ; en production, privilégier les clés SSH.

- **Moindre privilège** : VNC et noVNC tournent sous vncuser, sans droits sudo.

# 10. Conclusion

Ce TP m’a permis de déployer un serveur VNC fonctionnel (TigerVNC et XFCE), d’y accéder avec un client natif puis depuis un navigateur grâce à noVNC et Websockify, de sécuriser les échanges par tunnel SSH et de rendre l’ensemble **persistant au redémarrage** avec systemd. Le résultat final est une solution de contrôle à distance fonctionnelle, accessible depuis n’importe quel navigateur, avec des pistes d’amélioration identifiées (HTTPS, restriction d’écoute, clés SSH).

**PARTIE IV  
Déploiement d’un serveur DHCP Kea**

# 1. Introduction générale :

Dans un réseau, chaque machine doit disposer d’une adresse IP, d’un masque, d’une passerelle et de serveurs DNS. Les configurer à la main est long et source d’erreurs : le protocole DHCP (Dynamic Host Configuration Protocol) automatise cette distribution grâce au cycle **DORA** (Discover, Offer, Request, Acknowledge), échangé en UDP sur les ports 67 (serveur) et 68 (client).

isc-dhcp-server étant arrivé en fin de vie, l’ISC recommande Kea DHCP, son successeur. Kea se configure nativement en JSON, repose sur plusieurs processus indépendants (kea-dhcp4, kea-dhcp6, kea-ctrl-agent, kea-admin…) et offre une API REST de pilotage.

Ce rapport présente les manipulations réalisées dans le cadre du TP « Déploiement d’un serveur DHCP Kea » (Partie II – Services d’infrastructure, chapitre 1) du cours Services Réseaux Avancés (L3 GLSI, 2026-2027). Il suit l’ordre du sujet : installation du serveur, configuration d’un sous-réseau avec son pool d’adresses, observation du cycle DORA, stockage des baux dans une base de données et agent de contrôle. Les résultats présentés proviennent exclusivement des captures d’écran réalisées pendant le TP.

# 2. Environnement de travail :

## 2.1 Machine utilisée :

Le serveur DHCP est une machine virtuelle Ubuntu sous VirtualBox. Deux postes clients du réseau local servent à observer l’attribution des adresses. Le tableau suivant résume l’environnement.

| **Élément**           | **Valeur utilisée**                                                                    |
|-----------------------|----------------------------------------------------------------------------------------|
| **Serveur**           | Machine virtuelle VirtualBox sous Ubuntu 26.04 LTS, nom d’hôte Daouda, compte vboxuser |
| **Interface réseau**  | enp0s3, puis adresse statique 192.168.10.1/24 pour servir le sous-réseau du TP         |
| **Serveur DHCP**      | Kea DHCPv4 3.0.3 (kea-dhcp4-server)                                                    |
| **Base de données**   | MariaDB 11.8.6, compatible MySQL, avec l’utilitaire kea-admin                          |
| **Agent de contrôle** | kea-ctrl-agent (API REST sur le port 8000)                                             |
| **Clients**           | Deux postes du réseau local (adresses MAC 08:00:27:f7:7c:09 et 08:00:27:40:78:ff)      |

# 3. Déroulement des manipulations :

## 3.1 Étape 1 – Installation et vérification du serveur Kea :

### 3.1.1 Installation des paquets :

**Objectif.** disposer de Kea DHCPv4, de l’utilitaire kea-admin et d’un serveur de base de données.

<img src="media/media/image103.png" title="Figure 1" style="width:4.89583in;height:3.18166in" alt="Installation des paquets kea-dhcp4-server, mariadb-server et kea-admin." />

**Figure 1 :** Installation des paquets kea-dhcp4-server, mariadb-server et kea-admin.

**Résultat et interprétation.** la commande s’exécute sans erreur. MariaDB est déjà présent dans sa dernière version (1:11.8.6-5ubuntu0.1) et le système signale seulement d’anciens paquets de noyau devenus inutiles, qui peuvent être supprimés avec apt autoremove.

### 3.1.2 Vérification de la version :

**Objectif.** confirmer que kea-dhcp4 est installé et connaître sa version.

<img src="media/media/image104.png" title="Figure 2" style="width:4.89583in;height:3.18166in" alt="Version de Kea DHCPv4 installée." />

**Figure 2 :** Version de Kea DHCPv4 installée.

**Résultat et interprétation.** Kea DHCPv4 est installé en version 3.0.3, lié à log4cplus 2.0.8 et à OpenSSL 3.5.5.

### 3.1.3 Contrôle du service :

**Objectif.** vérifier que le démon kea-dhcp4-server est actif.

<img src="media/media/image105.png" title="Figure 3" style="width:4.89583in;height:3.18166in" alt="État initial du service kea-dhcp4-server." />

**Figure 3 :** État initial du service kea-dhcp4-server.

**Résultat et interprétation.** le service est enabled (démarrage automatique) et active (running) depuis le 1er décembre 2026 à 23:13:56 (PID 6883). Le journal affiche l’avertissement DHCPSRV_NO_SOCKETS_OPEN : avec la configuration par défaut, aucune interface d’écoute n’est encore définie, ce que la configuration personnalisée corrige à l’étape 3.

## 3.2 Étape 2 – Identification de l’interface réseau :

**Objectif.** repérer l’interface sur laquelle Kea doit écouter.

<img src="media/media/image106.png" title="Figure 4" style="width:4.89583in;height:3.18166in" alt="Interfaces réseau de la machine (ip -br a)." />

**Figure 4 :** Interfaces réseau de la machine (ip -br a).

<img src="media/media/image107.png" title="Figure 5" style="width:4.89583in;height:3.18166in" alt="Table de routage de la machine (ip route)." />

**Figure 5 :** Table de routage de la machine (ip route).

**Résultat et interprétation.** l’interface active est enp0s3 (état UP) avec l’adresse 192.168.1.13/24, et la route par défaut passe par 192.168.1.1, apprise par DHCP. C’est cette interface que Kea devra écouter.

## 3.3 Étape 3 – Configuration de kea-dhcp4 :

### 3.3.1 Sauvegarde du fichier d’origine :

Avant toute modification, une copie de sauvegarde du fichier de configuration est réalisée afin de pouvoir revenir à l’état initial en cas d’erreur.

<img src="media/media/image108.png" title="Figure 6" style="width:4.89583in;height:3.18166in" alt="Sauvegarde de la configuration initiale de kea-dhcp4." />

**Figure 6 :** Sauvegarde de la configuration initiale de kea-dhcp4.

### 3.3.2 Contenu de la configuration :

**Objectif.** définir l’interface d’écoute, la base des baux, les temporisateurs, le sous-réseau, le pool et les options distribuées aux clients.

Le fichier /etc/kea/kea-dhcp4.conf est remplacé par une configuration complète au format JSON, présentée sur les trois captures suivantes.

<img src="media/media/image109.png" title="Figure 7" style="width:4.89583in;height:3.18166in" alt="Configuration : interface d’écoute, base des baux et temporisateurs." />

**Figure 7 :** Configuration : interface d’écoute, base des baux et temporisateurs.

<img src="media/media/image110.png" title="Figure 8" style="width:4.89583in;height:3.18166in" alt="Configuration : sous-réseau, pool d’adresses et début des options." />

**Figure 8 :** Configuration : sous-réseau, pool d’adresses et début des options.

<img src="media/media/image111.png" title="Figure 9" style="width:4.89583in;height:3.18166in" alt="Configuration : options routers, domain-name-servers et domain-name." />

**Figure 9 :** Configuration : options routers, domain-name-servers et domain-name.

Le second client est identifié par son adresse MAC : une réservation lui associe une adresse fixe, déclarée dans le bloc reservations du sous-réseau.

<img src="media/media/image112.png" title="Figure 10" style="width:4.89583in;height:3.18166in" alt="Bloc reservations du sous-réseau : adresse MAC 08:00:27:40:78:FF associée à 192.168.10.50." />

**Figure 10 :** Bloc reservations du sous-réseau : adresse MAC 08:00:27:40:78:FF associée à 192.168.10.50.

Les principaux paramètres retenus sont résumés dans le tableau ci-dessous.

| **Paramètre**                         | **Valeur**                                                    |
|---------------------------------------|---------------------------------------------------------------|
| **Interface d’écoute**                | enp0s3                                                        |
| **Base des baux**                     | memfile persistant, /var/lib/kea/kea-leases4.csv              |
| **Durée du bail (valid-lifetime)**    | 3600 s                                                        |
| **Renouvellement (T1) / Rebind (T2)** | 900 s / 1800 s                                                |
| **Sous-réseau (id 1)**                | 192.168.10.0/24                                               |
| **Pool d’adresses**                   | 192.168.10.100 – 192.168.10.200                               |
| **Passerelle (routers)**              | 192.168.10.1                                                  |
| **Serveurs DNS**                      | 1.1.1.1, 8.8.8.8                                              |
| **Nom de domaine**                    | glsi.local                                                    |
| **Réservation**                       | 08:00:27:40:78:ff vers 192.168.10.50 (nom d’hôte Client_DHCP) |
| **Mode**                              | Serveur faisant autorité (authoritative)                      |

### 3.3.3 Validation de la syntaxe :

**Objectif.** détecter les erreurs de configuration avant de relancer le service.

<img src="media/media/image113.png" title="Figure 11" style="width:4.89583in;height:3.18166in" alt="Test de la configuration avec kea-dhcp4 -t." />

**Figure 11 :** Test de la configuration avec kea-dhcp4 -t.

**Résultat et interprétation.** aucune erreur n’apparaît : le test n’affiche que des messages INFO et deux avertissements liés au multi-threading. DHCPSRV_CFGMGR_NEW_SUBNET4 confirme l’ajout du sous-réseau 192.168.10.0/24 (t1=900, t2=1800, valid-lifetime=3600) et DHCPSRV_CFGMGR_ADD_IFACE l’écoute sur enp0s3.

## 3.4 Étape 4 – Adressage statique du serveur :

**Objectif.** placer le serveur dans le sous-réseau 192.168.10.0/24 qu’il doit desservir.

**Principe technique.** pour répondre aux clients de ce sous-réseau, l’interface d’écoute du serveur doit appartenir au même réseau. L’adresse de enp0s3 est donc fixée dans la configuration Netplan.

<img src="media/media/image114.png" title="Figure 12" style="width:4.89583in;height:3.18166in" alt="Configuration Netplan : adresse statique 192.168.10.1/24 sur enp0s3." />

**Figure 12 :** Configuration Netplan : adresse statique 192.168.10.1/24 sur enp0s3.

**Résultat et interprétation.** le client DHCP est désactivé sur l’interface (dhcp4: false) et l’adresse 192.168.10.1/24 lui est attribuée de façon statique. L’interface est identifiée par son adresse MAC et nommée enp0s3.

## 3.5 Étape 5 – Démarrage du service et cycle DORA :

### 3.5.1 Démarrage du service :

<img src="media/media/image115.png" title="Figure 13" style="width:4.89583in;height:3.18166in" alt="Démarrage du service kea-dhcp4-server avec la nouvelle configuration." />

**Figure 13 :** Démarrage du service kea-dhcp4-server avec la nouvelle configuration.

**Résultat et interprétation.** le service est active (running) depuis le 3 décembre 2026 à 21:53:48 (PID 8528) : il fonctionne avec la configuration validée.

### 3.5.2 Identification des deux clients :

Les deux postes clients sont identifiés par l’adresse MAC de leur interface enp0s3, qui sert d’identifiant dans la configuration de Kea.

<img src="media/media/image116.png" title="Figure 14" style="width:4.89583in;height:3.18166in" alt="Client 1 : adresse MAC 08:00:27:f7:7c:09 de l’interface enp0s3." />

**Figure 14 :** Client 1 : adresse MAC 08:00:27:f7:7c:09 de l’interface enp0s3.

<img src="media/media/image117.png" title="Figure 15" style="width:4.89583in;height:3.18166in" alt="Client 2 : adresse MAC 08:00:27:40:78:ff de l’interface enp0s3." />

**Figure 15 :** Client 2 : adresse MAC 08:00:27:40:78:ff de l’interface enp0s3.

**Résultat et interprétation.** le premier poste a l’adresse MAC 08:00:27:f7:7c:09. Celle du second, 08:00:27:40:78:ff, est précisément l’adresse déclarée dans la réservation de la configuration.

### 3.5.3 Premier client : Discover et Offer :

**Objectif.** observer en temps réel la négociation d’un client grâce au journal du service.

<img src="media/media/image118.png" title="Figure 16" style="width:4.89583in;height:3.18166in" alt="Journal de Kea : DHCPNAK, DHCPDISCOVER et DHCPOFFER pour le premier client." />

**Figure 16 :** Journal de Kea : DHCPNAK, DHCPDISCOVER et DHCPOFFER pour le premier client.

**Résultat et interprétation.** le client (adresse MAC 08:00:27:f7:7c:09) est d’abord en état INIT-REBOOT et redemande son ancienne adresse 192.168.1.16. Kea répond par un DHCPNAK, cette adresse n’appartenant pas à son sous-réseau. Le client repart alors de zéro : il diffuse un DHCPDISCOVER (0.0.0.0 vers 255.255.255.255), Kea réserve l’adresse 192.168.10.100 (DHCP4_LEASE_OFFER) et envoie le DHCPOFFER.

### 3.5.4 Second client : Discover et Offer :

<img src="media/media/image119.png" title="Figure 17" style="width:4.89583in;height:3.18166in" alt="Journal de Kea : négociation du second client, adresse 192.168.10.50 proposée." />

**Figure 17 :** Journal de Kea : négociation du second client, adresse 192.168.10.50 proposée.

**Résultat et interprétation.** le second poste (08:00:27:40:78:ff) suit le même enchaînement : demande de 192.168.1.14, DHCPNAK, puis DHCPDISCOVER. Kea lui propose cette fois 192.168.10.50, adresse située en dehors du pool dynamique 192.168.10.100 – 192.168.10.200 : c’est celle de la réservation associée à son adresse MAC.

### 3.5.5 Confirmation du bail : Request et Ack :

<img src="media/media/image120.png" title="Figure 18" style="width:4.89583in;height:3.18166in" alt="Journal de Kea : DHCPREQUEST, allocation du bail pour 3600 secondes et DHCPACK." />

**Figure 18 :** Journal de Kea : DHCPREQUEST, allocation du bail pour 3600 secondes et DHCPACK.

<img src="media/media/image121.png" title="Figure 19" style="width:4.89583in;height:3.18166in" alt="Client 1 : réactivation de la connexion et adresse 192.168.10.100/24 obtenue." />

**Figure 19 :** Client 1 : réactivation de la connexion et adresse 192.168.10.100/24 obtenue.

**Résultat et interprétation.** le serveur reçoit un DHCPREQUEST diffusé en broadcast : le client, en état INIT-REBOOT, redemande l’adresse 192.168.10.100. Kea alloue le bail pour 3600 secondes (DHCP4_LEASE_ALLOC) et répond par un DHCPACK de 192.168.10.1 vers 192.168.10.100. Côté client, après désactivation puis réactivation de la connexion, l’interface porte bien l’adresse 192.168.10.100/24 (dynamique, bail restant de 3560 s). Le cycle DORA est complet.

### 3.5.6 Attribution de l’adresse réservée :

**Objectif.** vérifier que le client dont l’adresse MAC est réservée reçoit systématiquement l’adresse fixée.

<img src="media/media/image122.png" title="Figure 20" style="width:4.89583in;height:3.18166in" alt="Client 2 : désactivation puis réactivation de la connexion réseau." />

**Figure 20 :** Client 2 : désactivation puis réactivation de la connexion réseau.

<img src="media/media/image123.png" title="Figure 21" style="width:4.89583in;height:3.18166in" alt="Client 2 : adresse 192.168.10.50/24 obtenue après la réactivation." />

**Figure 21 :** Client 2 : adresse 192.168.10.50/24 obtenue après la réactivation.

**Résultat et interprétation.** après avoir désactivé puis réactivé sa connexion, le second client obtient de nouveau l’adresse 192.168.10.50/24 (dynamique, bail restant de 2921 s), située en dehors du pool. La réservation est donc bien respectée lors du renouvellement.

### 3.5.7 Fichier des baux :

<img src="media/media/image124.png" title="Figure 22" style="width:4.89583in;height:3.18166in" alt="Contenu du fichier des baux kea-leases4.csv." />

**Figure 22 :** Contenu du fichier des baux kea-leases4.csv.

**Résultat et interprétation.** le fichier CSV géré par le backend memfile liste les baux : 192.168.10.100 (nom d’hôte daouda) et 192.168.10.50 (nom d’hôte client_dhcp, celui de la réservation), avec l’adresse MAC, l’identifiant client, la durée de 3600 s et la date d’expiration. L’adresse 192.168.10.100 apparaît deux fois : la ligne la plus récente, à l’expiration plus tardive, correspond au renouvellement du bail.

## 3.6 Étape 6 – Base de données pour les baux :

Pour les déploiements plus exigeants, notamment en haute disponibilité, Kea peut stocker les baux dans une base MySQL ou MariaDB à la place du fichier CSV. Cette étape prépare la base et la déclare dans la configuration.

### 3.6.1 Paquets installés :

<img src="media/media/image125.png" title="Figure 23" style="width:4.89583in;height:3.18166in" alt="Paquets Kea et clients MariaDB/MySQL installés sur la machine." />

**Figure 23 :** Paquets Kea et clients MariaDB/MySQL installés sur la machine.

### 3.6.2 Session d’administration :

<img src="media/media/image126.png" title="Figure 24" style="width:4.89583in;height:3.18166in" alt="Ouverture de la session d’administration du serveur de base de données." />

**Figure 24 :** Ouverture de la session d’administration du serveur de base de données.

Le serveur interrogé est MariaDB 11.8.6, compatible avec MySQL. La session s’ouvre avec les droits du superutilisateur.

### 3.6.3 Création de la base et de l’utilisateur :

**Objectif.** créer la base dédiée à Kea et un utilisateur disposant de tous les privilèges sur cette base.

<img src="media/media/image127.png" title="Figure 25" style="width:4.89583in;height:3.18166in" alt="Création de la base de données et de l’utilisateur associé." />

**Figure 25 :** Création de la base de données et de l’utilisateur associé.

### 3.6.4 Paramètre log_bin_trust_function_creators :

<img src="media/media/image128.png" title="Figure 26" style="width:4.89583in;height:3.18166in" alt="Activation du paramètre log_bin_trust_function_creators." />

**Figure 26 :** Activation du paramètre log_bin_trust_function_creators.

Ce paramètre autorise la création des fonctions et déclencheurs du schéma de Kea lorsque la journalisation binaire est active. Sa valeur est vérifiée juste après (ON).

### 3.6.5 Initialisation du schéma :

<img src="media/media/image129.png" title="Figure 27" style="width:4.89583in;height:3.18166in" alt="Initialisation de la base avec kea-admin db-init." />

**Figure 27 :** Initialisation de la base avec kea-admin db-init.

**Résultat et interprétation.** kea-admin vérifie d’abord les droits de création de l’utilisateur, puis exécute le script dhcpdb_create.mysql. Le schéma est créé et reporté en version 30.0.

### 3.6.6 Déclaration du backend dans la configuration :

<img src="media/media/image130.png" title="Figure 28" style="width:4.89583in;height:3.18166in" alt="Bloc lease-database de type mysql dans kea-dhcp4.conf." />

**Figure 28 :** Bloc lease-database de type mysql dans kea-dhcp4.conf.

Le bloc lease-database indique le type de base, son nom, l’utilisateur, le mot de passe, l’hôte (localhost) et le port 3306.

### 3.6.7 Validation de la configuration modifiée :

<img src="media/media/image131.png" title="Figure 29" style="width:4.89583in;height:3.18166in" alt="Nouveau test de la configuration avec kea-dhcp4 -t." />

**Figure 29 :** Nouveau test de la configuration avec kea-dhcp4 -t.

Le test confirme la prise en compte du sous-réseau 192.168.10.0/24 et de l’interface enp0s3.

## 3.7 Étape 7 – Agent de contrôle et API REST :

**Principe technique.** kea-ctrl-agent expose une interface HTTP (port 8000 par défaut) qui permet d’envoyer des commandes JSON aux processus Kea, comme lease4-get-all, config-get ou reservation-add, sans modifier les fichiers ni redémarrer le service.

<img src="media/media/image132.png" title="Figure 30" style="width:4.89583in;height:3.18166in" alt="Installation du paquet kea-ctrl-agent." />

**Figure 30 :** Installation du paquet kea-ctrl-agent.

# 4. Difficultés rencontrées et solutions :

Quatre difficultés ont été rencontrées au cours du TP :

**Clients rejetés par DHCPNAK.** les postes redemandaient d’anciennes adresses du réseau 192.168.1.x et le serveur répondait par un DHCPNAK. Le serveur a été placé dans le sous-réseau 192.168.10.0/24 par une adresse statique, ce qui a permis aux clients de recommencer une négociation complète et d’obtenir une adresse du pool.

**Erreur « Access denied » sur la base de données.** les premières connexions de l’utilisateur Kea ont été refusées. Le nom d’utilisateur et le mot de passe doivent correspondre exactement à ceux créés dans la base, MariaDB étant sensible à la casse sur les noms d’utilisateur. Après correction des identifiants, kea-admin s’est connecté sans erreur.

**Authentification de l’agent de contrôle.** lors de l’installation de kea-ctrl-agent, un écran demande le mode d’authentification de l’API. Avec le choix do_nothing, le fichier /etc/kea/kea-api-password reste vide et le service refuse de démarrer (condition ConditionFileNotEmpty de systemd). Renseigner ce fichier a permis de démarrer l’agent, qui écoute alors sur 127.0.0.1:8000.

**Socket de contrôle.** le dialogue entre l’agent et kea-dhcp4 passe par un socket Unix (/run/kea/kea4-ctrl-socket). Le bloc control-socket doit être ajouté explicitement à la configuration du serveur, faute de quoi l’agent signale que le service dhcp4 est injoignable.

# 5. Conclusion générale :

Ce TP a permis de déployer un serveur DHCP avec Kea : installation des paquets, configuration d’un sous-réseau avec pool d’adresses et options réseau, validation de la syntaxe avant démarrage, puis observation du cycle DORA directement dans le journal du service. Le fichier des baux a confirmé l’attribution des adresses aux deux clients.

Plusieurs points techniques ont été consolidés : l’importance de l’appartenance du serveur au sous-réseau desservi, le comportement d’un client en état INIT-REBOOT face à un DHCPNAK, la préparation d’une base MariaDB pour les baux avec kea-admin, et le rôle de l’agent de contrôle et de son socket pour piloter Kea par API REST.

Pour aller plus loin, la base de données ouvre la voie à la haute disponibilité de Kea avec deux serveurs partageant les mêmes baux, et l’API REST permet d’automatiser la gestion du DHCP (consultation des baux, ajout de réservations à chaud) dans une démarche d’administration moderne.
