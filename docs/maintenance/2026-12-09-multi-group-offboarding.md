# Multi-Group Offboarding Remediation

Date: December 9, 2026

## Objective

Investigate the historical provisioning group-mapping discrepancy
and validate the hybrid identity lifecycle automation.

## Findings

The historical provisioning discrepancy was not reproduced.
All four supported groups were correctly assigned in AD.

A separate offboarding defect was reproduced: the automation
removed only the configured Helpdesk group while reporting
successful offboarding for an IT account that retained membership.

## Root cause

The provisioning workflow supported four managed security groups,
but the offboarding workflow supported only one configured group.

Its final membership validation was restricted to that same group.

## Remediation

- Replaced the single-group configuration with AD_OFFBOARD_GROUPS.
- Introduced an explicit four-group allowlist.
- Added managed group configuration validation.
- Implemented multi-group membership removal.
- Added final verification across all managed groups.
- Preserved OU boundaries and repeated execution support.
- Preserved the shared Entra Connect synchronization workflow.
- Retained existing delegated permissions without privilege expansion.
- Created and verified a rollback copy before deployment.

## Regression results

| Test | Result |
| --- | --- |
| IT offboarding recovery | Passed |
| Helpdesk lifecycle | Passed |
| Finance lifecycle in AD | Passed |
| HR lifecycle in AD | Passed |
| Multiple managed membership removal | Passed |
| Repeated offboarding | Passed |

All six Jenkins scenarios passed.

Independent final AD verification confirmed five disabled
accounts, five correct Disabled Users OU placements and
zero residual direct AD group memberships.

## Hybrid verification

Cloud account disablement and managed group removal were
verified for the IT and Helpdesk scenarios.

Final cloud verification for Finance, HR and the multi-group
account remains pending confirmation.

## Additional governance finding

An overly permissive cloud-only dynamic membership rule
was identified during testing.

No application, license or Conditional Access group
dependencies were identified in the reviewed configurations.
Azure RBAC visibility was limited.

Dynamic membership processing was paused. Existing
memberships remain and permanent retirement is deferred.

## Scope and limitations

- Personal, non-production IAM engineering environment.
- Removal is limited to approved direct AD group memberships.
- Unmanaged memberships and primary groups are preserved.
- Cloud-only group removal is outside the automation scope.
- Cloud session revocation is not implemented.
- A successful synchronization request requires separate
  cloud state verification.
- Historical security boundary tests were not rerun as part
  of this regression batch.

## Outcome

The confirmed single-group offboarding defect was corrected
and validated through controlled regression testing without
expanding the Jenkins service account's privileges.

Additional recurring operating cost: none.
