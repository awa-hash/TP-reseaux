#!/usr/bin/env bash
# run-tests.sh - à lancer sur cli-linux, SANS sudo
# Usage : ~/tests-tp/run-tests.sh | tee ~/preuves/tests-run1.log
# Secrets : ~/.tp-secrets (format utilisateur:motdepasse), hors dépôt.

SRV=srv.glsi.lan; SRV_IP=192.168.56.10; CLI_IP=192.168.56.50; WIN_IP=192.168.56.1
SSH_USER=awapene
SPEC_REMOTE="tp/spec/matrice-droits.yaml"   # chemin sur srv, relatif au home de $SSH_USER
SECRETS="$HOME/.tp-secrets"
SRV_PORTS="22 445 53"
CLOSED_PORTS="23 139"
BUREAU=bureau.glsi.lan; RDP_PORT=3389; NOVNC_PORT=6080
ENC_SHARES="direction"      # partages où le chiffrement est exigé
ENC_USER=dg                 # utilisateur ayant accès à direction

SSHO="-o BatchMode=yes -o ConnectTimeout=5"
P=0; F=0
TMPF=$(mktemp); SPEC=$(mktemp); AUTH=$(mktemp); chmod 600 "$AUTH"
echo "contenu de test" > "$TMPF"
trap 'rm -f "$TMPF" "$SPEC" "$AUTH"' EXIT
[ -f "$SECRETS" ] && chmod 600 "$SECRETS"

ok(){ echo "[ OK ]  $1"; P=$((P+1)); }
ko(){ echo "[FAIL]  $1"; F=$((F+1)); }
check(){ local d=$1; shift; if "$@" >/dev/null 2>&1; then ok "$d"; else ko "$d"; fi; }
refuse(){ local d=$1; shift; if "$@" >/dev/null 2>&1; then ko "$d"; else ok "$d"; fi; }
section(){ echo; echo "== $1 =="; }

# ---------- mots de passe (fichier d'abord, sinon saisie et enregistrement) ----------
pw(){
  local u=$1 p
  p=$(grep -m1 "^$u:" "$SECRETS" 2>/dev/null | cut -d: -f2-)
  if [ -z "$p" ]; then
    printf "Mot de passe Samba de %s : " "$u" >/dev/tty
    read -rs p </dev/tty; printf "\n" >/dev/tty
    ( umask 077; echo "$u:$p" >> "$SECRETS" )
  fi
  printf '%s' "$p"
}

# ---------- fonctions de test ----------
has_ip(){ ip -4 addr | grep -q "inet $CLI_IP/"; }
ip_dynamic(){ ip -4 addr | grep "inet $CLI_IP/" | grep -q dynamic; }
no_nat(){ ! ip route | grep -q '10\.0\.2\.'; }
net_info(){ resolvectl status 2>/dev/null; cat /etc/resolv.conf 2>/dev/null; }
got_dns(){ net_info | grep -q "$SRV_IP"; }
got_domain(){ net_info | grep -q "glsi.lan"; }

dns_a(){ [ "$(dig +short +time=2 +tries=1 @"$SRV_IP" "$1")" = "$2" ]; }
dns_ptr(){ dig +short +time=2 +tries=1 @"$SRV_IP" -x "$1" | grep -qx "$2"; }
dns_alias(){ dig +short +time=2 +tries=1 @"$SRV_IP" "$1" | grep -qx "$SRV_IP"; }

ssh_key(){ ssh $SSHO -o PasswordAuthentication=no "$SSH_USER@$SRV" true; }
ssh_pw(){ ssh $SSHO -o PubkeyAuthentication=no -o PreferredAuthentications=password "$SSH_USER@$SRV" true; }
port(){ nc -z -w2 "$1" "$2"; }

prot_for(){ case " $ENC_SHARES " in *" $1 "*) echo encrypt;; esac; }
smb(){   # smb utilisateur partage "commandes smbclient"
  local u=$1 s=$2 cmd=$3 prot
  prot=$(prot_for "$s")
  printf 'username=%s\npassword=%s\n' "$u" "$(pw "$u")" > "$AUTH"
  if [ -n "$prot" ]; then
    smbclient "//$SRV/$s" -A "$AUTH" --client-protection="$prot" -c "$cmd" </dev/null 2>&1
  else
    smbclient "//$SRV/$s" -A "$AUTH" -c "$cmd" </dev/null 2>&1
  fi
}
can_read(){ smb "$1" "$2" "ls" | grep -q "blocks of size"; }
can_write(){
  local f="tt_${1}_$$.txt" out
  out=$(smb "$1" "$2" "put $TMPF $f")
  if echo "$out" | grep -q "putting file" && ! echo "$out" | grep -q NT_STATUS; then
    smb "$1" "$2" "rm $f" >/dev/null; return 0
  fi
  return 1
}
guest_can_list(){ smbclient "//$SRV/$1" -N -c ls </dev/null 2>&1 | grep -q "blocks of size"; }
smb2_connects(){
  printf 'username=%s\npassword=%s\n' "$ENC_USER" "$(pw "$ENC_USER")" > "$AUTH"
  smbclient "//$SRV/projets" -A "$AUTH" --option='clientmaxprotocol=SMB2_10' -c ls </dev/null 2>&1 | grep -q "blocks of size"
}

