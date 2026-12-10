# Setup

Build the five-VM Splunk deployment. The scripts in [../scripts](../scripts) do Parts 3 and 4; the manual commands are shown so you can see what they do.

| Part | Task |
|------|------|
| 1 | Prepare the VMs and the network |
| 2 | Set addresses and hostnames |
| 3 | Install Splunk Enterprise on the Controller |
| 4 | Install the Universal Forwarder on each agent |
| 5 | Check the hosts in Splunk Web |
| 6 | Clone the Controller for log uploads |
| 7 | Import Splunk SOAR |
| 8 | Testing |

---

## Part 1 - Prepare the VMs

1. Extract one CentOS 9 GUI image (Controller) and three CentOS 9 CLI images (agents) into **separate folders**.
2. Open each VM's settings → Network Adapter → **NAT** → Advanced → **Generate** a new MAC address.
3. Note the NAT subnet in Edit → Virtual Network Editor.

## Part 2 - Addresses and hostnames

Set a static address on each VM (NetworkManager, `nmtui`, or a DHCP reservation) following the plan in [topology.md](topology.md), then:

```bash
sudo hostnamectl set-hostname Controller    # Agent1 / Agent2 / Agent3 on the agents
sudo reboot
```

Test from the host: `ping 192.168.<xxx>.11`.

## Part 3 - Splunk Enterprise on the Controller

Copy the two packages to the Controller (MobaXterm, FileZilla or `scp`).

```bash
export SPLUNK_PASSWORD='<strong-password>'
./scripts/setup-controller.sh
```

What it does, step by step:

```bash
tar -xf splunk-8.2.4-87e2dda940d1-Linux-x86_64.tgz          # creates ~/splunk
tar -xf splunk-add-on-for-unix-and-linux_870.tgz
mv Splunk_TA_nix ~/splunk/etc/apps/

mkdir ~/splunk/etc/apps/Splunk_TA_nix/local
cp ~/splunk/etc/apps/Splunk_TA_nix/default/inputs.conf ~/splunk/etc/apps/Splunk_TA_nix/local/
# turn the add-on inputs on: only the 'disabled' lines are changed
sed -i -E 's/^(disabled *= *)(1|true)[[:space:]]*$/\1false/' ~/splunk/etc/apps/Splunk_TA_nix/local/inputs.conf

~/splunk/bin/splunk start --accept-license
~/splunk/bin/splunk enable listen 9997
sudo ~/splunk/bin/splunk enable boot-start -user $USER

sudo setenforce 0
for p in 8000 8089 9997 80 443; do sudo firewall-cmd --add-port=${p}/tcp --zone=public --permanent; done
sudo firewall-cmd --reload
```

The receiving port can also be set in Splunk Web: **Settings → Forwarding and receiving → Configure receiving → New Receiving Port → 9997**.

Open `http://<controller-ip>:8000` and sign in.

## Part 4 - Universal Forwarder on each agent

```bash
export SPLUNK_PASSWORD='<strong-password>'
./scripts/setup-forwarder.sh 192.168.<xxx>.10
```

Manual equivalent:

```bash
tar -xf splunkforwarder-8.2.4-87e2dda940d1-Linux-x86_64.tgz   # creates ~/splunkforwarder
tar -xf splunk-add-on-for-unix-and-linux_870.tgz
mv Splunk_TA_nix ~/splunkforwarder/etc/apps/
# create local/inputs.conf and enable the inputs exactly as in Part 3

~/splunkforwarder/bin/splunk start --accept-license
sudo ~/splunkforwarder/bin/splunk enable boot-start -user $USER
~/splunkforwarder/bin/splunk add forward-server 192.168.<xxx>.10:9997
~/splunkforwarder/bin/splunk add monitor /var/log/
~/splunkforwarder/bin/splunk restart

sudo firewall-cmd --add-port=9997/tcp --zone=public --permanent
sudo firewall-cmd --add-port=8089/tcp --zone=public --permanent
sudo firewall-cmd --reload
```

There is no deployment server in this lab, so no `set deploy-poll` step is needed.

## Part 5 - Check the hosts

Wait a couple of minutes, then in Splunk Web (**Search & Reporting**):

```
index="main" host=* | table host | dedup host
```

Expected: `Controller`, `Agent1`, `Agent2`, `Agent3` and `localhost` (the Splunk internal host). See [screenshot 2](../screenshots/02-splunk-all-hosts.png).

## Part 6 - Clone the Controller for log uploads

Clone the Controller (VMware: right-click → Manage → Clone → Full clone), give it a new MAC and hostname, and use it for the uploads in [investigations.md](investigations.md): **Settings → Add Data → Upload**, set the index (`summary` for the spray log, `main` for the malware log) and sourcetype `csv`.

## Part 7 - Splunk SOAR

1. Import the SOAR OVA into VMware, NAT network, and power it on.
2. If it has no address: `sudo dhclient ens160`, then `ip a` to read it.
3. Open `https://<soar-ip>` and sign in with the appliance's admin account.
4. Build the container, artifacts and playbook as described in [soar-playbook.md](soar-playbook.md).

## Part 8 - Testing

Run [verification.md](verification.md).
