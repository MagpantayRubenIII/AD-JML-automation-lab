# Active Directory JML (Joiner, Mover, Leaver) Automation Lab

## Overview
This lab demonstrates automated identity lifecycle management in Active Directory on `DC01-server` (`corp.local`) using `C:\JML\Invoke-JML.ps1` driven by CSV input (`C:\JML\hr_feed.csv`). It covers:
- **Joiners:** Provisioning user accounts in departmental OUs under `_Corp\Departments` and assigning matching `SG_<Department>_Users` security groups.
- **Movers:** Moving accounts between departmental OUs, updating attributes, and swapping role-based security group memberships.
- **Leavers:** Disabling accounts, stripping `SG_*_Users` group memberships, and moving accounts to `OU=Disabled Users,OU=_Corp,DC=corp,DC=local`.

> **Security Note:** `Invoke-JML.ps1` assigns a static initial password (`P@ssw0rd123!`) strictly for isolated homelab testing. In a production environment, passwords should be randomly generated per user, securely vaulted/delivered out-of-band, and paired with `-ChangePasswordAtLogon $true`.

---

## Repository Structure
```text
AD-JML-automation-lab/
├── README.md
├── data/
│   ├── joiners_feed.csv
│   └── movers_leavers_feed.csv
├── scripts/
│   ├── Invoke-JML.ps1
└── screenshots/
    ├── 01-baseline-users.png
    ├── 02-ou-and-groups.png
    ├── 03a-joiner-batch-run.png
    ├── 03b-mover-leaver-run.png
    └── 04-jml-verification.png
```

> **Note on CSV Filenames:** `Invoke-JML.ps1` defaults to reading `C:\JML\hr_feed.csv`. In this repository, the two test stages are preserved separately as `scripts/joiners_feed.csv` (Batch 1) and `scripts/movers_leavers_feed.csv` (Batch 2). To reproduce the lab runs, copy either sample file to `C:\JML\hr_feed.csv` or pass `-CsvPath` directly (e.g., `.\Invoke-JML.ps1 -CsvPath ".\joiners_feed.csv"`).

---

## Lab Architecture & Hierarchy
- **Domain Controller / Domain:** `DC01-server` (`corp.local`)
- **Root Lab OU:** `OU=_Corp,DC=corp,DC=local`
  - `OU=Departments,OU=_Corp,DC=corp,DC=local`
    - `OU=IT`
    - `OU=Operations`
    - `OU=HR`
  - `OU=Groups,OU=_Corp,DC=corp,DC=local`
    - `SG_IT_Users`
    - `SG_Operations_Users`
    - `SG_HR_Users`
  - `OU=Disabled Users,OU=_Corp,DC=corp,DC=local`
- **Automation Workspace:** `C:\JML`
  - `C:\JML\Invoke-JML.ps1`
  - `C:\JML\hr_feed.csv`

---

## How to Set Up & Run the Lab

### Step 1: Prepare the Workspace and Clean Baseline
1. Open an elevated **Windows PowerShell** session on `DC01-server`.
2. Ensure `C:\JML` exists and contains `Invoke-JML.ps1`.
3. Verify the baseline user state and capture `01-baseline-users.png`.
4. Confirm the `_Corp` OU hierarchy (`Departments\IT`, `Departments\Operations`, `Departments\HR`, `Disabled Users`, `Groups`) and `SG_*_Users` groups exist, then capture `02-ou-and-groups.png`.

### Step 2: Run the Batch Joiner Feed (`03a-joiner-batch-run.png`)
1. Copy `scripts/joiners_feed.csv` to `C:\JML\hr_feed.csv` (or write the 15-user `Joiner` dataset directly):
   ```powershell
   @'
   Action,FirstName,LastName,SamAccountName,Department,Title,Enabled
   Joiner,Jane,Doe,jdoe,IT,Help Desk Tech,True
   Joiner,Alex,Reyes,areyes,Operations,Operations Analyst,True
   Joiner,Sam,Cruz,scruz,HR,HR Coordinator,True
   Joiner,Liam,Santos,lsantos,IT,Systems Administrator,True
   Joiner,Mia,Mendoza,mmendoza,HR,HR Specialist,True
   Joiner,Noah,Ramos,nramos,Operations,Logistics Coordinator,True
   Joiner,Chloe,Bautista,cbautista,IT,Network Technician,True
   Joiner,Ethan,Aquino,eaquino,Operations,Inventory Specialist,True
   Joiner,Sofia,Castillo,scastillo,HR,Talent Acquisition Specialist,True
   Joiner,Lucas,Villanueva,lvillanueva,IT,IAM Analyst,True
   Joiner,Hannah,Navarro,hnavarro,Operations,Shift Supervisor,True
   Joiner,Owen,Salazar,osalazar,HR,Payroll Specialist,True
   Joiner,Zoe,Mercado,zmercado,IT,SOC Analyst,True
   Joiner,Caleb,Delgado,cdelgado,Operations,Process Analyst,True
   Joiner,Aria,Ocampo,aocampo,HR,People Operations Partner,True
   '@ | Set-Content -Path "C:\JML\hr_feed.csv" -Encoding UTF8
   ```
