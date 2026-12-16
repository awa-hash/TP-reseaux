![](images/media/image1.png){width="1.3402777777777777in"
height="1.3487237532808398in"}

Université Cheikh Anta DIOP

**Ecole supérieure Polytechnique**

**Département Génie informatique**

**Licence 3 Génie Logiciel et Système d'Information**

**Année 2026-2027**

**Semestre 5**

**Services Réseaux Avancés**

**TP DE SYNTHÈSE**

Infrastructure automatisée et portail web intégré

*PME SMARTTECH domaine glsi.lan*

**Réalisé par :** Awa Pène

# 1. Introduction

Ce TP de synthèse clôture le module Services Réseaux Avancés. Pour la
PME fictive SMARTTECH (domaine glsi.lan), nous devions réunir en une
seule infrastructure les services installés lors des TP précédents (DHCP
avec Kea, DNS, SSH, RDP et VNC/noVNC) autour d'un nouveau service : le
partage de fichiers SMB/CIFS avec Samba.

Au-delà de la mise en place, le sujet demande d'automatiser les tâches
répétitives et de prouver par des tests que tout fonctionne. Nous avons
donc écrit un fichier qui décrit les droits d'accès (en YAML), un script
qui crée les utilisateurs, les groupes et les dossiers à partir de ce
fichier, et un script de tests qui se lance en une seule commande depuis
cli-linux.

Ce rapport présente l'architecture, la configuration de chaque service,
la sécurité du partage, l'automatisation, les résultats des tests et les
difficultés rencontrées. Les fichiers de configuration et les scripts
sont versionnés dans le dépôt Git.

# 2. Architecture et plan d'adressage

## 2.1 Les machines

L'infrastructure repose sur trois machines reliées par un réseau « hôte
uniquement » de VirtualBox (192.168.56.0/24) :

- **PC-WIN :** notre portable Windows 11, connecté au Wi-Fi de la box et
  à la carte « hôte uniquement » (192.168.56.1). Il héberge le partage
  Direction.

- **srv :** la VM serveur, avec deux cartes : une en pont pour Internet
  et une en hôte uniquement (192.168.56.10). Elle fournit Kea, DNS, SSH,
  RDP, noVNC et Samba.

- **cli-linux :** la VM cliente, uniquement sur le réseau hôte
  uniquement. Elle reçoit son adresse par DHCP et lance les tests.

**Règle absolue :** Kea n'écoute jamais sur la carte en pont, afin de ne
pas distribuer d'adresses sur le réseau de la box.

![](images/media/image2.png){width="4.281944444444444in"
height="3.0570406824146983in"}

*Figure 1 : Schéma de l'infrastructure SMARTTECH*

## 2.2 Plan d'adressage

  --------------------------------------------------------------------------------------
  **Machine**   **Rôle**           **Interface**    **Adresse IP**  **Nom DNS**
  ------------- ------------------ ---------------- --------------- --------------------
  PC-WIN        Client Windows et  Wi-Fi (box) et   192.168.56.1    pc-win.glsi.lan
                serveur du partage hôte uniquement  (hôte           
                Direction                           uniquement)     

  srv           Serveur : Kea,     Pont (Internet)  192.168.56.10   srv.glsi.lan
                DNS, SSH, RDP,     et enp0s8 (hôte                  
                noVNC, Samba       uniquement)                      

  cli-linux     Client Linux et    enp0s3 (hôte     192.168.56.50   cli-linux.glsi.lan
                machine de tests   uniquement)      (réservation    
                                                    Kea)            
  --------------------------------------------------------------------------------------

Deux alias DNS pointent vers srv : fichiers.glsi.lan (partage de
fichiers) et bureau.glsi.lan (accès RDP et noVNC).

![](images/media/image3.png){width="4.930693350831146in"
height="2.857027559055118in"}

![](images/media/image4.png){width="4.9116196412948385in"
height="2.856314523184602in"}

*Figure 2 : Configuration réseau des trois machines dans VirtualBox*

![](images/media/image5.png){width="4.48499343832021in"
height="0.9487106299212599in"}

*Figure 3 : Adresses de srv (commande ip -br a)*

![](images/media/image6.png){width="4.3465354330708665in"
height="3.441473097112861in"}

*Figure 4 : Adresse de la carte hôte uniquement de PC-WIN*

