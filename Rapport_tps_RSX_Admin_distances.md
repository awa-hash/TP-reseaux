<img src="./images/media/image1.png"
style="width:1.62308in;height:1.6333in" />

Université Cheikh Anta DIOP

**Ecole supérieure Polytechnique**

**Département Génie informatique**

**Licence 3 Génie Logiciel et Système d’Information**

**Année 2026-2027**

**Semestre 5**

**Services Réseaux Avancés**

**TPs Administration à distance**

Awa Pène

Mouhamadou Mansour Ndiaye

L3-GLSI-C

**TP** 1 : Mise en place du protocole SSH

Le protocole SSH (Secure Shell) permet d'accéder à une machine distante
de manière sécurisée, grâce à un canal chiffré qui protège les
identifiants et les données échangées. Il fonctionne par défaut sur le
port TCP 22 et remplace des protocoles non sécurisés comme Telnet ou
FTP.

**Objectif** : Comprendre comment utiliser SSH pour sécuriser l'accès à
une machine distante.

**Environnement **

- Serveur SSH : Ubuntu

- Client SSH : Windows

**<u>Etape 1</u>** : installation de SSH

Sur le serveur Ubuntu, on installe et on active le service
openssh-server

<img src="./images/media/image2.png"
style="width:4.47917in;height:2.52546in" />

<img src="./images/media/image3.png"
style="width:4.5in;height:3.13889in" />

La commande netstat -anp \| grep -w 22 confrrme que le port 22 est
ouvert (LISTEN)

<img src="./images/media/image4.png"
style="width:5.54537in;height:1.34722in" />

**<u>Etape 2</u>** : Connexion SSH depuis le client

A la première connexion depuis le client Windows, la commande ssh
awapene@ip_server ouvre une session sur le serveur Ubuntu. L’invite
affiché prouve que les commandes s’exécute à distance via un client
chiffré.

<img src="./images/media/image5.png"
style="width:4.76389in;height:3.24375in" />

**<u>Etape 3</u>** : Configuration des clés SSH

Sur le serveur, nous tapons la commande ssh-keygen -t rsa pour créer une
paire de clés. Les fichiers sont créés dans /.ssh.

<img src="./images/media/image6.png"
style="width:5.18449in;height:4.07639in" />

<img src="./images/media/image7.png"
style="width:3.85436in;height:0.69448in" />

- Copie de la clé publique : la clé publique du serveur a été transférée
  vers le client avec scp. Sa présence a été vérifiée sur le client avec
  la commande dir.

<img src="./images/media/image8.png"
style="width:6.3in;height:3.48958in" />

- Authentification sans mot de passe : la connexion ssh s’effectue
  maintenant directement sans demande de mot de passe

<img src="./images/media/image9.png"
style="width:6.3in;height:3.10833in" />

**<u>Etape 3</u>** : Tunnel ssh en ligne de commande

Un serveur web Apache a été installé sur le serveur. Le tunnel est créé
depuis le client avec la commande ssh -L 1024.127.0.0.1 :80
awapene@ip_serveur

<img src="./images/media/image10.png"
style="width:5.29691in;height:3.98611in" />

Cette commande redirige le port local 1024 du client vers le port 80 du
serveur à travers la connexion ssh. En ouvrant http://localhost:1024
dans le navigateur du client, la page Apache du serveur s'affiche : les
données HTTP transitent bien par le tunnel chiffré.

<img src="./images/media/image11.png"
style="width:5.05478in;height:3.61111in" />

Ce TP nous a permis d'installer un serveur SSH, de s'y connecter, de
configurer l'authentification par clés sans mot de passe et de créer un
tunnel pour faire transiter un autre protocole (HTTP) de façon
sécurisée.

**TP **: Configuration et Utilisation de Remote Desktop Protocol (RDP)

Le protocole RDP (Remote Desktop Protocol) permet d'accéder au bureau
d'un ordinateur Windows à distance, comme si l'on y était physiquement
présent. Il utilise par défaut le port TCP 3389, et la connexion est
authentifiée et chiffrée.

