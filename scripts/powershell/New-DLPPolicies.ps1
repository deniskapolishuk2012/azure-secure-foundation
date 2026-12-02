# Requires: ExchangeOnlineManagement module
# Install: Install-Module ExchangeOnlineManagement -Force
# Run after New-SensitivityLabels.ps1

[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$AdminUPN,

    # Start in simulation and review the matches before enforcing with -Mode Enable
    [ValidateSet('TestWithoutNotifications', 'TestWithNotifications', 'Enable')]
    [string]$Mode = 'TestWithNotifications'
)

$ErrorActionPreference = 'Stop'

Connect-IPPSSession -UserPrincipalName $AdminUPN

# Policy 1 — Block sharing of Credit Card numbers
New-DlpCompliancePolicy `
    -Name "ASF-Block-Credit-Cards" `
    -Comment "Block sharing of credit card numbers - AZ-500/SC-401" `
    -SharePointLocation All `
    -OneDriveLocation All `
    -ExchangeLocation All `
    -Mode $Mode

New-DlpComplianceRule `
    -Name "ASF-Block-Credit-Card-Rule" `
    -Policy "ASF-Block-Credit-Cards" `
    -ContentContainsSensitiveInformation @{
        Name     = "Credit Card Number"
        minCount = "1"
    } `
    -BlockAccess $true `
    -NotifyUser Owner `
    -GenerateAlert $true

# Policy 2 — Block external sharing of files containing Israeli national IDs
New-DlpCompliancePolicy `
    -Name "ASF-Block-IsraelID-External" `
    -Comment "Block external sharing of files with Israeli national IDs - SC-401" `
    -SharePointLocation All `
    -OneDriveLocation All `
    -Mode $Mode

New-DlpComplianceRule `
    -Name "ASF-Block-IsraelID-External-Rule" `
    -Policy "ASF-Block-IsraelID-External" `
    -ContentContainsSensitiveInformation @{
        Name     = "Israel National ID"
        minCount = "1"
    } `
    -AccessScope NotInOrganization `
    -BlockAccess $true `
    -BlockAccessScope PerUser `
    -NotifyUser Owner

Write-Host "DLP policies created successfully" -ForegroundColor Green
Get-DlpCompliancePolicy | Where-Object { $_.Name -like "ASF-*" } | Select-Object Name, Mode, Enabled