# 3. Intégration des services existants

## 3.1 DHCP avec Kea

Kea distribue les adresses du réseau hôte uniquement. Nous avons
configuré une réservation pour cli-linux, qui reçoit toujours
192.168.56.50, ainsi que les options DHCP qui donnent le DNS
(192.168.56.10) et le domaine (glsi.lan). Kea n'écoute que sur la carte
enp0s8 : la validation de la configuration (kea-dhcp4 -t) le confirme.

![](images/media/image7.png){width="4.715277777777778in"
height="2.707638888888889in"}

*Figure 5 : Validation de la configuration Kea, avec l'écoute sur
enp0s8*

![](images/media/image8.png){width="4.444444444444445in"
height="3.091666666666667in"}

*Figure 6 : Service Kea actif*

![](images/media/image9.png){width="4.333333333333333in"
height="2.8129407261592303in"}

*Figure 7 : cli-linux : adresse .50, DNS 192.168.56.10 et domaine
glsi.lan reçus par DHCP*

![](images/media/image10.png){width="4.409722222222222in"
height="2.4784536307961504in"}

*Figure 8 : Journal de Kea : échange DHCP avec cli-linux*

## 3.2 DNS avec BIND9

Le serveur DNS gère la zone directe et la zone inverse de glsi.lan.
Elles contiennent les enregistrements de srv, pc-win et cli-linux (sens
direct et inverse) et les alias fichiers et bureau vers srv. Le service
n'écoute que sur 192.168.56.10 et 127.0.0.1. Les fichiers de zone ont
été contrôlés avec named-checkconf et named-checkzone.

![](images/media/image11.png){width="3.9097222222222223in"
height="1.3799529746281716in"}

*Figure 9 : Vérification de la configuration et des zones DNS*

![](images/media/image12.png){width="3.861111111111111in"
height="2.5931813210848644in"}

*Figure 10 : Service named actif et écoute sur le port 53*

![](images/media/image13.png){width="4.8854494750656166in"
height="3.849876421697288in"}

*Figure 11 : Résolutions directes, inverses et alias depuis cli-linux*

## 3.3 SSH par clé uniquement

La connexion SSH n'est possible que par clé, depuis Windows et depuis
cli-linux. Dans la configuration du serveur, PasswordAuthentication est
à no et PubkeyAuthentication à yes. Nous avons aussi vérifié le refus du
mot de passe : avec l'option PubkeyAuthentication=no, la connexion
échoue avec « Permission denied (publickey) ».

![](images/media/image14.png){width="4.256944444444445in"
height="3.610501968503937in"}

*Figure 12 : Connexion SSH par clé depuis Windows*

![](images/media/image15.png){width="4.645833333333333in"
height="3.35625in"}

*Figure 13 : Connexion SSH par clé depuis cli-linux*

![](images/media/image16.png){width="4.358449256342957in"
height="1.0486111111111112in"}

*Figure 14 : Configuration effective de sshd (sshd -T)*

![](images/media/image17.png){width="4.013888888888889in"
height="1.4142902449693788in"}

*Figure 15 : Refus de la connexion par mot de passe*

## 3.4 RDP et noVNC

Le bureau distant de srv est accessible de deux façons, toutes deux par
le nom bureau.glsi.lan : en RDP (port 3389) avec le client Windows
mstsc, et dans un navigateur avec noVNC (port 6080), qui affiche le
bureau XFCE.

![](images/media/image18.png){width="4.1875in"
height="0.560232939632546in"}

*Figure 16 : Service RDP à l'écoute sur srv*

![](images/media/image19.png){width="4.0in"
height="2.361111111111111in"}

*Figure 17 : Test de connexion au port 3389 depuis Windows*

![](images/media/image20.png){width="4.812049431321085in"
height="3.609027777777778in"}

*Figure 18 : Session RDP ouverte sur bureau.glsi.lan*

![](images/media/image21.png){width="4.861111111111111in"
height="2.8527952755905512in"}

*Figure 19 : Bureau XFCE affiché dans le navigateur par noVNC*

## 3.5 Résolution des noms glsi.lan sous Windows

