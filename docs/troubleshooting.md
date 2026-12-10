# Troubleshooting

| Part | Problem |
|------|---------|
| 1 | Agent does not show in Splunk |
| 2 | Two hosts appear as one |
| 3 | Add-on data missing |
| 4 | Splunk Web not reachable |
| 5 | Uploaded CSV not searchable |
| 6 | SOAR playbook does nothing |

## Part 1 - Agent does not show in Splunk

1. Leave it a few minutes after the first start.
2. `ping <agent-ip>` from the host. If it fails, reboot the agent, then restart VMware: shut all VMs down, close VMware, end any `vmware*` processes in Task Manager, reopen and power on the Controller first.
3. On the agent: `~/splunkforwarder/bin/splunk list forward-server` should show the Controller as active.
4. On the Controller: `ss -ltn | grep 9997`. If nothing listens, enable receiving (Settings → Forwarding and receiving).
5. Firewall: `sudo firewall-cmd --list-ports` should include `9997/tcp`. `sudo setenforce 0` rules out SELinux for the test.
6. Check the forwarder's log: `tail ~/splunkforwarder/var/log/splunk/splunkd.log`.

## Part 2 - Two hosts appear as one

Cloned or extracted VMs keep the same hostname and MAC. Change both (`hostnamectl set-hostname`, VMware Generate MAC), reboot, and restart the forwarder.

## Part 3 - Add-on data missing

The add-on inputs are disabled by default. Confirm `local/inputs.conf` contains `disabled = false` for the inputs you need, then restart Splunk. Do **not** replace every `1` with `0` in the file: that changes intervals and other numbers too. Use the targeted `sed` in `scripts/setup-controller.sh`.

## Part 4 - Splunk Web not reachable

`~/splunk/bin/splunk status`, `ss -ltn | grep 8000`, open `8000/tcp` in the firewall and use the Controller's current address (DHCP leases can change; use static addresses).

## Part 5 - Uploaded CSV not searchable

Search **All time**: the events are from 2019, so the default time range shows nothing. Confirm the index (`summary` or `main`) and sourcetype (`csv`) chosen at upload.

## Part 6 - SOAR playbook does nothing

If the log says `returned 0 filtered artifacts`, the filter conditions matched nothing, so the code block never ran. See Part 6 of [soar-playbook.md](soar-playbook.md). If the VM has no address, run `sudo dhclient ens160`.
