# Hybrid Identity Lab - AD User Provisioning (sanitized reference)
# Reconstructed from the documented naming pilot; not the exact deployed file.
# Illustrative non-production namespace; adapt and test in an isolated lab.
# The shared sync script must be present in the repository's layout.

$ErrorActionPreference = 'Stop'

function ConvertTo-EmailName {
    param([Parameter(Mandatory = $true)][string]$Name)

    $Normalized = $Name.Trim().Normalize([Text.NormalizationForm]::FormD)
    $Normalized = ($Normalized -replace '\p{M}', '') -replace "[\s'\u2019]", ''
    $Normalized = $Normalized.ToLowerInvariant()
    if ($Normalized -notmatch '^[a-z0-9]+(-[a-z0-9]+)*$') {
        throw 'Name is not compatible with the lab naming standard.'
    }
    return $Normalized
}

try {
    Import-Module ActiveDirectory

    $FirstName = $env:FIRST_NAME
    $LastName  = $env:LAST_NAME
    $Username  = $env:USERNAME
    $GroupName = $env:GROUP_NAME
    $UPNSuffix = $env:AD_UPN_SUFFIX
    $TargetOU  = $env:AD_TARGET_OU
    $SyncServer = $env:ENTRA_SYNC_SERVER

    foreach ($Value in @($FirstName, $LastName, $Username, $GroupName,
            $UPNSuffix, $TargetOU, $SyncServer, $env:INITIAL_PASSWORD)) {
        if ([string]::IsNullOrWhiteSpace($Value)) {
            throw 'A required parameter, configuration value or secret is missing.'
        }
    }

    $FirstName = $FirstName.Trim()
    $LastName = $LastName.Trim()
    $Username = $Username.Trim()
    $GroupName = $GroupName.Trim()

    # Deliberate namespace and OU boundaries. Replace BOTH example values
    # only for an approved, isolated lab. Do not point this example at production.
    $ApprovedSuffix = 'lab.example.com'
    $ApprovedOU = 'OU=Users,OU=JenkinsAutomation,DC=lab,DC=example,DC=com'
    if ($UPNSuffix -ne $ApprovedSuffix -or $TargetOU -ne $ApprovedOU) {
        throw 'Configuration is outside the approved lab namespace or managed OU.'
    }

    # Restrict characters before constructing the LDAP filter.
    if ($Username -notmatch '^[a-zA-Z0-9][a-zA-Z0-9._-]{0,19}$') {
        throw 'Invalid sAMAccountName for this lab workflow.'
    }

    $DisplayName = "$FirstName $LastName"
    $LocalPart = "$(ConvertTo-EmailName $FirstName).$(ConvertTo-EmailName $LastName)"
    $UPN = "$LocalPart@$ApprovedSuffix"
    if ($LocalPart.Length -gt 64) {
        throw 'Generated address local part exceeds 64 characters.'
    }

    $ApprovedGroups = @(
        'GG_IT_Users',
        'GG_Helpdesk_Users',
        'GG_Finance_Users',
        'GG_HR_Users'
    )
    if ($GroupName -notin $ApprovedGroups) {
        throw 'Requested group is not an approved workforce security group.'
    }

    $SyncScript = Join-Path $PSScriptRoot '..\entra-sync\Invoke-EntraDeltaSync.ps1'
    if (-not (Test-Path -LiteralPath $SyncScript -PathType Leaf)) {
        throw 'Shared synchronization script not found.'
    }

    # Use a consistent writable domain controller for checks and mutations.
    $DC = (Get-ADDomainController -Discover -Writable).HostName
    Get-ADOrganizationalUnit -Identity $ApprovedOU -Server $DC | Out-Null
    $Group = Get-ADGroup -Identity $GroupName -Server $DC
    if ($Group.GroupCategory -ne 'Security') {
        throw 'Requested group is not a security group.'
    }

    # AD conflict check only. Cloud-wide/deleted-object checks are separate.
    $Filter = "(|(sAMAccountName=$Username)(userPrincipalName=$UPN)(mail=$UPN)(proxyAddresses=smtp:$UPN))"
    if (Get-ADObject -LDAPFilter $Filter -Server $DC) {
        throw 'Existing AD identity or address conflict. No account was created.'
    }

    $Password = ConvertTo-SecureString $env:INITIAL_PASSWORD -AsPlainText -Force

    # Preserve the caller's logon identifier; derive the employee UPN separately.
    # Hold the account disabled until the requested group membership is confirmed.
    $User = New-ADUser -Server $DC -Name $DisplayName -DisplayName $DisplayName `
        -GivenName $FirstName -Surname $LastName -SamAccountName $Username `
        -UserPrincipalName $UPN -EmailAddress $UPN -Path $ApprovedOU `
        -AccountPassword $Password -Enabled $false -PassThru

    Add-ADGroupMember -Identity $Group -Members $User -Server $DC
    $Check = Get-ADUser -Identity $User.ObjectGUID -Server $DC -Properties MemberOf
    if ($Check.MemberOf -notcontains $Group.DistinguishedName) {
        throw 'Managed group verification failed. Inspect the disabled AD object.'
    }

    Enable-ADAccount -Identity $User.ObjectGUID -Server $DC

    $Final = Get-ADUser -Identity $User.ObjectGUID -Server $DC -Properties mail, MemberOf, DisplayName
    if (-not $Final.Enabled -or $Final.UserPrincipalName -cne $UPN -or
        $Final.mail -cne $UPN -or $Final.DisplayName -ne $DisplayName -or
        $Final.MemberOf -notcontains $Group.DistinguishedName) {
        throw 'Final AD verification failed. Inspect the account before retrying.'
    }

    Write-Host "User created: $Username"
    Write-Host "Group membership verified: $GroupName"
    $Final | Select-Object DisplayName, SamAccountName, UserPrincipalName, mail, Enabled |
        Format-List

    Write-Host 'Requesting Microsoft Entra Connect delta sync...'
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $SyncScript
    if ($LASTEXITCODE -ne 0) {
        throw 'Shared sync request failed. AD changes may already be committed.'
    }

    Write-Host 'Provisioning workflow completed.'
    Write-Host 'Cloud synchronization verification required.'
    exit 0
}
catch {
    Write-Host "ERROR: $($_.Exception.Message)"
    exit 1
}