Pour que Windows résolve les noms de glsi.lan sans toucher à son DNS
habituel, nous avons ajouté une règle NRPT ciblée sur ce domaine avec la
commande Add-DnsClientNrptRule. Seuls les noms en glsi.lan sont envoyés
au serveur 192.168.56.10 : Internet continue de fonctionner normalement.

> Add-DnsClientNrptRule -Namespace \".glsi.lan\" -NameServers
> \"192.168.56.10\"

![](images/media/image22.png){width="4.305555555555555in"
height="3.326388888888889in"}

*Figure 20 : Règle NRPT créée sur Windows*

![](images/media/image23.png){width="4.025in"
height="3.201279527559055in"}

*Figure 21 : Résolution des noms glsi.lan depuis Windows, avec Internet
intact*

# 4. Partage de fichiers SMB/CIFS et Samba

## 4.1 Windows vers Linux : le partage Direction sur PC-WIN

Sur PC-WIN, un script PowerShell (setup-share.ps1) crée un groupe et un
utilisateur dédiés, le dossier C:\\Partages\\Direction, le partage
Direction avec ses droits de partage et ses droits NTFS, et désactive
SMBv1. Le script peut être relancé sans erreur. Un second script
(cleanup.ps1) remet le PC en état à la fin du TP.

cli-linux monte ce partage de façon permanente dans /mnt/direction-win
grâce à une ligne de /etc/fstab. Le montage utilise le nom
pc-win.glsi.lan et un fichier d'identifiants réservé à root (permissions
600) : aucun mot de passe n'apparaît dans fstab.

![](images/media/image24.png){width="5.547825896762904in"
height="1.5040474628171479in"}

*Figure 22 : Deux exécutions de setup-share.ps1, sans erreur*

![](images/media/image25.png){width="4.676750874890638in"
height="1.7342213473315835in"}

*Figure 23 : Partage Direction : chiffrement et droits de partage*

![](images/media/image26.png){width="4.955012029746282in"
height="0.8646292650918636in"}

*Figure 24 : Droits NTFS du dossier Direction (icacls)*

![](images/media/image27.png){width="4.659360236220472in"
height="1.7912674978127734in"}

*Figure 25 : SMBv1 désactivé et signature exigée sur PC-WIN*

![](images/media/image28.png){width="4.117812773403324in"
height="1.617876202974628in"}

*Figure 26 : Montage permanent sur cli-linux, vérifié après redémarrage*

![](images/media/image29.png){width="4.93043416447944in"
height="2.9444444444444446in"}

*Figure 27 : Fichier créé depuis cli-linux et visible côté Windows*

![](images/media/image30.png){width="4.354403980752406in"
height="0.5741010498687664in"}

*Figure 28 : Permissions du fichier d'identifiants (sans afficher son
contenu)*

## 4.2 Linux vers Windows : Samba sur srv

Samba sur srv publie trois partages : projets, direction et homes
(dossier personnel de chaque utilisateur). Les droits suivent la matrice
ci-dessous : bouki et toto appartiennent au groupe glsi, dg appartient
aux groupes glsi et direction.

  -------------------------------------------------------------------------------
  **Utilisateur**   **Groupes**     **projets**   **direction**   **home**
  ----------------- --------------- ------------- --------------- ---------------
  bouki             glsi            lecture +     aucun accès     son dossier
                                    écriture                      seulement

  toto              glsi            lecture +     aucun accès     son dossier
                                    écriture                      seulement

  dg                glsi, direction lecture +     lecture +       son dossier
                                    écriture      écriture        seulement
  -------------------------------------------------------------------------------

Les droits sont appliqués par des ACL POSIX (setfacl) sur
/srv/samba/projets et /srv/samba/direction : le groupe concerné a rwx,
et les autres utilisateurs n'ont aucun accès. Voici les paramètres
importants de smb.conf :

> \[global\]
>
> workgroup = GLSI
>
> interfaces = 127.0.0.1 192.168.56.10
>
> bind interfaces only = yes
>
> smb ports = 445
>
> server min protocol = SMB3
>
> server signing = required
>
> restrict anonymous = 2
>
> \[projets\]
>
> path = /srv/samba/projets
>
> read only = no
>
> \[direction\]
>
> path = /srv/samba/direction
>
> read only = no
>
> server smb encrypt = required
>
> \[homes\]
>
> browseable = no
>
> valid users = %S
>
> read only = no

![](images/media/image31.png){width="4.875in"
height="2.0025240594925635in"}

