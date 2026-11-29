param(
    [string]$CsvPath = "C:\JML\hr_feed.csv",
    [string]$DomainDN = "DC=corp,DC=local",
    [string]$BaseOU = "OU=_Corp,DC=corp,DC=local"
)

Import-Module ActiveDirectory -ErrorAction Stop

$rows = Import-Csv -Path $CsvPath

foreach ($row in $rows) {
    $sam = $row.SamAccountName.Trim()
    $dept = $row.Department.Trim()
    $deptOU = "OU=$dept,OU=Departments,$BaseOU"
    $disabledOU = "OU=Disabled Users,$BaseOU"
    $targetGroup = "SG_${dept}_Users"
    $upn = "$sam@corp.local"
    $fullName = "$($row.FirstName) $($row.LastName)"

    switch ($row.Action.Trim()) {
        "Joiner" {
            $existing = Get-ADUser -Filter "SamAccountName -eq '$sam'" -ErrorAction SilentlyContinue
            if (-not $existing) {
                $securePass = ConvertTo-SecureString "P@ssw0rd123!" -AsPlainText -Force
                New-ADUser `
                    -Name $fullName `
                    -GivenName $row.FirstName `
                    -Surname $row.LastName `
                    -SamAccountName $sam `
                    -UserPrincipalName $upn `
                    -Path $deptOU `
                    -Department $dept `
                    -Title $row.Title `
                    -AccountPassword $securePass `
                    -Enabled ([bool]::Parse($row.Enabled)) `
                    -ChangePasswordAtLogon $false
                Write-Host "[JOINER] Created $sam in $deptOU" -ForegroundColor Green
            }
            if (Get-ADGroup -Filter "Name -eq '$targetGroup'" -ErrorAction SilentlyContinue) {
                Add-ADGroupMember -Identity $targetGroup -Members $sam -ErrorAction SilentlyContinue
                Write-Host "[JOINER] Added $sam to $targetGroup" -ForegroundColor Green
            }
        }
        "Mover" {
            $user = Get-ADUser -Identity $sam -Properties MemberOf -ErrorAction SilentlyContinue
            if ($user) {
                Move-ADObject -Identity $user.DistinguishedName -TargetPath $deptOU
                Set-ADUser -Identity $sam -Department $dept -Title $row.Title

                foreach ($groupDN in $user.MemberOf) {
                    $grp = Get-ADGroup -Identity $groupDN
                    if ($grp.Name -like "SG_*_Users" -and $grp.Name -ne $targetGroup) {
                        Remove-ADGroupMember -Identity $grp.Name -Members $sam -Confirm:$false
                    }
                }
                if (Get-ADGroup -Filter "Name -eq '$targetGroup'" -ErrorAction SilentlyContinue) {
                    Add-ADGroupMember -Identity $targetGroup -Members $sam -ErrorAction SilentlyContinue
                }
                Write-Host "[MOVER] Moved $sam to $deptOU and updated group to $targetGroup" -ForegroundColor Yellow
            }
        }
        "Leaver" {
            $user = Get-ADUser -Identity $sam -Properties MemberOf -ErrorAction SilentlyContinue
            if ($user) {
                Disable-ADAccount -Identity $sam
                foreach ($groupDN in $user.MemberOf) {
                    $grp = Get-ADGroup -Identity $groupDN
                    if ($grp.Name -like "SG_*") {
                        Remove-ADGroupMember -Identity $grp.Name -Members $sam -Confirm:$false
                    }
                }
                Move-ADObject -Identity $user.DistinguishedName -TargetPath $disabledOU
                Write-Host "[LEAVER] Disabled and moved $sam to $disabledOU" -ForegroundColor Red
            }
        }
        default {
            Write-Warning "Unknown action '$($row.Action)' for $sam"
        }
    }
}
