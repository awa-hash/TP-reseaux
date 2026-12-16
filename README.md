# TP de synthèse GLSI — Infrastructure SMARTTECH (`glsi.lan`)

Mise en place d'une petite infrastructure réseau pour la PME fictive **SMARTTECH** : adressage automatique (DHCP), noms (DNS), administration à distance (SSH, RDP, noVNC) et **partage de fichiers SMB/CIFS dans les deux sens** (Windows vers Linux, Linux vers Windows), le tout automatisé, sécurisé et vérifié par des tests.

**Auteure :** Awa Pène Licence 3 GLSI, École Supérieure Polytechnique (ESP/UCAD), Dakar

---

## 1. Architecture

```
                      Internet (box / Wi-Fi)
                               |
                  +------------+------------+
                  |                         |
            [ PC-WIN ]                 carte en pont
          Windows 11 (hôte)                 |
       Wi-Fi + "Ethernet 3"                 |
         192.168.56.1                  [   srv   ]
                  |                  Ubuntu Desktop
                  |             enp0s3 = pont (Internet)
                  |             enp0s8 = 192.168.56.10
                  |                         |
   ===============+=========================+=============  réseau hôte uniquement
                           192.168.56.0/24                   (VirtualBox Host-Only)
                                      |
                                [ cli-linux ]
                               Ubuntu Server
                          192.168.56.50 (réservation Kea)
```

**Règle absolue :** Kea (et plus généralement tous les services du TP) n'écoutent **jamais** sur la carte en pont de srv, uniquement sur le réseau hôte uniquement.

### Plan d'adressage

| Machine   | Rôle                                        | Interface                        | Adresse                         | Nom DNS              |
| --------- | ------------------------------------------- | -------------------------------- | ------------------------------- | -------------------- |
| PC-WIN    | Client RDP/SSH/SMB, serveur SMB `Direction` | « Ethernet 3 » (hôte uniquement) | 192.168.56.1 (fixe)             | `pc-win.glsi.lan`    |
| srv       | DHCP, DNS, SSH, RDP, noVNC, Samba           | `enp0s8` (hôte uniquement)       | 192.168.56.10 (fixe)            | `srv.glsi.lan`       |
| srv       | Accès Internet                              | `enp0s3` (pont)                  | attribuée par la box            | —                    |
| cli-linux | Client de test                              | carte hôte uniquement            | 192.168.56.50 (réservation Kea) | `cli-linux.glsi.lan` |

Alias DNS : `fichiers.glsi.lan` et `bureau.glsi.lan` pointent vers `srv.glsi.lan`.
Plage DHCP dynamique : `192.168.56.100` à `192.168.56.200`.

---

## 2. Arborescence du dépôt

```
.
├── README.md
├── conf/                      # fichiers de configuration versionnés
│   ├── kea/kea-dhcp4.conf
│   ├── dns/                   # named.conf.options, named.conf.local, zones directe et inverse
│   ├── ssh/sshd_config
│   ├── smb/smb.conf
│   ├── rdp/                   # xrdp.ini + surcharge systemd
│   ├── novnc/                 # services systemd vncserver@ et novnc, xstartup
│   └── cifs/fstab-line.txt    # ligne /etc/fstab de cli-linux
├── spec/
│   └── matrice-droits.yaml    # qui accède à quoi (source unique de vérité)
├── scripts/
│   ├── apply-matrix.py        # srv : crée utilisateurs, groupes, comptes Samba, dossiers
│   └── windows/
│       ├── setup-share.ps1    # partage Windows « Direction »
│       └── cleanup.ps1        # remise en état du PC Windows
├── tests/
│   └── run-tests.sh           # tests automatisés (à lancer depuis cli-linux)
├── captures/                  # preuves : sorties de commandes, tcpdump
└── docs/                      # rapport
```

---

## 3. Prérequis

- Un portable Windows 11 avec **VirtualBox** et une carte **« hôte uniquement »** (`192.168.56.1/24`, serveur DHCP de VirtualBox **désactivé**).
- Trois machines : PC-WIN, **srv** (2 cartes : pont + hôte uniquement) et **cli-linux** (1 carte : hôte uniquement).
- Paquets sur srv : `kea-dhcp4-server`, `bind9`, `openssh-server`, `xrdp`, `xfce4`, `tigervnc-standalone-server`, `novnc`, `websockify`, `samba`, `acl`, `python3-yaml`, `tcpdump`.
- Paquets sur cli-linux : `smbclient`, `cifs-utils`, `dnsutils`, `netcat-openbsd`, `python3-yaml`.
- Client OpenSSH sur Windows (`ssh -V`).