*Figure 29 : Paramètres de sécurité de Samba (testparm)*

![](images/media/image32.png){width="4.660130139982503in"
height="0.8611111111111112in"}

*Figure 30 : Samba à l'écoute uniquement sur le réseau hôte uniquement*

![](images/media/image33.png){width="4.388711723534558in"
height="2.7222222222222223in"}

*Figure 31 : ACL des dossiers partagés et comptes Samba*

![](images/media/image34.png){width="4.409722222222222in"
height="0.7025459317585302in"}

*Figure 32 : Tests de la matrice avec smbclient depuis cli-linux*

![](images/media/image35.png){width="4.548611111111111in"
height="1.337826990376203in"}

*Figure 33 : Accès de Windows aux partages de srv (net use) avec
dialecte et chiffrement*

# 5. Sécurité du partage

Les exigences de sécurité du sujet sont toutes appliquées et vérifiées
par nos tests :

- **SMB3 au minimum :** server min protocol = SMB3 sur srv. Une
  connexion limitée à SMB2 est refusée par le serveur. SMBv1 est
  désactivé sur Windows.

- **Signature obligatoire :** server signing = required.

- **Chiffrement exigé sur direction :** server smb encrypt = required,
  uniquement sur ce partage.

- **Aucun accès invité :** la connexion anonyme (option -N de smbclient)
  est refusée sur tous les partages.

- **Réseau limité :** Samba n'écoute que sur 127.0.0.1 et 192.168.56.10
  (bind interfaces only), jamais sur la carte en pont. Nous avons aussi
  fermé le port 139 (NetBIOS) avec smb ports = 445.

![](images/media/image36.png){width="4.6953510498687665in"
height="0.670764435695538in"}

*Figure 34 : Accès invité refusé*

## 5.1 Preuve du chiffrement avec tcpdump

Pour prouver que le chiffrement fonctionne, nous avons capturé le trafic
SMB (port 445) sur srv pendant l'envoi d'un même fichier contenant un
texte facile à repérer. Une première capture est faite sur le partage
projets, qui n'est pas chiffré, et une seconde sur direction, qui l'est.
Nous avons ensuite cherché le texte dans chaque capture.

> \# sur srv : capture sur la carte hôte uniquement
>
> sudo tcpdump -i enp0s8 -nn -w /tmp/avant.pcap port 445
>
> \# sur cli-linux : envoi du fichier
>
> smbclient //srv.glsi.lan/projets -U dg -c \'put /tmp/secret.txt
> secret.txt\'
>
> \# sur srv : recherche du texte dans la capture
>
> sudo tcpdump -nn -r /tmp/avant.pcap -A \| grep -a CONFIDENTIEL

**Résultat**

![](images/media/image37.png){width="5.0207119422572175in"
height="2.593367235345582in"}

*Figure 35 : Capture sans chiffrement : le texte est lisible*

![](images/media/image38.png){width="4.215216535433071in"
height="0.5667115048118985in"}

*Figure 36 : Capture avec chiffrement : le texte est introuvable*

# 6. Automatisation

## 6.1 La matrice des droits (YAML)

Le fichier spec/matrice-droits.yaml décrit qui accède à quoi. C'est lui
qui fait foi : si on change le fichier, le serveur est mis à jour en
relançant le script.

> groups: \[glsi, direction\]
>
> users:
>
> \- name: bouki
>
> groups: \[glsi\]
>
> \- name: toto
>
> groups: \[glsi\]
>
> \- name: dg
>
> groups: \[glsi, direction\]
>
> shares:
>
> projets:
>
> path: /srv/samba/projets
>
> access:
>
> glsi: rw \# rw = lecture + écriture, r = lecture seule
>
> direction:
>
> path: /srv/samba/direction
>
> access:
>
> direction: rw

## 6.2 Le script apply-matrix.py

Le script lit le YAML puis, dans l'ordre : crée les groupes manquants,
crée les utilisateurs système, ajuste leurs groupes, crée ou met à jour
les comptes Samba, puis crée les dossiers des partages et applique les
ACL. Il affiche « + » pour ce qu'il crée et « = » pour ce qui est déjà
en place.

