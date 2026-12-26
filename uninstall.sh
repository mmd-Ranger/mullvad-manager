#!/usr/bin/env bash
# Mullvad Manager uninstaller
[ "$(id -u)" -eq 0 ] || { echo "Ba root ejra kon (sudo -i)."; exit 1; }
for f in /etc/wireguard/wg-*.conf; do
    [ -e "$f" ] && grep -q '^# mullvad-manager' "$f" || continue
    i=$(basename "$f" .conf)
    read -r -p "Etesal $i ham pak beshe? (aval az panel hazfesh kon) [y/N]: " yn
    [[ "$yn" =~ ^[Yy] ]] || continue
    systemctl disable --now "wg-quick@$i" >/dev/null 2>&1
    rm -f "$f"
done
rm -f /usr/local/bin/mullvad-manager "$HOME/.mullvad-manager.cred" /root/.mullvad-manager.cred
echo "Mullvad Manager va key zakhire shode hazf shod."
