# Research

| Part | Topic |
|------|-------|
| 1 | MITRE ATT&CK T1559: Inter-Process Communication |
| 2 | Capital One breach (2019) |

---

## Part 1 - MITRE ATT&CK T1559

**T1559 Inter-Process Communication** is an *Execution* technique. Adversaries abuse the mechanisms that let processes talk to each other to run code, often through trusted software. It applies to Windows, Linux and macOS. It has sub-techniques:

| ID | Name | Platform | How it is abused |
|----|------|----------|------------------|
| T1559.001 | Component Object Model (COM) | Windows | COM lets a client call methods on a local or remote server object. Adversaries invoke COM objects to run code, for example automating Office to execute a payload |
| T1559.002 | Dynamic Data Exchange (DDE) | Windows | DDE is a client-server protocol for sharing data between applications. A document with a malicious DDE field (Word, Excel) can run commands without a macro |
| T1559.003 | XPC Services | macOS | XPC is the IPC mechanism of macOS and iOS. Abused to run code in other processes |

### Examples of use (from the MITRE procedure examples)

| Sub-technique | Groups / malware named by MITRE |
|---------------|--------------------------------|
| COM (T1559.001) | Gamaredon Group, MuddyWater, Gelsemium, Ursnif |
| DDE (T1559.002) | KeyBoy, HAWKBALL, Leviathan |

Check the MITRE page for the current list and for the group you want to name, then link the report for any campaign you cite. The exact groups listed change as MITRE updates the entries.

### Detection and mitigation (summary)

- Monitor process creation by Office applications (Word or Excel spawning `cmd.exe` or PowerShell)
- Disable automatic DDE link updates in Office and enable Attack Surface Reduction rules
- Block Office child-process creation and unsigned macros/COM abuse where possible

---

## Part 2 - Capital One breach

### Summary

| Item | Detail |
|------|--------|
| Disclosed | July 19, 2019 |
| Affected | More than 100 million people in the US and Canada |
| Attacker | Paige Thompson, a former Amazon Web Services engineer |
| Platform | Capital One's cloud environment on **AWS** |
| Data | Personal information in S3 storage, including credit-application data |

### Root cause

A **misconfigured web application firewall (ModSecurity) running on an AWS EC2 instance** could be tricked by a **server-side request forgery (SSRF)**. The attacker made the server request the **EC2 instance metadata service** (`169.254.169.254`), which returned the **temporary credentials of the IAM role** attached to that instance. That role had **over-broad permissions to S3**, so the attacker used the credentials to list and copy data from many S3 buckets.

```mermaid
flowchart LR
    A[Attacker] -->|crafted request| B[Misconfigured WAF on EC2]
    B -->|SSRF to metadata service| C[Instance metadata 169.254.169.254]
    C -->|temporary IAM role credentials| A
    A -->|S3 list and copy with role permissions| D[(S3 buckets)]
```

### Lessons

| Weakness | Control |
|----------|---------|
| WAF misconfiguration allowed SSRF | Harden and test WAF rules; validate and restrict outbound requests from the server |
| Metadata service reachable and returning role credentials | Require **IMDSv2** (session tokens) and block the metadata address for application traffic |
| IAM role with broad S3 access | **Least privilege**: scope roles to the buckets and actions needed |
| Not detected quickly | Alert on unusual role usage and large S3 reads (CloudTrail, GuardDuty) |

### Sources

- Krebs on Security, *What We Can Learn from the Capital One Hack*: https://krebsonsecurity.com/2019/08/what-we-can-learn-from-the-capital-one-hack/
- Capital One public statement (July 2019) and the US Department of Justice press release on the arrest of Paige Thompson
- AWS documentation: instance metadata service version 2 (IMDSv2)