> cli-linux n'a pas d'accès Internet : ses paquets ont été installés avec une carte NAT **temporaire**, ensuite retirée.

**Ordre de démarrage :** srv, puis PC-WIN, puis cli-linux (srv fournit DHCP et DNS).

---

## 4. Installation pas à pas

### 4.1 Kea (DHCP) sur srv

```bash
sudo cp conf/kea/kea-dhcp4.conf /etc/kea/kea-dhcp4.conf
sudo kea-dhcp4 -t /etc/kea/kea-dhcp4.conf        # validation
sudo systemctl enable --now kea-dhcp4-server
```

- Écoute **uniquement** sur `enp0s8` (jamais sur le pont).
- Réservation `192.168.56.50` pour cli-linux (par adresse MAC).
- Options distribuées : DNS `192.168.56.10`, domaine et domaine de recherche `glsi.lan`.

### 4.2 DNS (BIND9) — sur srv

```bash
sudo cp conf/dns/named.conf.options conf/dns/named.conf.local /etc/bind/
sudo mkdir -p /etc/bind/zones
sudo cp conf/dns/db.glsi.lan conf/dns/db.192.168.56 /etc/bind/zones/
sudo named-checkconf
sudo named-checkzone glsi.lan /etc/bind/zones/db.glsi.lan
sudo named-checkzone 56.168.192.in-addr.arpa /etc/bind/zones/db.192.168.56
sudo systemctl restart named
```

- Zone directe `glsi.lan` (srv, pc-win, cli-linux, alias `fichiers` et `bureau`) et zone inverse `56.168.192.in-addr.arpa`.
- BIND n'écoute que sur `127.0.0.1` et `192.168.56.10`, et ne répond qu'au réseau hôte uniquement.
- À chaque modification d'une zone, **incrémenter le numéro de série** (SOA).

### 4.3 Résolution sur Windows (règle NRPT)

Dans un PowerShell **administrateur** :

```powershell
.\scripts\windows\setup-dns.ps1
Resolve-DnsName srv.glsi.lan
```

La règle `Add-DnsClientNrptRule -Namespace ".glsi.lan" -NameServers 192.168.56.10` envoie à srv **uniquement** les noms en `.glsi.lan` ; le reste du trafic DNS de Windows n'est pas modifié. (`nslookup` ignore la NRPT : utiliser `Resolve-DnsName` ou `ping`.)

### 4.4 SSH par clé uniquement

1. Générer une clé sur Windows (`ssh-keygen -t ed25519`) et sur cli-linux.
2. Copier les clés **publiques** dans `~/.ssh/authorized_keys` de srv.
3. Tester **avant** de verrouiller : `ssh -o PasswordAuthentication=no awapene@srv.glsi.lan`.
4. Appliquer `conf/ssh/sshd_config` (`PasswordAuthentication no`, `PubkeyAuthentication yes`, `PermitRootLogin no`), puis `sudo sshd -t && sudo systemctl reload ssh`.

Vérification : `ssh -o PubkeyAuthentication=no awapene@srv.glsi.lan` doit répondre `Permission denied (publickey)`.

### 4.5 Bureau à distance : RDP (xrdp) et noVNC — sur srv

Accessibles par **`bureau.glsi.lan`**.

- **RDP** : `xrdp` avec session XFCE, port 3389 limité à `192.168.56.10` (`port=tcp://192.168.56.10:3389` dans `xrdp.ini`). Un fichier de surcharge systemd lui fait attendre le réseau. Connexion : `mstsc /v:bureau.glsi.lan`, session **Xorg**, utilisateur Linux.
- **noVNC** : `vncserver@2` (TigerVNC, écoute **en local** sur 127.0.0.1:5902) et `websockify` qui expose le bureau sur `192.168.56.10:6080`. Ouvrir `http://bureau.glsi.lan:6080/vnc.html`.

