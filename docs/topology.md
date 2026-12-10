# Topology

![Topology](../screenshots/01-network-diagram.png)

## Devices

| Device | OS | Software | Address (plan) |
|--------|----|----------|----------------|
| Windows host | Windows | VMware Workstation, web browser | VMware NAT gateway side |
| Controller | CentOS 9 (GUI) | Splunk Enterprise 8.2.4, Splunk_TA_nix | `192.168.<xxx>.10` |
| Agent1 | CentOS 9 (CLI) | Universal Forwarder 8.2.4, Splunk_TA_nix | `192.168.<xxx>.11` |
| Agent2 | CentOS 9 (CLI) | Universal Forwarder 8.2.4, Splunk_TA_nix | `192.168.<xxx>.12` |
| Agent3 | CentOS 9 (CLI) | Universal Forwarder 8.2.4, Splunk_TA_nix | `192.168.<xxx>.13` |
| Cloned Controller | CentOS 9 (GUI) | Splunk Enterprise (standalone) | DHCP |
| Splunk SOAR | Appliance (OVA) | Splunk SOAR community 5.0.1 | DHCP |

## Network

- VMware **NAT** network, `192.168.<xxx>.0/24`. Find `<xxx>` in Edit → Virtual Network Editor.
- Every VM needs its own **MAC address** (VM settings → Network Adapter → Advanced → Generate). Cloned or extracted VMs share one otherwise.
- Every VM needs its own **hostname**, or Splunk reports them as the same host.

## Ports

| From | To | Port | Purpose |
|------|----|------|---------|
| Browser | Controller | 8000/tcp | Splunk Web |
| Agents | Controller | 9997/tcp | Forwarded events |
| Admin | Controller / agents | 8089/tcp | Management (REST) |
| Browser | SOAR VM | 443/tcp | SOAR web interface |

## Hostnames

```bash
sudo hostnamectl set-hostname Controller   # Agent1, Agent2, Agent3 on the others
sudo reboot
hostnamectl                                # confirm after the reboot
```
