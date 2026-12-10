#!/bin/bash
##################################################
#  Splunk SIEM and SOAR Incident Response Lab
#  setup-controller.sh - install Splunk Enterprise
#  Written by: Avraham Abel
##################################################
# Run on the Controller (CentOS 9) as a normal user with sudo rights.
# Put the two packages in the current directory first:
#   splunk-8.2.4-87e2dda940d1-Linux-x86_64.tgz
#   splunk-add-on-for-unix-and-linux_870.tgz
# The admin password is read from the environment, never from an argument:
#   export SPLUNK_PASSWORD='<strong-password>'
#   ./setup-controller.sh

set -euo pipefail

SPLUNK_TGZ="splunk-8.2.4-87e2dda940d1-Linux-x86_64.tgz"
ADDON_TGZ="splunk-add-on-for-unix-and-linux_870.tgz"
SPLUNK_HOME="$HOME/splunk"
ADMIN_USER="${SPLUNK_USER:-admin}"

[ -n "${SPLUNK_PASSWORD:-}" ] || { echo "Set SPLUNK_PASSWORD first"; exit 1; }
[ -f "$SPLUNK_TGZ" ] && [ -f "$ADDON_TGZ" ] || { echo "Missing package files"; exit 1; }

echo "[1/6] Extracting Splunk Enterprise and the Unix add-on"
tar -xf "$SPLUNK_TGZ" -C "$HOME"
tar -xf "$ADDON_TGZ"
mv Splunk_TA_nix "$SPLUNK_HOME/etc/apps/"

echo "[2/6] Enabling the add-on inputs in local/inputs.conf"
LOCAL="$SPLUNK_HOME/etc/apps/Splunk_TA_nix/local"
mkdir -p "$LOCAL"
cp "$SPLUNK_HOME/etc/apps/Splunk_TA_nix/default/inputs.conf" "$LOCAL/"
# Only the 'disabled' settings are changed (a global s/1/0/ would also corrupt intervals)
sed -i -E 's/^(disabled *= *)(1|true)[[:space:]]*$/\1false/' "$LOCAL/inputs.conf"

echo "[3/6] Seeding the admin account"
cat > "$SPLUNK_HOME/etc/system/local/user-seed.conf" <<SEED
[user_info]
USERNAME = $ADMIN_USER
PASSWORD = $SPLUNK_PASSWORD
SEED
chmod 600 "$SPLUNK_HOME/etc/system/local/user-seed.conf"

echo "[4/6] Starting Splunk"
"$SPLUNK_HOME/bin/splunk" start --accept-license --answer-yes --no-prompt

echo "[5/6] Receiving port 9997 and start at boot"
"$SPLUNK_HOME/bin/splunk" enable listen 9997 -auth "$ADMIN_USER:$SPLUNK_PASSWORD"
sudo "$SPLUNK_HOME/bin/splunk" enable boot-start -user "$USER" --accept-license --answer-yes --no-prompt

echo "[6/6] Firewall"
sudo setenforce 0 || true
for p in 8000 8089 9997 80 443; do
  sudo firewall-cmd --add-port=${p}/tcp --zone=public --permanent
done
sudo firewall-cmd --reload

echo "Splunk Web: http://$(hostname -I | awk '{print $1}'):8000"