```bash
sudo cp conf/novnc/vncserver@.service conf/novnc/novnc.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now vncserver@2.service novnc.service
```

Le mot de passe VNC se crée avec `vncpasswd` (il n'est **jamais** versionné).

### 4.6 Partage Linux vers Windows : Samba sur srv

```bash
sudo cp conf/smb/smb.conf /etc/samba/smb.conf
testparm -s > /dev/null
sudo apt install samba acl python3-yaml
sudo python3 scripts/apply-matrix.py spec/matrice-droits.yaml
sudo systemctl restart smbd
```

`scripts/apply-matrix.py` lit `spec/matrice-droits.yaml` et crée ou met à jour utilisateurs, groupes, comptes Samba et dossiers. Il est **idempotent** : le relancer ne crée ni erreur ni doublon.

### 4.7 Partage Windows vers Linux : `Direction` sur PC-WIN

Dans un PowerShell **administrateur** :

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\windows\setup-share.ps1
```

Le script (relançable sans erreur) :

- crée le groupe local `Direction` et l'utilisateur `dgwin` (mot de passe **saisi à l'exécution**, jamais écrit dans un fichier) ;
- crée `C:\Partages\Direction`, **héritage coupé** ; droits NTFS : `Modify` pour le groupe `Direction`, `FullControl` pour Administrateurs et SYSTEM (identifiés par leurs SID, indépendants de la langue de Windows) ;
- crée le partage SMB `Direction` avec droits de partage `Modifier` limités au groupe et **chiffrement SMB imposé** ;
- **désactive SMBv1**, exige la **signature SMB** ;
- limite la règle de pare-feu SMB entrante à `192.168.56.0/24`.

L'accès effectif est l'**intersection** des droits de partage et des droits NTFS : le plus restrictif l'emporte.

### 4.8 Montage permanent sur cli-linux

Fichier d'identifiants, protégé et **hors dépôt** :

```bash
sudo mkdir -p /mnt/direction-win
sudo nano /root/.smb-pcwin        # username=dgwin / password=... / domain=NOM_DU_PC
sudo chmod 600 /root/.smb-pcwin
```

Ajout de la ligne de `conf/cifs/fstab-line.txt` à `/etc/fstab` :

```
//pc-win.glsi.lan/Direction /mnt/direction-win cifs credentials=/root/.smb-pcwin,vers=3.0,seal,uid=1000,gid=1000,file_mode=0660,dir_mode=0770,_netdev,nofail,x-systemd.automount 0 0
```

`seal` active le chiffrement SMB3 ; `_netdev`, `nofail` et `x-systemd.automount` évitent de bloquer le démarrage si Windows est éteint ; le nom `pc-win.glsi.lan` est résolu par le DNS de srv.

---

## 5. Matrice des droits

Source unique : `spec/matrice-droits.yaml`.

| Utilisateur | Groupes         | `projets`          | `direction`        | Dossier perso (`homes`) |
| ----------- | --------------- | ------------------ | ------------------ | ----------------------- |
| bouki       | glsi            | lecture / écriture | refusé             | son dossier uniquement  |
| toto        | glsi            | lecture / écriture | refusé             | son dossier uniquement  |
| dg          | glsi, direction | lecture / écriture | lecture / écriture | son dossier uniquement  |
| invité      | —               | refusé             | refusé             | refusé                  |

Les droits sont posés avec des ACL POSIX (`setfacl`) remises à zéro à chaque exécution : le YAML fait foi.

---

## 6. Sécurité

| Exigence                               | Mise en œuvre                                                                                                                       |
| -------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------- |
| Kea jamais sur le pont                 | `interfaces: ["enp0s8"]` dans `kea-dhcp4.conf`                                                                                      |
| Services sur le réseau hôte uniquement | BIND `listen-on`, xrdp `port=tcp://192.168.56.10:3389`, websockify sur `192.168.56.10`, Samba `interfaces` + `bind interfaces only` |
| SMB3 minimum                           | `server min protocol = SMB3`                                                                                                        |
| Signature obligatoire                  | `server signing = mandatory` (Samba), `RequireSecuritySignature` (Windows)                                                          |
| Chiffrement exigé sur `direction`      | `smb encrypt = required` (Samba), `-EncryptData $true` (Windows), `seal` (mount)                                                    |
| Aucun accès invité                     | `map to guest = Never`, `guest ok = no`                                                                                             |
| SMBv1 désactivé                        | `Set-SmbServerConfiguration -EnableSMB1Protocol $false`                                                                             |
| SSH par clé uniquement                 | `PasswordAuthentication no`                                                                                                         |

### Preuve du chiffrement (tcpdump)

---

## 7. Gestion des secrets

**Aucun mot de passe dans le dépôt, les captures ou le rapport.**

| Secret                               | Où il vit                                                            | Protection                            |
| ------------------------------------ | -------------------------------------------------------------------- | ------------------------------------- |
| Mots de passe des comptes Samba      | `/root/.tp-smarttech-passwords` sur srv                              | `chmod 600`, saisis par l'utilisateur |
| Identifiants du montage Windows      | `/root/.smb-pcwin` sur cli-linux                                     | `chmod 600`, hors dépôt               |
| Mots de passe utilisés par les tests | fichier local sur cli-linux (voir l'en-tête de `tests/run-tests.sh`) | `chmod 600`, hors dépôt               |
| Mot de passe VNC                     | `~/.vnc/passwd` sur srv                                              | jamais copié                          |
| Mot de passe de `dgwin`              | saisi à l'exécution de `setup-share.ps1`                             | jamais écrit                          |
| Clés SSH privées                     | `~/.ssh/` de chaque machine                                          | `.gitignore` bloque `id_*`            |

Le `.gitignore` exclut les fichiers d'identifiants, les clés et les `.env`.

---

## 8. Utilisation

### Lancer les tests (depuis cli-linux, srv et PC-WIN allumés)

```bash
cd ~/tests-tp
./run-tests.sh 2>&1 | tee ~/preuves/tests-$(date +%H%M).log
echo "code de sortie : ${PIPESTATUS[0]}"
```

Le script vérifie :

1. l'adresse et le DNS reçus par DHCP ;
2. les résolutions DNS directes, inverses et les alias ;
3. l'accès SSH par clé (et le refus du mot de passe) ;
4. les ports ouverts ;
5. **chaque ligne de la matrice des droits** (tests générés à partir du YAML) ;
6. le refus de l'accès invité ;
7. le chiffrement sur `direction`.

>

---

## 9. Remise en état du PC Windows (fin de TP)

Dans un PowerShell **administrateur** :

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\windows\cleanup.ps1
```

Le script supprime le partage `Direction`, l'utilisateur `dgwin`, le groupe `Direction`, le dossier `C:\Partages`, la règle NRPT `.glsi.lan` et les connexions SMB, et rétablit les réglages SMB et pare-feu modifiés. SMBv1 reste désactivé (état plus sûr que celui de départ). L'adresse de la carte hôte uniquement se remet à l'état d'origine avec :

```powershell
Set-NetIPInterface -InterfaceAlias "Ethernet 3" -Dhcp Enabled
```

---

## 10. Difficultés rencontrées

- **RDP** : la connexion échouait avec un compte Microsoft (identifiant sous forme d'e-mail) ; résolu avec un compte local et la session **Xorg**.
- **xrdp** : il démarrait avant que `enp0s8` ait son adresse (erreur `trans_listen_address failed`) ; résolu avec `After=network-online.target` et `Restart=on-failure`.
- **noVNC** : le service s'arrêtait tout seul (`PAMName`, suivi du processus) ; résolu avec `Type=simple` et `vncserver -fg`.
- **Réseau** : l'ancien serveur DHCP de VirtualBox et d'anciennes zones DNS (`glsi.local`) gênaient ; désactivés et remplacés.
- **PowerShell** : les noms de comptes anglais (`BUILTIN\Administrators`) n'existent pas sur un Windows en français ; remplacés par des SID.
- **cli-linux sans Internet** : carte NAT temporaire pour installer les paquets.

---

## 11. Limites et pistes d'amélioration

- Clés SSH sans passphrase pour simplifier les tests automatisés ; en usage réel, utiliser une passphrase et `ssh-agent`.
- Certificat RDP auto-signé (avertissement à l'ouverture).
- noVNC sans TLS : il n'est joignable que depuis le réseau hôte uniquement.
- Fichier de mots de passe en clair sur srv (protégé par `chmod 600`) : en production, utiliser un coffre de secrets.

---
