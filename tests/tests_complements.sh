#!/bin/bash
# Tests complementaires : DHCP, DNS inverse/alias, ports, chiffrement
# Utilise ok() et ko() definies dans test-reseau.sh

echo "[5] DHCP (adresse, DNS, domaine recus)"
ip -4 -br a show enp0s3 | grep -q "192.168.56.50/24" \
    && ok "Adresse 192.168.56.50 (reservation Kea)" || ko "Adresse 192.168.56.50"
resolvectl status enp0s3 | grep -q "DNS Servers: 192.168.56.10" \
    && ok "DNS recu par DHCP : 192.168.56.10" || ko "DNS recu par DHCP"
resolvectl status enp0s3 | grep -q "DNS Domain: glsi.lan" \
    && ok "Domaine recu par DHCP : glsi.lan" || ko "Domaine recu par DHCP"

echo "[6] DNS inverse et alias"
for ip_nom in "192.168.56.10:srv.glsi.lan" "192.168.56.1:pc-win.glsi.lan" "192.168.56.50:cli-linux.glsi.lan"; do
    ip="${ip_nom%%:*}"; nom="${ip_nom#*:}"
    dig @192.168.56.10 -x "$ip" +short | grep -q "^$nom\.$" \
        && ok "Inverse $ip -> $nom" || ko "Inverse $ip -> $nom"
done
for alias in fichiers.glsi.lan bureau.glsi.lan; do
    dig @192.168.56.10 "$alias" +short | grep -q "192.168.56.10" \
        && ok "Alias $alias -> srv" || ko "Alias $alias"
done

echo "[7] PORTS RDP et noVNC"
for port in 3389 6080; do
    nc -z -w 3 "$SERVEUR" "$port" && ok "Port $port" || ko "Port $port"
done

echo "[8] CHIFFREMENT sur direction"
val=$(ssh -o BatchMode=yes "$SERVEUR" "testparm -s --parameter-name='server smb encrypt' --section-name=direction 2>/dev/null")
echo "$val" | grep -qi "required" \
    && ok "Serveur : chiffrement exige sur direction (server smb encrypt = required)" \
    || ko "Serveur : chiffrement non exige sur direction"
cred=$(mktemp); chmod 600 "$cred"
printf 'username=dg\npassword=%s\n' "$(grep '^dg:' ~/.smb-tests | cut -d: -f2-)" > "$cred"
timeout 60 smbclient "//$IP_SERVEUR/direction" -A "$cred" -m SMB3 --client-protection=encrypt -c ls >/dev/null 2>&1 \
    && ok "Acces a direction avec chiffrement accepte" || ko "Acces a direction avec chiffrement"
rm -f "$cred"