Il est relançable sans erreur ni doublon : le test et la mise à jour se
font à chaque exécution, et les ACL sont remises à zéro puis réécrites à
partir du YAML. Lors de nos deux exécutions successives, les sorties
sont identiques et ne contiennent que des « = ».

Pour les mots de passe, le script ne les stocke jamais dans le dépôt : à
la première création d'un utilisateur, il les demande au clavier et les
enregistre dans un fichier de root, hors du dépôt, en permissions 600.
Les relances suivantes les relisent depuis ce fichier.

![](images/media/image39.png){width="4.983333333333333in"
height="1.661294838145232in"}

*Figure 37 : Deux lancements d'apply-matrix.py : le second n'affiche que
des « = »*

## 6.3 Les scripts PowerShell

setup-share.ps1 configure le partage Direction sur Windows (groupe,
utilisateur, dossier, droits de partage et NTFS, SMBv1 désactivé) et
peut être relancé sans erreur. cleanup.ps1 supprime le partage,
l'utilisateur, le groupe et la règle NRPT pour remettre le PC en état à
la fin du TP.

# 7. Tests automatisés

Le script tests/run-tests.sh se lance en une seule commande depuis
cli-linux. Il lit le YAML directement sur srv, donc les tests de la
matrice sont générés à partir du fichier et suivent ses modifications.
Les mots de passe sont lus dans un fichier de cli-linux hors du dépôt
(et demandés au clavier pour un nouvel utilisateur). Chaque contrôle
affiche \[ OK \] ou \[FAIL\], et le script se termine par un bilan.

  -----------------------------------------------------------------------
  **Catégorie**           **Ce qui est vérifié**          **Nombre de
                                                          tests**
  ----------------------- ------------------------------- ---------------
  DHCP                    IP .50 par réservation, DNS et  5
                          domaine reçus, pas de route NAT 

  DNS                     Résolutions directes, inverses  8
                          et alias                        

  SSH                     Connexion par clé, mot de passe 2
                          refusé                          

  Ports                   Ports ouverts (22, 445, 53,     7
                          RDP, noVNC) et fermés (23, 139) 

  Configuration Samba     SMB3 minimum, signature,        4
                          interfaces, chiffrement sur     
                          direction                       

  Matrice des droits      Lecture et écriture de chaque   10
                          utilisateur sur chaque partage  

  Dossiers personnels     Chacun accède au sien et est    9
                          refusé chez les autres          

  Accès invité            Refus sur projets et direction  2

  Chiffrement et          Accès chiffré à direction, SMB2 2
  protocole               refusé                          

  Total                                                   49
  -----------------------------------------------------------------------

**Résultat :** la dernière exécution donne 49 tests réussis et 0 échec.
Un premier passage avait révélé un échec réel (le port 139 était
ouvert), que nous avons corrigé.

![](images/media/image40.png){width="3.9375in"
height="2.903082895888014in"}

![](images/media/image41.png){width="4.076388888888889in"
height="3.3715277777777777in"}

*Figure 38 : Premier passage de run-tests.sh*

![](images/media/image42.png){width="4.638888888888889in"
height="4.019444444444445in"}

![](images/media/image43.png){width="4.770833333333333in"
height="3.5416568241469815in"}

*Figure 39 : Passage final de run-tests.sh : 0 échec*

## Redémarrage complet et remise en état

Après un redémarrage complet (srv, Windows puis cli-linux), les tests
repassent au vert et le montage du partage Direction est toujours
présent. À la fin du TP, cleanup.ps1 remet le PC Windows en éta

# 8. Conclusion

Ce TP nous a permis de faire fonctionner ensemble tous les services vus
pendant le semestre : Kea, DNS, SSH, RDP, noVNC et le nouveau partage de
fichiers SMB, dans les deux sens entre Windows et Linux. Nous avons
appliqué plusieurs mesures de sécurité (SMB3, signature, chiffrement,
pas d'invité) et nous les avons prouvées, notamment avec la capture
tcpdump.

Le plus utile a été l'automatisation : avec le fichier YAML, le script
apply-matrix.py et le script de tests, ajouter un utilisateur ou
vérifier toute l'infrastructure prend quelques minutes, et une erreur
est détectée tout de suite. Les échecs rencontrés pendant les tests
(port 139, tests mal conçus) nous ont montré l'intérêt de tout vérifier
par un test plutôt que de supposer que cela marche.
