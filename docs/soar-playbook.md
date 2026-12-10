# Splunk SOAR Playbook

Build an event container, two artifacts and a playbook with a filter and a custom Python code block, then run it.

| Part | Task |
|------|------|
| 1 | Event container |
| 2 | Artifacts |
| 3 | Playbook |
| 4 | Custom code |
| 5 | Run and read the log |
| 6 | Improvements |

---

## Part 1 - Event container

Create an event in **Sources → Events → + Event**:

| Field | Value |
|-------|-------|
| Name | `Suspicious IP Investigations` |
| Label | `events` |
| Severity | High |
| Sensitivity | TLP:AMBER |

[Screenshot 16](../screenshots/16-soar-event-container.png) shows the container in the event list with 2 artifacts.

## Part 2 - Artifacts

Add two artifacts to the container ([screenshot 17](../screenshots/17-soar-artifacts.png)):

| Name | Severity | CEF field |
|------|----------|-----------|
| `IP Detail` | Medium | `destinationAddress` |
| `WWW.Domain_Detail` | High | `destinationAddress` |

The destination addresses used in the lab were sample values that are not valid IPv4 addresses (an octet over 255). Use real documentation addresses (`192.0.2.x`, `198.51.100.x`) in your own run.

## Part 3 - Playbook

Create a playbook in **Playbooks → + Playbook** ([screenshot 18](../screenshots/18-soar-playbook-graph.png)):

```mermaid
flowchart TD
    S[Start] --> F{Filter: filter_1}
    F -->|Condition 1: destinationAddress| C[Code: IP_Domain_Process]
    F -->|Condition 2: destinationDnsDomain| C
    C --> E[End]
```

Filter block `filter_1`, operator **or**:

| Condition | Left side | Operator | Right side |
|-----------|-----------|----------|------------|
| 1 | `artifact:*.cef.destinationAddress` | `==` | a value to match (see Part 6) |
| 2 | `artifact:*.cef.destinationDnsDomain` | `==` | a value to match (see Part 6) |

Code block `IP_Domain_Process` takes two input parameters: `artifact:*.cef.destinationAddress` and `artifact:*.cef.destinationDnsDomain`.

## Part 4 - Custom code

The hand-written part of the code block ([screenshot 19](../screenshots/19-soar-playbook-code.png), full file [../playbooks/ip_domain_process.py](../playbooks/ip_domain_process.py)):

```python
container_artifact_data = phantom.collect2(
    container=container,
    datapath=["artifact:*.cef.destinationAddress", "artifact:*.cef.destinationDnsDomain"],
)
container_artifact_cef_item_0 = [item[0] for item in container_artifact_data]
container_artifact_cef_item_1 = [item[1] for item in container_artifact_data]

phantom.debug("Destination address: ")
phantom.debug(container_artifact_cef_item_0)
phantom.debug("Destination DNS: ")
phantom.debug(container_artifact_cef_item_1)
```

`phantom.collect2` gathers the two CEF fields from every artifact into a list of rows. The two list comprehensions split them into one list of addresses and one list of domains, and `phantom.debug` writes them to the playbook log.

## Part 5 - Run and read the log

Open the container and use **Playbook** to run it, or use the editor's **Test** panel.

| Run | Scope | Screenshot |
|-----|-------|------------|
| 1 | New Artifacts (14:12:48) | [20](../screenshots/20-soar-run-artifact-1.png) |
| 2 | Artifact (14:17:30) | [21](../screenshots/21-soar-run-artifact-2.png) |
| Container status | Playbook Status dialog | [22](../screenshots/22-soar-playbook-status.png) |

What the log shows in both runs: `on_start()` called → `filter_1()` called → `phantom.collect()` found 2 artifacts → each condition was evaluated against the artifact values.

## Part 6 - Improvements

In the lab runs the filter returned **0 filtered artifacts** and the log ends with "No actions or custom functions were executed", so the code block did not run its debug output. The conditions compared each artifact value with `*`, but in SOAR the right-hand side of `==` is a literal value, not a wildcard, so nothing matched.

| Fix | How |
|-----|-----|
| Match any non-empty value | Try a different operator (for example `!=` against an empty value) instead of `== *`, and test it in the Playbook Debugger |
| Match a specific indicator | Put the real address or domain on the right-hand side |
| Skip the filter for a first test | Connect Start straight to the code block to confirm the code and fields work |

After the fix, the debug lines should show the list of addresses and the list of domains. Check this in the Playbook Debugger and add a screenshot of the working run.
