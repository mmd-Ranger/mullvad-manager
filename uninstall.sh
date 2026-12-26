#!/usr/bin/env bash
# Mullvad Manager uninstaller
[ "$(id -u)" -eq 0 ] || { echo "Ba root ejra kon (sudo -i)."; exit 1; }
rm -f /usr/local/bin/mullvad-manager "$HOME/.mullvad-manager.cred" /root/.mullvad-manager.cred
echo "Mullvad Manager va key zakhire shode hazf shod."
