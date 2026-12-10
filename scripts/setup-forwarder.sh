#!/bin/bash
##################################################
#  Splunk SIEM and SOAR Incident Response Lab
#  setup-forwarder.sh - install the Universal Forwarder
#  Written by: Avraham Abel
##################################################
# Run on each agent (CentOS 9 CLI) as a normal user with sudo rights.
# Put the two packages in the current directory first:
#   splunkforwarder-8.2.4-87e2dda940d1-Linux-x86_64.tgz
#   splunk-add-on-for-unix-and-linux_870.tgz
# Usage:
#   export SPLUNK_PASSWORD='<strong-password>'
#   ./setup-forwarder.sh <controller-ip>

set -euo pipefail

CONTROLLER_IP="${1:-}"
FWD_TGZ="splunkforwarder-8.2.4-87e2dda940d1-Linux-x86_64.tgz"
ADDON_TGZ="splunk-add-on-for-unix-and-linux_870.tgz"
SPLUNK_HOME="$HOME/splunkforwarder"
ADMIN_USER="${SPLUNK_USER:-admin}"

[ -n "$CONTROLLER_IP" ] || { echo "Usage: $0 <controller-ip>"; exit 1; }
[ -n "${SPLUNK_PASSWORD:-}" ] || { echo "Set SPLUNK_PASSWORD first"; exit 1; }
[ -f "$FWD_TGZ" ] && [ -f "$ADDON_TGZ" ] || { echo "Missing package files"; exit 1; }

echo "[1/5] Extracting the forwarder and the Unix add-on"
tar -xf "$FWD_TGZ" -C "$HOME"
tar -xf "$ADDON_TGZ"
mv Splunk_TA_nix "$SPLUNK_HOME/etc/apps/"

echo "[2/5] Enabling the add-on inputs"
LOCAL="$SPLUNK_HOME/etc/apps/Splunk_TA_nix/local"
mkdir -p "$LOCAL"
cp "$SPLUNK_HOME/etc/apps/Splunk_TA_nix/default/inputs.conf" "$LOCAL/"
sed -i -E 's/^(disabled *= *)(1|true)[[:space:]]*$/\1false/' "$LOCAL/inputs.conf"

echo "[3/5] Seeding the local admin account and starting the forwarder"
cat > "$SPLUNK_HOME/etc/system/local/user-seed.conf" <<SEED
[user_info]
USERNAME = $ADMIN_USER
PASSWORD = $SPLUNK_PASSWORD
SEED
chmod 600 "$SPLUNK_HOME/etc/system/local/user-seed.conf"
"$SPLUNK_HOME/bin/splunk" start --accept-license --answer-yes --no-prompt
sudo "$SPLUNK_HOME/bin/splunk" enable boot-start -user "$USER" --accept-license --answer-yes --no-prompt

echo "[4/5] Forward to the Controller and monitor /var/log"
"$SPLUNK_HOME/bin/splunk" add forward-server "$CONTROLLER_IP:9997" -auth "$ADMIN_USER:$SPLUNK_PASSWORD"
"$SPLUNK_HOME/bin/splunk" add monitor /var/log/ -auth "$ADMIN_USER:$SPLUNK_PASSWORD"
"$SPLUNK_HOME/bin/splunk" restart

echo "[5/5] Firewall"
sudo firewall-cmd --add-port=9997/tcp --zone=public --permanent
sudo firewall-cmd --add-port=8089/tcp --zone=public --permanent
sudo firewall-cmd --reload

echo "Forwarder started. Check the host in Splunk Web after a couple of minutes."