**Objectif :** configurer et utiliser RDP pour accéder à un ordinateur
Windows à distance de manière sécurisée

**Pré-requis **

- Machine Windows version professionnel comme serveur RDP

- Machine Linux comme client RDP

- Accès administrateur sur la machine serveur

**Partie 1** : Activation du bureau à distance sur le serveur Windows

1.  **Vérification de la version de Windows**

<img src="./images/media/image12.png"
style="width:4.12134in;height:4.04167in" />

2.  **Activation du bureau à distance**

    <img src="./images/media/image13.png"
    style="width:4.95385in;height:2.76099in" />

3.  **Configuration de l’accès des utilisateurs**

    <img src="./images/media/image14.png"
    style="width:4.79231in;height:3.075in" />

4.  **Pare-feu**

    Dans le Pare-feu Windows Defender, les règles Bureau à distance sont
    activées pour les réseaux privé et public, ce qui autorise le trafic
    RDP.

<img src="./images/media/image15.png"
style="width:4.49231in;height:3.49345in" />

**Partie 3 :** Connexion au serveur RDP depuis un client Linux

1.  **Installation du client RDP (Remmina)**

    <img src="./images/media/image16.png"
    style="width:5.21555in;height:3.89603in" />

2.  **Lancement de Remmina et configuration de la connexion**

<img src="./images/media/image17.png"
style="width:5.46923in;height:4.2225in" />

3.  **Test de la connexion**

    La connexion s’établit correctement

<img src="./images/media/image18.png"
style="width:4.25385in;height:3.85347in" />

**Partie 4** : Activation du service RDP sous virtualBox pour accès à
une machine

Dans les paramètres de la machine virtuelle, l'option Activer le serveur
est cochée avec le port 3390. Après le démarrage de la VM, nous nous
connectons avec le client Bureau à distance de Windows en utilisant
l'adresse IP de la machine physique. Le bureau de la machine virtuelle
s'affiche, ce qui confirme que RDP donne accès à la VM.

<img src="./images/media/image19.png"
style="width:5.16923in;height:2.99373in" />

<img src="./images/media/image20.png"
style="width:5.4in;height:3.30536in" />

<img src="./images/media/image21.png"
style="width:5.39572in;height:4.03846in" />

Ce TP a permis d'activer et configurer le service RDP sur Windows, de se
connecter depuis des clients Windows et Linux, et d'utiliser RDP pour
accéder à une machine virtuelle sous VirtualBox. Le trafic passe par le
port TCP 3390, il faut donc veiller à bien configurer le pare-feu et à
limiter les utilisateurs autorisés.

**TP** : Configuration et Utilisation de VNC et NoVNC