2. Execute the script:
   ```powershell
   C:\JML\Invoke-JML.ps1
   ```
   *(Alternatively, run directly against the repo file: `.\scripts\Invoke-JML.ps1 -CsvPath ".\scripts\joiners_feed.csv"`)*
3. Capture the `[JOINER]` execution output as `03a-joiner-batch-run.png`.

### Step 3: Run the Mover & Leaver Feed (`03b-mover-leaver-run.png`)
1. Copy `scripts/movers_leavers_feed.csv` to `C:\JML\hr_feed.csv` (or overwrite with the `Mover` and `Leaver` rows targeting existing accounts):
   ```powershell
   @'
   Action,FirstName,LastName,SamAccountName,Department,Title,Enabled
   Mover,Jane,Doe,jdoe,HR,HR Specialist,True
   Mover,Mia,Mendoza,mmendoza,Operations,Operations Coordinator,True
   Mover,Noah,Ramos,nramos,IT,Systems Support Tech,True
   Leaver,Alex,Reyes,areyes,Operations,Operations Analyst,False
   Leaver,Chloe,Bautista,cbautista,IT,Network Technician,False
   '@ | Set-Content -Path "C:\JML\hr_feed.csv" -Encoding UTF8
   ```
2. Execute the script again:
   ```powershell
   C:\JML\Invoke-JML.ps1
   ```
   *(Alternatively, run directly against the repo file: `.\scripts\Invoke-JML.ps1 -CsvPath ".\scripts\movers_leavers_feed.csv"`)*
3. Capture the `[MOVER]` and `[LEAVER]` execution output as `03b-mover-leaver-run.png`.

### Step 4: Verify Final Active Directory State (`04-jml-verification.png`)
1. Run the verification query in elevated PowerShell:
   ```powershell
   Get-ADUser -Filter "SamAccountName -eq 'jdoe' -or SamAccountName -eq 'mmendoza' -or SamAccountName -eq 'nramos' -or SamAccountName -eq 'areyes' -or SamAccountName -eq 'cbautista'" -Properties MemberOf |
       Select-Object SamAccountName, Enabled, DistinguishedName, @{Name='Groups';Expression={($_.MemberOf | ForEach-Object { ($_ -split ',')[0] -replace '^CN=' }) -join ', '}} |
       Format-Table -AutoSize
   ```
2. Save the output as `04-jml-verification.png`.

---

## Verification Checklist
- `jdoe`: `Enabled = True`, moved to `OU=HR,OU=Departments,OU=_Corp,DC=corp,DC=local`, member of `SG_HR_Users` only.
- `mmendoza`: `Enabled = True`, moved to `OU=Operations,OU=Departments,OU=_Corp,DC=corp,DC=local`, member of `SG_Operations_Users` only.
- `nramos`: `Enabled = True`, moved to `OU=IT,OU=Departments,OU=_Corp,DC=corp,DC=local`, member of `SG_IT_Users` only.
- `areyes` & `cbautista`: `Enabled = False`, moved to `OU=Disabled Users,OU=_Corp,DC=corp,DC=local`, `SG_*_Users` group memberships removed.

---

## Validation Screenshots

### 1. Baseline Users (`01-baseline-users.png`)
![Baseline Users](screenshots/01-baseline-users.png)

### 2. OU & Security Group Structure (`02-ou-and-groups.png`)
![OU and Group Structure](screenshots/02-ou-and-groups.png)

### 3. Batch Joiner Execution (`03a-joiner-batch-run.png`)
![Joiner Batch Run](screenshots/03a-joiner-batch-run.png)

### 4. Mover & Leaver Execution (`03b-mover-leaver-run.png`)
![Mover and Leaver Run](screenshots/03b-mover-leaver-run.png)

### 5. Final AD State Verification (`04-jml-verification.png`)
![JML Verification](screenshots/04-jml-verification.png)
