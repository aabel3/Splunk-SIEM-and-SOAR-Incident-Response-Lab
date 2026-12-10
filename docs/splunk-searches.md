# Splunk Searches

Host inventory and system searches, run in **Search & Reporting** on the Controller. All of them are also in [../queries/host-inventory.spl](../queries/host-inventory.spl).

| Part | Search | Shows | Screenshot |
|------|--------|-------|------------|
| 1 | `index=*` | Every index and event | [03](../screenshots/03-index-all.png) |
| 2 | `index=main host=*` | All events in `main` | [04](../screenshots/04-main-all-hosts.png) |
| 3 | `index="main" host=* \| table host \| dedup host` | One row per host | [05](../screenshots/05-host-table-dedup.png) |
| 4 | `... \| stats count` | Number of hosts | [06](../screenshots/06-host-count.png) |
| 5 | `... \| stats count \| rename count as "Count of Servers"` | Same, readable name | [07](../screenshots/07-count-of-servers.png) |
| 6 | user accounts search | User, ID, group, home directory | [08](../screenshots/08-user-accounts.png) |
| 7 | user list, 24 hours | Accounts seen in the last day | [09](../screenshots/09-user-list-24h.png) |
| 8 | CPU load search | CPU load per host | [10](../screenshots/10-cpu-load-per-host.png) |
| 9 | failed-login search | Failed ssh logins | [11](../screenshots/11-failed-login-attempts.png) |

## Part 1 - All indexes and events

```
index=*
index=main host=*
```

`index=*` searches every index. `index=main host=*` narrows to the default index and shows events from every forwarder. Use **Smart Mode** and a time range such as **Last 24 hours**.

## Parts 3 to 5 - Host inventory

```
index="main" host=* | table host | dedup host
index="main" host=* | table host | dedup host | stats count
index="main" host=* | table host | dedup host | stats count | rename count as "Count of Servers"
```

`table host` keeps one column, `dedup host` removes repeats, `stats count` counts the rows and `rename` changes the column heading. The count is **5**: the Controller, three agents and `localhost`. The result in the lab screenshots varied between 5 and 6 while the cloned Controller was reporting too.

## Parts 6 and 7 - User accounts

```
index=main source="unix:useraccounts" sourcetype="unix:useraccounts" | table host,user,user_id,user_group,home* | dedup user
index=main source="unix:useraccounts" sourcetype="unix:useraccounts" | dedup user | table user
```

Listing every account (root, `sshd`, `chrony`, `tcpdump`, `polkitd` and the login user) is a quick check for **unexpected accounts**, a typical persistence sign.

## Part 8 - CPU load

```
index=main sourcetype=top host=* | table host,cpu_load_percent, -time | dedup host
```

`dedup host` keeps the newest event per host, so this is the current CPU load per server. In the lab: Controller 5.9, Agent1 6.2, Agent2 6.2, Agent3 0.0.

## Part 9 - Failed logins

Try `ssh user@<agent-ip>` with a wrong password, then:

```
index=main source="auditd" ("failed") user | table user,host,-time
```

The lab run found 13 events across the Controller and agents.
