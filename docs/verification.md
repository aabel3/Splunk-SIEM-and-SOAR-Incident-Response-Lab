# Verification

| Part | Check |
|------|-------|
| 1 | Controller |
| 2 | Agents |
| 3 | Data in Splunk |
| 4 | Investigations |
| 5 | SOAR |
| 6 | Final checklist |

## Part 1 - Controller

```bash
SPLUNK_PASSWORD='<strong-password>' ./scripts/verify-splunk.sh controller
```

Expected: Splunk running, ports `8000`, `9997`, `8089` listening, at least 4 hosts reporting, `Result: N passed, 0 failed`.

## Part 2 - Agents

```bash
./scripts/verify-splunk.sh agent 192.168.<xxx>.10
```

Expected: forwarder running, hostname changed, Controller reachable, port `9997` open.

## Part 3 - Data in Splunk

| Search | Expected |
|--------|----------|
| `index="main" host=* \| table host \| dedup host` | Controller, Agent1, Agent2, Agent3, localhost |
| `... \| stats count` | 5 |
| `index=main sourcetype=top host=* \| table host,cpu_load_percent, -time \| dedup host` | One row per host |
| failed ssh login, then the `auditd` search | New failed-login events |

## Part 4 - Investigations

| Check | Expected |
|-------|----------|
| Spray upload | "File has been uploaded successfully" |
| Spray events | 4,234 events |
| Timecharts | A flat rate of about 310 to 367 events per 10 seconds |
| Minty searches | The answers in [investigations.md](investigations.md) |

## Part 5 - SOAR

| Check | Expected |
|-------|----------|
| Container | `Suspicious IP Investigations`, High, TLP:AMBER, 2 artifacts |
| Playbook run | Status Done, `filter_1()` and the code block listed in the log |
| Debug output | Lists of destination addresses and domains (needs the filter fix in [soar-playbook.md](soar-playbook.md)) |

## Part 6 - Final checklist

- [ ] All VMs have different MAC addresses and hostnames
- [ ] Controller reachable at `http://<controller-ip>:8000`
- [ ] Receiving enabled on `9997`
- [ ] Three agents forwarding
- [ ] Five hosts in the host search
- [ ] Spray data indexed and both timecharts drawn
- [ ] Malware questions answered from the searches
- [ ] SOAR container, artifacts and playbook created and run