Le VNC (Virtual Network Computing) est un système de partage de bureau à
distance. Il permet d'afficher et de contrôler l'interface graphique
d'une machine distante depuis un autre ordinateur, en transmettant les
images de l'écran du serveur vers le client, et les actions du clavier
et de la souris du client vers le serveur. Il repose sur le protocole
RFB et utilise par défaut les ports TCP à partir de 5900 (5901 pour
l'affichage :1). Il est indépendant du système d'exploitation, mais la
connexion n'est pas chiffrée par défaut, d'où l'intérêt de le faire
passer dans un tunnel SSH

**Objectifs :** Mettre en place un serveur VNC sur une machine Linux
afin de la contrôler à distance depuis Windows, puis sécuriser la
connexion avec un tunnel SSH.

**Environnement** :

- **Serveur** : machine virtuelle Ubuntu (VirtualBox)

- **Client**: PC Windows

- **Logiciels** : TigerVNC (serveur), XFCE (bureau), RealVNC Viewer
  (client)

**Partie 1 :** Installation et Configuration du serveur VNC

1.  **Mise à jour de la machine avec la commande**

    sudo apt update && sudo apt upgrade -y

2.  **Installation du serveur VNC**

    Nous avons installé TigerVNC avec la commande sudo apt install
    tigervnc-standalone-server -y

<img src="./images/media/image22.png"
style="width:4.56944in;height:3.76875in" />

<img src="./images/media/image23.png"
style="width:5.0337in;height:0.8273in" />

3.  **Configuration de l’environnement de Bureau**

    Nous avons installé XFCE avec la commande sudo apt install xfce4
    xfce4-goodies dbus-x11 -y

    <img src="./images/media/image24.png"
    style="width:6.3in;height:2.91319in" />

4.  **Initialisation du serveur VNC **

    Le serveur a été lancé une première fois avec vncserver :2 pour
    définir le mot de passe VNC, puis arrêté avec vncserver -kill :2. le
    display :1 étant déjà occupé sur la machine, nous avons utilisé le
    display :2 qui correspond au port 5902

<img src="./images/media/image25.png"
style="width:5.68056in;height:1.95676in" />

5.  **Arrêt du serveur du serveur pour une configuration avancé**

Nous avons arrêté le serveur avec la commande vncserver -kill :2

<img src="./images/media/image26.png"
style="width:5.47965in;height:0.38889in" />

6.  **Personnalisation du fichier de configuration**

    Le fichier .vnc/xstartup a été configuré pour lancer XFCE. Il est
    exécuté au démarrage de chaque session VNC, il nettoie les variables
    liées à la session locale, force l'utilisation de X11, charge les
    ressources d'affichage et lance le bureau XFCE.

    <img src="./images/media/image27.png"
    style="width:4.3038in;height:2.32078in" />

<img src="./images/media/image28.png"
style="width:4.34722in;height:0.88647in" />

7.  **Relancement du serveur**

    Nous avons relancé le serveur en tant que root pour pour appliquer
    les nouvelles configurations. La commande vncserver -list permet de
    vérifier que la session VNC (display :2) est active, et la commande
    ss -tlnp \| grep 5902 confirme que le port 5902 est en écoute par le
    processus Xtigervnc.

<img src="./images/media/image29.png"
style="width:5.16661in;height:2.47847in" />

**Partie 2 :** Connexion depuis la machine cliente

1.  **Installation du Client VNC sur la machine client**

    Nous avons installé RealVNC Viewer sur la machine client

    <img src="./images/media/image30.png"
    style="width:4.99552in;height:1.96528in" />

2.  **Connexion au serveur VNC**

    Dans la barre « Adresse de l'appareil ou recherche » de RealVNC
    Viewer, j'ai saisi l'adresse du serveur suivie du port

    <img src="./images/media/image31.png"
    style="width:4.39583in;height:2.72383in" />

    Le port 5902 correspond au display :2. Un avertissement «
    Unencrypted connection » s'affiche, car la connexion directe n'est
    pas chiffrée. Nous avons cliqué sur Continue. Nous avons ensuite
    saisi le mot de passe VNC défini lors de la configuration initiale.

> <img src="./images/media/image32.png"
> style="width:5.42277in;height:3.04792in" />

3.  **Test de la connexion**

    Nous avons le bureau XFCE du serveur qui s'affiche sur l'écran du
    client. Nous avons testé son fonctionnement en ouvrant un terminal,
    le gestionnaire de fichier. Les interactions (clavier, souris,
    lancement d'applications) fonctionnent, ce qui valide la prise de
    contrôle à distance.

> <img src="./images/media/image33.png"
> style="width:6.08148in;height:4.09722in" />
>
> <img src="./images/media/image34.png"
> style="width:5.65278in;height:3.77911in" />
>
> **Partie 3** : Sécurisation de la connexion VNC avec un tunnel SSH

1.  **Configuration du tunnel SSH**

    VNC seul n'est pas chiffré : seules les données d'authentification
    le sont. Un tunnel SSH encapsule le trafic VNC dans une connexion
    SSH chiffrée. Le client VNC ne se connecte plus au serveur
    directement, mais à un port local de la machine cliente, que SSH
    redirige vers le serveur

    Pour que le port 5902 ne soit plus accessible depuis le réseau, nous
    avons relancé la session VNC en mode local uniquement avec la
    commande vncserver -localhost yes :2

    Sur la machine cliente windows, nous avons tapé la commande :

> <img src="./images/media/image35.png"
> style="width:5.10556in;height:2.67715in" />

2.  **Connexion au serveur VNC via le tunnel**

    Dans RealVNC, nous avons saisi localhost :5092 au lieu de l’IP du
    serveur

> <img src="./images/media/image36.png"
> style="width:4.625in;height:3.56663in" />
>
> <img src="./images/media/image37.png"
> style="width:5.79861in;height:3.53784in" />
>
> <img src="./images/media/image38.png"
> style="width:6.3in;height:4.31736in" />

3.  **Vérification du chiffrement**

    Sur le serveur, la commande sudo tail -f /var/log/auth.log affiche
    les journaux d’authentification.

> <img src="./images/media/image39.png"
> style="width:6.14118in;height:4.02778in" />

Le serveur VNC a été configuré sur le display :2 (port 5902) et la prise
de contrôle à distance fonctionne. L'utilisation d'un tunnel SSH permet
de chiffrer le trafic VNC et de ne pas exposer le port 5902 sur le
réseau.

**TP** : Mise en place d’un Accès NoVNC pour le contrôle à distance via
un navigateur Web

noVNC est un client VNC écrit en HTML5 et JavaScript, qui fonctionne
directement dans un navigateur web, sans installer de logiciel sur le
client. Les navigateurs ne pouvant pas ouvrir de connexion TCP brute,
noVNC s'appuie sur websockify.

**Objectifs** : Configurer un accès à un serveur VNC via noVNC pour
permettre une prise de contrôle à distance sécurisée et accessible
depuis un navigateur.

**Pré-requis**:

- **Serveur VNC** : machine virtuelle Ubuntu (VirtualBox)

- **Client**: PC Windows

**Etape 1** : Installation du serveur noVNC

1.  **Mise à jour du système**

    Nous avons mis à jour la machine serveur avec la commande sudo apt
    update && sudo apt upgrade -y

2.  **Installation du serveur VNC**

    Nous avons installé TigerVNC avec la commande sudo apt install
    tigervnc-standalone-server -y

    <img src="./images/media/image40.png"
    style="width:4.55694in;height:1.59835in" />

3.  **Installation de noVNC**

    Nous avons installé git, puis cloné le dépôt noVNC dans /opt

> <img src="./images/media/image41.png"
> style="width:5.09028in;height:2.10019in" />
>
> <img src="./images/media/image42.png"
> style="width:4.875in;height:1.28323in" />

4.  **Installation de Websockify**

    Websockify fait le lien entre le navigateur et le serveur VNC. Je
    l'ai installé avec pip.

> <img src="./images/media/image43.png"
> style="width:5.26146in;height:2.01538in" />
>
> <img src="./images/media/image44.png"
> style="width:4.84615in;height:4.84615in" />

**Etape 2** : Configuration du serveur VNC

1.  **Lancer une session VNC**

    Nous avons lancé une session sur le display :2, qui correspond au
    port 5902. Le mot de passe VNC a été défini à la première exécution.

<img src="./images/media/image45.png"
style="width:5.37692in;height:1.40765in" />

2.  **Configuration du fichier le fichier xstartup**

    Nous avons modifié le fichier .vnc/xstartup pour lancer le bureau
    XFCE, les lignes ajoutées servent à isoler la session VNC de la
    session graphique de la machine, pour que XFCE démarre correctement,
    puis nous l’avons rendu exècutable

<img src="./images/media/image46.png"
style="width:6.3in;height:3.49167in" />

<img src="./images/media/image47.png"
style="width:6.3in;height:0.81042in" />

3.  **Redémarrage de la session VNC**

    Nous avons redémarré le serveur pour appliquer les configurations

<img src="./images/media/image48.png"
style="width:5.86806in;height:1.89263in" />

**Etape 3 **: lancement noVNC et configuration du serveur web

1.  **Lancement de Websokify pour le tunneling**

    Depuis /opt/noVNC, nous avons lancé la commande ./utils/novnc_proxy
    --vnc localhost:5902. Websockify écoute sur le port 6080 et redirige
    le trafic vers le serveur VNC

> <img src="./images/media/image49.png"
> style="width:5.3in;height:3.14308in" />

2.  **Accès à noVNC via le navigateur **

    Depuis le client nous avons ouvert dans le navigateur :
    <http://ip_serveur:6080/vnc.html>. La page noVNC s'affiche. Après
    nous avons cliqué sur **Connecter** et la saisie du mot de passe
    VNC, le bureau du serveur apparaît.

> <img src="./images/media/image50.png"
> style="width:5.65876in;height:3.18056in" />
>
> <img src="./images/media/image51.png"
> style="width:5.80769in;height:3.26427in" />

**Etape 4 :** Sécuriser la connexion avec un tunnel SSH

1.  **Création du tunnel**

    Sur la machine cliente, nous avons exécuté la commande ssh -L
    6080:localhost:6080 awapene@ip_server qui redirige le port 6080 du
    client vers celui du serveur, à travers SSH

> <img src="./images/media/image52.png"
> style="width:5.26389in;height:3.93736in" />

2.  **Accès à noVNC par le tunnel**

    Nous avons ouvert dans le navigateur
    <http://localhost:6080/vnc.html>. Les données passent maintenant
    dans le tunnel SSH donc chiffrées.

    <img src="./images/media/image53.png"
    style="width:5.32308in;height:2.83819in" />

**Etape 5 :** tests et vérification

1.  **Connexion VNC**

    Le bureau XFCE s'affiche dans le navigateur. Nous avons ouvert un
    terminal et lancé des commandes, ce qui confirme que noVNC
    fonctionne.

> <img src="./images/media/image54.png"
> style="width:6.3in;height:3.68125in" />

2.  **Stabilité du service**

    Après le redémarrage de la machine serveur, les commandes vncserver
    -list et ss -tlnp montrent que la session VNC et noVNC ne sont plus
    actifs : les ports 5902 et 6080 ne sont plus en écoute. Les services
    ne démarrent donc pas automatiquement, car ils ont été lancés
    manuellement. Il faudrait les configurer comme services systemd pour
    qu'ils démarrent au boot.

> <img src="./images/media/image55.png"
> style="width:5.87692in;height:1.86115in" />

3.  **Questions de réflexion**

- Dans l'architecture de noVNC, Websockify sert de passerelle (proxy)
  pour traduire le trafic WebSocket du navigateur en trafic TCP standard
  compréhensible par le serveur VNC

- Différences entre noVNC et les autres clients de noVNC standards

|  | **noVNC** | **Client standards (RealVNC, TigerVNC)** |
|:---|:---|:---|
| Type | Client web en HTML et JavaScript | Logiciel à installer |
| Utilisation | Dans un navigateur | Application dédiée |
| Connexion | Passe par Websockify (port 6080) | Directe vers le serveur VNC (port 5902) |
| Installation côté client | Aucune | Nécessaire |

- Les avantages et inconvénients de noVNC par rapport à une application
  VNC native

  **Avantages :**

<!-- -->

- Aucun logiciel à installer sur la machine cliente.

- Fonctionne sur tous les systèmes (Windows, Linux, macOS, téléphone)
  avec un simple navigateur.

- Pratique pour dépanner une machine depuis n'importe quel poste.

> **Inconvénients :**

- Il faut installer et lancer un composant supplémentaire sur le serveur
  (noVNC et Websockify).

- Les performances sont un peu inférieures à celles d'une application
  native, et il y a moins de fonctionnalités.

- Sans tunnel SSH ou HTTPS, la connexion n'est pas chiffrée : j'ai donc
  utilisé un tunnel SSH.

- Ce n'est pas démarré automatiquement après un redémarrage, sauf si on
  configure des services.

noVNC permet de contrôler une machine Linux depuis un simple navigateur.
Avec un tunnel SSH, la connexion est sécurisée. Les services doivent en
revanche être relancés à la main après un redémarrage.
