# Identity governance remediation and namespace standardization

**Milestone date:** December 19, 2026  
**Environment:** Personal, non-production hybrid IAM engineering lab  
**Status:** Existing identity inventory reconciled; new naming workflow validated with one pilot.

## 1. Problem and objective

The lab had accumulated synchronized and cloud-only users using inconsistent sign-in names and the same parent domain intended for real organizational use. Some synthetic accounts also retained unsuitable mail attributes or aliases.

Before importing a larger simulated workforce, the objective was to establish a consistent identity namespace, separate lab data from real organizational addresses, preserve existing Entra user objects, and enforce the standard in automated provisioning.

All domains in this public document are illustrative. The employee identities were synthetic test records; no actual employee, customer or patient data was involved.

## 2. Identity naming and source of authority

| Identity type | Standard | Authority |
| --- | --- | --- |
| Synthetic workforce employee | `firstname.lastname@lab.example.com` | On-premises Active Directory, synchronized to Entra ID |
| Existing functional or regression account | Preserve its unique legacy identifier under `@lab.example.com` | Active Directory |
| Future functional tests | Use a distinct, documented lab identifier; never the real organizational namespace | Active Directory unless explicitly designed as cloud-only |
| Real organizational identity | Reserved parent namespace, illustrated by `@example.com` | Managed separately |
| Selected emergency or cloud-native administration | Separate, deliberately cloud-only accounts | Entra ID |

Standard employee UPN and AD `mail` use the lower-case first-name/last-name format. The existing `sAMAccountName` is retained during remediation to avoid breaking identifier-based automation. Functional test accounts may deliberately have no mail attribute.

A UPN or populated mail attribute is an identity/directory attribute, not proof of a licensed or deliverable mailbox. No new production mail service or DNS mail-routing change was required for this exercise.

## 3. Remediation procedure

1. Inventory Active Directory users, enabled state, OU, UPN, mail and proxy addresses.
2. Inventory the Entra directory using Microsoft Graph, recording object IDs, UPN, mail, proxy addresses, account enabled state and on-premises synchronization state. Review deleted users and potential identity conflicts before changes.
3. Confirm the dedicated lab subdomain is verified. Define naming and exclusions; keep administrative, service and built-in identities outside employee remediation.
4. Back up affected AD attributes before modification and preview the proposed changes. Check for duplicate UPN, mail and SMTP values. Use the account's existing identity, rather than creating a replacement.
5. Remediate one pilot employee in AD, request delta synchronization and verify the resulting cloud UPN and mail attributes.
6. Apply the approved mapping to 19 remaining synchronized lab users, preserving their identifiers and enabled/disabled state. The employee marked offboarded remained disabled for a future rehire exercise.
7. Migrate five existing cloud-only synthetic employees to AD authority, retaining their original Entra objects. See [Cloud-to-hybrid identity migration](cloud-to-hybrid-migration.md).
8. Reconcile the final Graph inventory against the original before proceeding with new workforce provisioning.

After the initial batch, the delta synchronization request returned success on the Entra Connect server. A request result does not prove export completion; independent Graph validation followed.

![Cropped console showing the delta synchronization request returning Success](evidence/identity-remediation/delta-sync-request.png)

## 4. Reconciliation results

The following is a sanitized rollup of the observed Graph inventory before the separate Jenkins provisioning pilot.

| Measure | Before | After |
| --- | ---: | ---: |
| Existing Entra user objects | 26 | 26 |
| Existing lab identities using the dedicated lab namespace | 0 of 25 | 25 of 25 |
| Lab users synchronized from AD | 20 | 25 |
| Cloud-only synthetic employee accounts | 5 | 0 |
| Separate cloud-only organizational identity | 1 | 1 |
| Existing Entra object IDs retained | — | 26 of 26 |
| Distinct Entra object IDs in final inventory | — | 26 |
| Lab account enabled state | — | 13 enabled; 12 disabled |
| Lab users with populated mail attributes | — | 7 employee identities |
| Lab UPN, mail or SMTP proxy addresses using the reserved parent namespace or external organizational email | Initially present | 0 |

Some synchronized objects retain system-generated Microsoft tenant routing aliases; these are not organizational parent-domain addresses. The 18 functional/regression test identities retained their unique sign-in identifiers and null mail attributes where appropriate.

The preserved object IDs show that the observed directory reconciliation did not replace the original objects. The result does not establish successful interactive sign-in, mail delivery or every effective permission.

## 5. Preventing recurrence in provisioning automation

The Jenkins create-user job was updated to supply the dedicated lab UPN suffix to the locally deployed PowerShell provisioning script. The updated workflow derives a normalized lower-case employee address from the given and family names, independently of the AD logon identifier. It sets UPN and mail, checks conflicts and validates the managed group before completion; it then invokes the existing shared synchronization component.

The pilot created a new synthetic test identity through Jenkins, verified its AD group membership, confirmed account enablement, and requested delta synchronization. Subsequent Entra verification showed that the account was enabled and synchronized from on-premises AD.

| Pilot check | Observed result |
| --- | --- |
| AD UPN and mail | `naming.pilot@lab.example.com` (sanitized example) |
| AD direct managed access group | Verified by Jenkins |
| AD account enabled | True |
| Entra Connect delta sync request | Successful |
| Jenkins build status | SUCCESS |
| Entra account enabled | Yes |
| Entra on-premises sync enabled | Yes |

![Cropped Jenkins console showing the successful delta synchronization request and completed build](evidence/identity-remediation/jenkins-provisioning-success.png)

![Cropped Entra user properties showing the account enabled and on-premises sync enabled](evidence/identity-remediation/entra-pilot-sync-status.png)

The pilot is an additional identity, not included in the previous 26-object reconciliation. No change to the existing offboarding identity lookup or OU boundaries was required for the naming update.

A [sanitized provisioning reference](../scripts/provisioning/New-ADTestUser-NamingExample.ps1) illustrates the updated design. It is a reconstructed example for portfolio review, not a byte-for-byte export of the deployed script or a separately executed test artifact. The previous [provisioning script](../scripts/provisioning/New-ADTestUser.ps1) remains in the repository for historical context.

## 6. Validation boundaries and next steps

- Re-run negative-path regression tests against the exact revised provisioning script, including duplicate addresses, disallowed groups and invalid names.
- Add a cloud-wide and deleted-object conflict check prior to bulk provisioning; the local script checks AD only.
- Test interactive authentication and review effective memberships and privileged assignments independently.
- Complete the separate administrative account and emergency-access hardening work before relying on this lab for operational administration.
- Preserve the disabled employee for a separate rehire lifecycle project.

**Next phase: Enterprise Workforce Provisioning.** Introduce a controlled synthetic employee dataset with unique identifiers, fictional department and role assignments, validated group mappings and auditable bulk provisioning. Do not use real organizational email addresses, external personal contact details or real healthcare data.

## Evidence handling

The three evidence images are genuine lab screenshots cropped to remove unrelated account and environment details. The tabular results are transcribed summaries, not fabricated Graph screenshots. Raw exports, domain names, tenant identifiers, source anchors, object GUIDs, passwords and individual contact details remain private.