echo "Tests du $(date '+%d/%m/%Y %H:%M') sur $(hostname)"

# ---------- DHCP ----------
section "DHCP"
check "IP reçue : $CLI_IP (réservation)" has_ip
check "adresse obtenue par DHCP (bail dynamique)" ip_dynamic
check "DNS reçu par DHCP : $SRV_IP" got_dns
check "domaine reçu par DHCP : glsi.lan" got_domain
check "aucune route NAT 10.0.2.x" no_nat

# ---------- DNS ----------
section "DNS"
check "srv.glsi.lan = $SRV_IP" dns_a srv.glsi.lan "$SRV_IP"
check "pc-win.glsi.lan = $WIN_IP" dns_a pc-win.glsi.lan "$WIN_IP"
check "cli-linux.glsi.lan = $CLI_IP" dns_a cli-linux.glsi.lan "$CLI_IP"
check "inverse $SRV_IP -> srv.glsi.lan." dns_ptr "$SRV_IP" srv.glsi.lan.
check "inverse $WIN_IP -> pc-win.glsi.lan." dns_ptr "$WIN_IP" pc-win.glsi.lan.
check "inverse $CLI_IP -> cli-linux.glsi.lan." dns_ptr "$CLI_IP" cli-linux.glsi.lan.
check "alias fichiers.glsi.lan -> srv" dns_alias fichiers.glsi.lan
check "alias bureau.glsi.lan -> srv" dns_alias bureau.glsi.lan

# ---------- SSH ----------
section "SSH"
check "SSH par clé vers srv" ssh_key
refuse "SSH par mot de passe refusé" ssh_pw

# ---------- Ports ----------
section "Ports"
for p in $SRV_PORTS; do check "port $p ouvert sur srv" port "$SRV" "$p"; done
check "RDP : $BUREAU:$RDP_PORT ouvert" port "$BUREAU" "$RDP_PORT"
check "noVNC : $BUREAU:$NOVNC_PORT ouvert" port "$BUREAU" "$NOVNC_PORT"
for p in $CLOSED_PORTS; do refuse "port $p fermé sur srv" port "$SRV" "$p"; done

# ---------- Configuration Samba sur srv ----------
section "Configuration Samba (lue sur srv)"
CONF=$(ssh -n $SSHO "$SSH_USER@$SRV" 'testparm -s 2>/dev/null')
check "server min protocol = SMB3" grep -q "server min protocol = SMB3" <<<"$CONF"
check "server signing = required" grep -q "server signing = required" <<<"$CONF"
check "Samba limité aux interfaces (bind interfaces only)" grep -q "bind interfaces only = Yes" <<<"$CONF"
check "[direction] : server smb encrypt = required" \
  bash -c 'awk '"'"'/^\[/{s=$0} s=="[direction]" && /server smb encrypt = required/{f=1} END{exit !f}'"'"' <<<"$1"' _ "$CONF"

# ---------- Matrice des droits (générée depuis le YAML de srv) ----------
section "Matrice des droits (YAML lu sur srv : $SPEC_REMOTE)"
if ! ssh -n $SSHO "$SSH_USER@$SRV" "cat $SPEC_REMOTE" > "$SPEC" 2>/dev/null || [ ! -s "$SPEC" ]; then
  ko "lecture du YAML sur srv impossible"
else
  MATRIX=$(python3 - "$SPEC" <<'PY'
import sys, yaml
m = yaml.safe_load(open(sys.argv[1]))
for u in m["users"]:
    print("U", u["name"])
for s in m["shares"]:
    print("S", s)
for u in m["users"]:
    g = set(u["groups"])
    for s, cfg in m["shares"].items():
        acc = [a for grp, a in cfg["access"].items() if grp in g]
        print("M", u["name"], s, 1 if acc else 0, 1 if "rw" in acc else 0)
PY
)
  USERS=$(grep '^U ' <<<"$MATRIX" | cut -d' ' -f2)
  SHARES=$(grep '^S ' <<<"$MATRIX" | cut -d' ' -f2)

  while read -r _ u s r w; do
    if [ "$r" = 1 ]; then check "$u peut lire $s" can_read "$u" "$s"
    else refuse "$u refusé sur $s" can_read "$u" "$s"; fi
    if [ "$w" = 1 ]; then check "$u peut écrire dans $s" can_write "$u" "$s"
    elif [ "$r" = 1 ]; then refuse "$u ne peut pas écrire dans $s (lecture seule)" can_write "$u" "$s"; fi
  done < <(grep '^M ' <<<"$MATRIX")

  section "Dossiers personnels (homes)"
  for u in $USERS; do
    check "$u accède à son home" can_read "$u" "$u"
    for o in $USERS; do
      [ "$o" != "$u" ] && refuse "$u refusé sur le home de $o" can_read "$u" "$o"
    done
  done

  section "Accès invité"
  for s in $SHARES; do refuse "invité refusé sur $s" guest_can_list "$s"; done
fi

# ---------- Chiffrement et protocole ----------
section "Chiffrement et protocole"
check "$ENC_USER accède à direction avec chiffrement exigé (--client-protection=encrypt)" can_read "$ENC_USER" direction
refuse "connexion SMB2 refusée par le serveur (SMB3 minimum)" smb2_connects

echo
echo "================ Résultat : $P OK, $F FAIL ================"
[ "$F" -eq 0 ]
