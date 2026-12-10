# Third-Party Breach Response Playbook

**Scenario:** a vendor that provides cloud storage is compromised, and the organisation keeps sensitive client data on that vendor's infrastructure.

**Objective:** respond to a third-party breach by assessing the risk, limiting the damage and meeting regulatory and contractual obligations.

## Flow

```mermaid
flowchart TD
    A[1. Detection and notification] --> B[2. Assessment]
    B --> C[3. Containment]
    C --> D[4. Eradication]
    D --> E[5. Recovery]
    E --> F[6. Post-incident review]
    F -.->|lessons learned| A
```

## Steps

| Phase | Action | Detail |
|---|---|---|
| 1. Detection and notification | Monitor | Watch alerts from the vendor and news sources |
| | Confirm | Verify the breach directly with the vendor |
| | Notify | Inform management, legal and the IT security team |
| 2. Assessment | Identify assets | List which assets and data are shared with the vendor |
| | Impact analysis | Decide how the breach could affect the organisation |
| | Compliance check | Identify regulatory and contractual notification duties |
| 3. Containment | Access control | Temporarily restrict access to the shared systems or services |
| | Segregate | Isolate potentially compromised systems from critical infrastructure |
| | Coordinate | Work with the vendor to understand their containment measures |
| 4. Eradication | Revise credentials | Rotate credentials, keys and tokens linked to the vendor |
| | Patch | Update integrations and software that could be abused |
| 5. Recovery | Restore | Reconnect services after the security measures are validated |
| | Validate data | Check integrity and look for unauthorised changes |
| | Communicate | Inform affected clients and partners where required |
| 6. Post-incident review | Lessons learned | Hold a retrospective to find gaps in the response |
| | Update policy | Tighten security clauses in the vendor contract |
| | Training | Train the teams involved |

## Where Splunk and SOAR fit

| Phase | Splunk / SOAR support |
|---|---|
| Detection | Search and alert on connections to and from the vendor's address ranges |
| Assessment | Use SPL to list the hosts and accounts that touched the vendor's services |
| Containment | A SOAR playbook can block the vendor's addresses or disable shared accounts (see [SOAR playbook](../docs/soar-playbook.md)) |
| Review | Keep the SOAR container, artifacts and playbook run log as the incident record |
