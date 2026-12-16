#!/bin/bash

set -u

MATRICE="$HOME/TP-SMARTTECH/matrice-droits.yaml"
SERVEUR="srv.glsi.lan"
IP_SERVEUR="192.168.56.10"
ERREURS=0

ok() { echo "OK : $1"; }
ko() { echo "ECHEC : $1"; ERREURS=$((ERREURS+1)); }

echo "===== TESTS AUTOMATISES SMARTTECH ====="

echo "[1] DNS"
for nom in srv.glsi.lan pc-win.glsi.lan cli-linux.glsi.lan; do
    getent hosts "$nom" >/dev/null && ok "$nom" || ko "$nom"
done

echo "[2] SSH"
ssh -o BatchMode=yes -o ConnectTimeout=5 "$SERVEUR" hostname \
    && ok "SSH par clé" || ko "SSH"

echo "[3] PORTS"
for port in 22 445; do
    nc -z -w 3 "$SERVEUR" "$port" && ok "Port $port" || ko "Port $port"
done

echo "[4] DROITS DES PARTAGES (generes depuis le YAML)"
python3 "$HOME/TP-SMARTTECH/tests/tests_matrice.py" "$MATRICE" "$IP_SERVEUR" "$HOME/.smb-tests" \
    && ok "Matrice des droits" || ko "Matrice des droits"

source "$HOME/TP-SMARTTECH/tests/tests_complements.sh"

echo "===== BILAN : $ERREURS ECHEC(S) ====="
exit "$ERREURS"
