#!/usr/bin/env bash
# Mullvad Manager installer
set -e
REPO="mmd-Ranger/Mullvad-Manager"
URL="https://raw.githubusercontent.com/$REPO/main/mullvad-manager.sh"
BIN="/usr/local/bin/mullvad-manager"

[ "$(id -u)" -eq 0 ] || { echo "Ba root ejra kon (sudo -i)."; exit 1; }

need=0
for c in curl jq ping; do command -v "$c" >/dev/null || need=1; done
if [ "$need" = 1 ]; then
    echo "Nasb pish niaz ha..."
    if command -v apt-get >/dev/null; then
        apt-get update -y || true
        apt-get install -y curl jq iputils-ping
    elif command -v dnf >/dev/null; then
        dnf install -y curl jq iputils
    elif command -v yum >/dev/null; then
        yum install -y epel-release || true
        yum install -y curl jq iputils
    else
        echo "curl, jq, ping ro dasti nasb kon."; exit 1
    fi
fi

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
curl -fsSL "$URL" -o "$tmp"
bash -n "$tmp"
install -m 755 "$tmp" "$BIN"
echo "Nasb shod. Dar hal ejra... (dafe bad: mullvad-manager)"
rm -f "$tmp"
exec "$BIN"
