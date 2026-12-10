# Splunk SIEM and SOAR Incident Response Lab

A hands-on **security operations** lab on **VMware Workstation** that builds a small **Splunk SIEM**: a **Splunk Enterprise** controller on CentOS 9 collecting logs from three **Universal Forwarder** agents, then uses it to run **SPL searches**, analyse a **password-spray attack** and a **malware intrusion** from exported Windows logs, and automate a response with a **Splunk SOAR (Phantom)** playbook. It also covers **MITRE ATT&CK T1559**, the **Capital One breach** root cause and a **third-party breach response playbook**.

![Platform](https://img.shields.io/badge/Platform-VMware%20Workstation-607078)
![SIEM](https://img.shields.io/badge/SIEM-Splunk%20Enterprise%208.2.4-000000)
![SOAR](https://img.shields.io/badge/SOAR-Splunk%20SOAR%205.0-FF5A00)
![Framework](https://img.shields.io/badge/Framework-MITRE%20ATT%26CK-C8102E)

**Last updated:** December 10, 2026

---

## 📚 Project Objectives

- Understand MITRE ATT&CK technique **T1559 (Inter-Process Communication)** and its COM and DDE sub-techniques
- Build a Splunk deployment: one Enterprise controller and three Linux forwarders, with the Splunk Add-on for Unix and Linux
- Find hosts, users, CPU load and failed logins with SPL searches
- Research the **Capital One** breach and explain the root cause with sources
- Spot a **password-spray / brute-force** attack in Windows Security events (event IDs 4625 and 4648)
- Write a **third-party breach response playbook**
- Build and run a **Splunk SOAR** playbook with a filter and a custom Python code block
- Reconstruct a **malware intrusion** end to end: download, remote shell, discovery, privilege escalation and credential dumping

---

## 🗺️ Network Topology

[![Network diagram](screenshots/01-network-diagram.png)](screenshots/01-network-diagram.png)

Addressing and device roles are in [docs/topology.md](docs/topology.md).

---

## 📂 Repository Layout

```
Splunk-SIEM-and-SOAR-Incident-Response-Lab/
├── README.md
├── .gitignore
├── docs/
│   ├── topology.md                 # devices, addressing, ports
│   ├── setup.md                    # CentOS + Splunk build, step by step
│   ├── splunk-searches.md          # host inventory and system searches
│   ├── investigations.md           # password spray and Minty malware case
│   ├── research.md                 # MITRE T1559 and the Capital One breach
│   ├── soar-playbook.md            # SOAR container, artifacts, playbook run
│   ├── verification.md             # checks and final checklist
│   └── troubleshooting.md
├── playbooks/
│   ├── third-party-breach-response.md   # response playbook with flow chart
│   └── ip_domain_process.py             # custom code block used in SOAR
├── queries/
│   ├── host-inventory.spl
│   ├── password-spray.spl
│   └── malware-investigation.spl
├── scripts/
│   ├── setup-controller.sh         # install Splunk Enterprise
│   ├── setup-forwarder.sh          # install a Universal Forwarder
│   └── verify-splunk.sh            # health check for controller or agent
└── screenshots/                    # 26 numbered screenshots (personal details redacted)
```

---

## 🧰 Requirements

- A PC with **VMware Workstation** and about 16 GB of RAM (5 VMs run together; the SOAR VM is large)
- CentOS 9 VM images: 1 GUI (Controller) and 3 CLI (agents)
- Splunk Enterprise 8.2.4, Splunk Universal Forwarder 8.2.4 and the **Splunk Add-on for Unix and Linux** 8.7.0
- A Splunk SOAR (Phantom) community 5.0.x virtual appliance
- The log exports used in the investigations (not included, see [Security Notes](#-security-notes))

---

## ⚙️ Setup

The full walkthrough is in [docs/setup.md](docs/setup.md). In short:

1. Put all VMs on the VMware NAT network, give each a **new MAC address** and a static address, and set a unique hostname (`Controller`, `Agent1` to `Agent3`).
2. On the Controller run `scripts/setup-controller.sh`: it installs Splunk Enterprise and the add-on, enables receiving on port `9997` and opens the firewall.
3. On each agent run `scripts/setup-forwarder.sh <controller-ip>`: it installs the forwarder and the add-on and monitors `/var/log/`.
4. Open `http://<controller-ip>:8000` and confirm all hosts report with the search in [docs/splunk-searches.md](docs/splunk-searches.md).
5. Clone the Controller for the log-upload investigations and import the SOAR appliance for the playbook.

```bash
export SPLUNK_PASSWORD='<strong-password>'
./scripts/setup-controller.sh                 # on the Controller
./scripts/setup-forwarder.sh 192.168.<xxx>.10 # on each agent
```

---

## 🖥️ Configuration

### Addressing (recommended plan)

| VM | Role | Address |
|----|------|---------|
| Controller (CentOS 9 GUI) | Splunk Enterprise | `192.168.<xxx>.10` |
| Agent1 (CentOS 9 CLI) | Universal Forwarder | `192.168.<xxx>.11` |
| Agent2 (CentOS 9 CLI) | Universal Forwarder | `192.168.<xxx>.12` |
| Agent3 (CentOS 9 CLI) | Universal Forwarder | `192.168.<xxx>.13` |
| Cloned Controller | Log uploads (spray and malware data) | DHCP |
| Splunk SOAR VM | Playbook automation | DHCP, `https://<ip>` |

`<xxx>` is the third octet of your VMware NAT network (Edit → Virtual Network Editor).

### Ports

| Port | Service | Where |
|------|---------|-------|
| `8000/tcp` | Splunk Web | Controller |
| `9997/tcp` | Receiving from forwarders | Controller |
| `8089/tcp` | Splunk management | Controller and agents |
| `443/tcp` | SOAR web interface | SOAR VM |

### Data sources

| Source | Sourcetype | Used for |
|--------|------------|----------|
| Splunk_TA_nix inputs | `unix:useraccounts`, `top`, `interfaces_metric`, `auditd` | Host inventory, users, CPU, failed logins |
| Windows Security events export | `csv` (index `summary`) | Password-spray analysis |
| Sysmon-style process events export | `csv` (index `main`) | Malware investigation |

---

## ✅ Usage & Verification

Details and expected results are in [docs/verification.md](docs/verification.md).

```text
$ ./scripts/verify-splunk.sh controller
==================================================
 Splunk verification: controller
==================================================
[ OK ]  Splunk is running
[ OK ]  Web port 8000 is listening
[ OK ]  Receiving port 9997 listening
[ OK ]  Management port 8089 listening
--------------------------------------------------
Result: 4 passed, 0 failed
```

In Splunk Web, this search should list **5 hosts** (Controller, Agent1, Agent2, Agent3 and `localhost`):

```
index="main" host=* | table host | dedup host
```

---

## 🔍 How It Works

1. Each **forwarder** reads `/var/log/` and runs the add-on's scripted inputs (users, CPU, network, open ports) and sends the events to the Controller on `9997`.
2. The Controller **indexes** them in `main`. **SPL** searches turn the raw events into tables and time charts.
3. For the attack cases, exported Windows logs are uploaded to a cloned Controller and searched by event ID and process command line.
4. **SOAR** receives an event container with artifacts. A playbook filters the artifacts and a Python code block reads the `destinationAddress` and `destinationDnsDomain` fields. The same pattern is where an automatic block or enrichment action would go.

### Investigation findings

| Case | Finding |
|------|---------|
| Password spray | 2,386 failed logons (4625) and 2,387 explicit-credential logons (4648) in the 10-second buckets between 17:51:40 and 17:52:50 on 2019-11-19 |
| Malware | `cookie_recipe.exe` (Firefox download) → reverse shell to port `4444` → `whoami` → service abuse (`webexservice`) → SYSTEM → Mimikatz renamed `C:\cookie.exe` |

More in [docs/investigations.md](docs/investigations.md).

---

## 🖼️ Screenshots

| # | Screenshot | File |
|---|------------|------|
| 1 | Network topology | [01-network-diagram.png](screenshots/01-network-diagram.png) |
| 2 | All five hosts reporting in Splunk | [02-splunk-all-hosts.png](screenshots/02-splunk-all-hosts.png) |
| 3 | `index=*` | [03-index-all.png](screenshots/03-index-all.png) |
| 4 | `index=main host=*` | [04-main-all-hosts.png](screenshots/04-main-all-hosts.png) |
| 5 | Unique hosts table | [05-host-table-dedup.png](screenshots/05-host-table-dedup.png) |
| 6 | Host count | [06-host-count.png](screenshots/06-host-count.png) |
| 7 | Count renamed to "Count of Servers" | [07-count-of-servers.png](screenshots/07-count-of-servers.png) |
| 8 | User accounts, IDs, groups and home directories | [08-user-accounts.png](screenshots/08-user-accounts.png) |
| 9 | User list, last 24 hours | [09-user-list-24h.png](screenshots/09-user-list-24h.png) |
| 10 | CPU load per host | [10-cpu-load-per-host.png](screenshots/10-cpu-load-per-host.png) |
| 11 | Failed login attempts after a wrong ssh password | [11-failed-login-attempts.png](screenshots/11-failed-login-attempts.png) |
| 12 | Spray log uploaded successfully | [12-spray-upload-success.png](screenshots/12-spray-upload-success.png) |
| 13 | All spray events (4,234) | [13-spray-events.png](screenshots/13-spray-events.png) |
| 14 | Event 4625 per 10 seconds | [14-event-4625-timechart.png](screenshots/14-event-4625-timechart.png) |
| 15 | Event 4648 per 10 seconds | [15-event-4648-timechart.png](screenshots/15-event-4648-timechart.png) |
| 16 | SOAR event container "Suspicious IP Investigations" | [16-soar-event-container.png](screenshots/16-soar-event-container.png) |
| 17 | The two container artifacts | [17-soar-artifacts.png](screenshots/17-soar-artifacts.png) |
| 18 | Playbook graph (filter and code block) | [18-soar-playbook-graph.png](screenshots/18-soar-playbook-graph.png) |
| 19 | Custom Python code | [19-soar-playbook-code.png](screenshots/19-soar-playbook-code.png) |
| 20 | Playbook run, scope "New Artifacts" | [20-soar-run-artifact-1.png](screenshots/20-soar-run-artifact-1.png) |
| 21 | Playbook run, scope "Artifact" | [21-soar-run-artifact-2.png](screenshots/21-soar-run-artifact-2.png) |
| 22 | Playbook status on the container | [22-soar-playbook-status.png](screenshots/22-soar-playbook-status.png) |
| 23 | The downloaded file (Firefox) | [23-minty-download-file.png](screenshots/23-minty-download-file.png) |
| 24 | Attacker commands and first connection | [24-minty-attacker-commands.png](screenshots/24-minty-attacker-commands.png) |
| 25 | Privilege escalation through a service | [25-minty-privilege-escalation.png](screenshots/25-minty-privilege-escalation.png) |
| 26 | Credential dumping binary | [26-minty-credential-dumping.png](screenshots/26-minty-credential-dumping.png) |

Personal details (names, IDs, bookmarks) are blacked out.

---

## 🔐 Security Notes

- **Do not commit lab data.** The log exports, Splunk packages and the SOAR appliance are third-party files and are listed in `.gitignore`.
- The admin password is passed through the `SPLUNK_PASSWORD` environment variable and written to a `600` seed file. Never put it on a command line or in the repo. Use a strong value, not a sample one.
- The malware case contains real attacker techniques (Mimikatz, service abuse). The data is a recorded exercise; nothing here runs malware.
- `setenforce 0` and opening ports are lab shortcuts. In production keep SELinux enforcing, open only `9997`/`8089` between hosts and put Splunk Web behind TLS.
- The IP addresses in the SOAR sample artifacts are invalid example values.

---

## 📖 References

- MITRE ATT&CK: T1559 Inter-Process Communication, T1559.001 Component Object Model, T1559.002 Dynamic Data Exchange
- MITRE ATT&CK: T1003 OS Credential Dumping
- Krebs on Security: *What We Can Learn from the Capital One Hack* (https://krebsonsecurity.com/2019/08/what-we-can-learn-from-the-capital-one-hack/)
- Splunk documentation: Splunk Enterprise 8.2, Universal Forwarder, Splunk Add-on for Unix and Linux, Splunk SOAR playbooks
