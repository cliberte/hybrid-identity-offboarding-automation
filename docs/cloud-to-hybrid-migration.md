# Cloud-only to hybrid identity migration

**Milestone date:** December 19, 2026  
**Scope:** Five synthetic workforce identities in a non-production Microsoft Entra and Active Directory lab.

## Objective

Bring existing cloud-only workforce test users under Active Directory authority without replacing their Entra user objects. The separate cloud-only organizational administrator was excluded from migration.

## Approach

```mermaid
flowchart TD
    A["Inventory existing cloud user"] --> B["Review roles and conflicts"]
    B --> C["Align UPN and primary SMTP to lab namespace"]
    C --> D["Prepare corresponding AD user"]
    D --> E["Confirm enabled state and sync scope"]
    E --> F["Request Entra Connect delta sync"]
    F --> G["Validate existing Entra object ID and sync state"]
    G --> H["Reconcile UPN, mail and proxy addresses"]
```

The lab already had Password Hash Synchronization enabled and permitted soft matching of eligible objects at the time of migration. The observed settings were not weakened or changed for this exercise. This was a controlled migration of known synthetic, non-privileged workforce users; do not apply it indiscriminately to privileged or unknown production accounts.

### Pilot migration

- Recorded the cloud user's existing object ID, UPN, mail, proxy addresses, sync state and license state.
- Updated the cloud UPN and mail to the dedicated lab namespace before creating the corresponding AD account.
- Identified stale aliases which remained following the cloud-side address change.
- Created the corresponding AD identity with aligned UPN, mail and primary SMTP address. An initial password-policy rejection left a disabled AD object; inspected it, set a policy-compliant password securely and enabled that same object rather than creating another or weakening password policy.
- Requested synchronization and independently verified the original cloud object ID, `onPremisesSyncEnabled: true`, populated source anchor, expected lab UPN/mail and enabled state.
- Reconciled proxy addresses; stale organizational aliases were no longer present in the synchronized result.

The source anchor itself is intentionally not published.

### Remaining four identities

Before migrating the batch, reviewed the accounts and their privileged-role implications. Confirmed intended workforce accounts were eligible for matching, staged the corresponding AD users, applied the new address attributes and passwords, and brought them into the synchronized OU scope. Requested delta synchronization and reconciled the existing cloud IDs and identity attributes.

A separate privileged-role removal was planned as part of the review. Migration results are confirmed, but a separate post-change privileged-role assignment export is not included here.

## Outcome

| Validation | Observed result |
| --- | --- |
| Cloud-only synthetic employees in scope | 5 |
| Original cloud object IDs retained | 5 of 5 |
| Converted to synchronized AD authority | 5 of 5 |
| Final UPN and mail use the lab namespace | 5 of 5 |
| Additional duplicate objects detected in final reconciliation | 0 |
| Unrelated cloud-only organizational account | Preserved |

Verified using before/after Graph identity inventories and AD account inspection. These results demonstrate identity matching and synchronization, not an interactive authentication or mailbox-delivery test.

## Operational and security considerations

- Account matching transfers authority over synced attributes to AD; validate and preserve the original identity and review its existing permissions first.
- Password Hash Synchronization may change the credential used by a matched cloud account. Password policy must remain enforced.
- Synchronization errors or partially created objects must be inspected before retrying; avoid blindly rerunning creation.
- Review soft/hard matching protections and privileged-role assignments separately after completing the migration. Do not change tenant security controls simply to force a match.
- Keep raw Graph output, tenant IDs, individual object IDs, source anchors and passwords out of public documentation.
- The remaining cloud-only administrator and future emergency-access accounts are outside this workforce migration.

See [Identity governance remediation and namespace standardization](identity-governance-remediation.md) for the naming policy, reconciliation results and Jenkins pilot.
