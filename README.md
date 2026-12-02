# Azure Secure Foundation

[![Terraform Validate](https://github.com/deniskapolishuk2012/azure-secure-foundation/actions/workflows/terraform-validate.yml/badge.svg)](https://github.com/deniskapolishuk2012/azure-secure-foundation/actions/workflows/terraform-validate.yml)
![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.8-7B42BC?logo=terraform&logoColor=white)
![PowerShell](https://img.shields.io/badge/PowerShell-7%2B-5391FE?logo=powershell&logoColor=white)

A security baseline for Azure and Microsoft 365: identity, network, data protection, monitoring and compliance, built with Terraform and PowerShell.

**Highlights**

- 14 reusable Terraform modules with automated validation in GitHub Actions
- Deny-by-default design: private endpoints, restrictive NSG, Azure Firewall, custom Azure Policy
- Microsoft Sentinel analytics rules on top of centralized Log Analytics
- Microsoft Purview compliance automated with PowerShell: labels, DLP, auto-labeling, eDiscovery, Insider Risk
- Cost-aware: Bastion and Firewall are deployed only when needed

## How it is implemented

| Layer | Method | What it covers |
|-------|--------|----------------|
| Azure infrastructure | **Terraform** | Governance, Policy, networking, Key Vault, Storage, RBAC, Managed Identity, Private Endpoints, Purview account, monitoring, Sentinel rules, Bastion, Firewall |
| Conditional Access | **Terraform** | CA001, CA002 (report-only) |
| Microsoft Purview compliance | **PowerShell** | Sensitivity labels, custom SIT, DLP, auto-labeling, eDiscovery, Insider Risk |
| Identity governance and the rest | **Microsoft portals** | CA003, PIM, Access Reviews, Identity Protection, Defender for Cloud, Defender for Cloud Apps, Sentinel data connectors |

## Architecture

```mermaid
graph TB
    subgraph sub["☁️ Azure Subscription"]

        subgraph controls["Subscription-level Controls"]
            POL["🛡️ Azure Policy\n6 custom definitions"]
            RBAC["👤 Custom RBAC\n2 roles"]
            CA["🔐 Conditional Access\nCA001 · CA002 report-only"]
            DFC["🔍 Defender for Cloud\nSecure Score (portal)"]
        end

        subgraph m365["☁️ Microsoft 365 E5"]
            PUR["🏷️ Sensitivity Labels\nPublic · Internal · Confidential · Highly Confidential"]
            DLP["🚫 DLP Policies\nCredit Cards · Israel National ID"]
            ALP["🤖 Auto-Labeling\nSimulation mode"]
            IRM["⚠️ Insider Risk\nDeparting Users · Data Leaks"]
            EDC["🔎 eDiscovery\nCase · Legal Hold · Content Search"]
            IDPROT["🛡️ Identity Protection\nSign-in Risk · User Risk (portal)"]
            PIM["🔑 PIM + Access Reviews\n(portal)"]
            MCAS["☁️ Defender for Cloud Apps\nSession Control (portal)"]
        end

        subgraph rg_net["📦 rg-networking-asf"]
            VNET["🌐 Hub VNet\n3 subnets · NSG"]
            BAS["🖥️ Bastion ★\nSecure VM access"]
            FW["🔥 Firewall ★\nStandard + UDR"]
        end

        subgraph rg_sec["📦 rg-security-asf"]
            KV["🔑 Key Vault\nRBAC · Purge Protection"]
            MI["🤖 Managed Identity\nKey Vault Secrets User"]
            PURV["📊 Microsoft Purview\nData Governance"]
            LAW["📋 Log Analytics\nlaw-asf · westeurope"]
            SEN["🛰️ Microsoft Sentinel\n2 Analytics Rules"]
        end

        subgraph rg_stor["📦 rg-storage-asf"]
            SA["💾 Storage Account\nTLS 1.2 · HTTPS only"]
        end

        PE["🔒 Private Endpoints\nKey Vault + Blob"]
    end

    KV -- "audit logs" --> LAW
    SA -- "audit logs" --> LAW
    LAW -- "feeds" --> SEN
    DFC -- "alerts" --> SEN
    KV -- "private link" --> PE
    SA -- "private link" --> PE
    PE -- "subnet" --> VNET
    MI -- "accesses" --> KV
    IDPROT -- "risk signal" --> CA
    CA -- "session control" --> MCAS

    style controls fill:#1a3a5c,color:#fff
    style m365 fill:#0d3a5c,color:#fff
    style rg_net fill:#1a4a2a,color:#fff
    style rg_sec fill:#4a2a1a,color:#fff
    style rg_stor fill:#2a1a4a,color:#fff
```

> ★ Bastion and Firewall are disabled by default and deployed on demand to keep costs down.

Design decisions and trade-offs are described in [ARCHITECTURE.md](ARCHITECTURE.md).

---

## Terraform Modules

| Module | Description |
|--------|-------------|
| `governance` | 3 Resource Groups, CanNotDelete locks (the networking lock lives in the root module) |
| `policy` | 6 custom Azure Policy definitions with subscription assignments: 5 Deny, 1 Audit |
| `networking` | Hub VNet, 3 subnets (mgmt, Bastion, Firewall), NSG |
| `key-vault` | Key Vault with RBAC authorization, purge protection, deny-by-default network ACL, resource lock |
| `storage-secure` | Storage account: HTTPS only, TLS 1.2, deny-by-default network rules, blob versioning |
| `rbac` | 2 custom roles: ASF Security Reader and ASF Security Operator |
| `managed-identity` | User-assigned managed identity with Key Vault Secrets User role |
| `private-endpoint` | Private endpoints and private DNS zones for Key Vault and Blob Storage |
| `conditional-access` | CA001: Require MFA · CA002: Block legacy authentication (both report-only) |
| `purview` | Microsoft Purview account |
| `monitoring` | Log Analytics workspace (westeurope) + diagnostic settings for Key Vault and Blob Storage |
| `sentinel` | Sentinel onboarding + 2 scheduled analytics rules |
| `bastion` | Azure Bastion + Ubuntu jump VM (on demand) |
| `firewall` | Azure Firewall Standard + policy + UDR for the mgmt subnet (on demand) |

---

## Security Controls

### Identity & Access
- **Conditional Access** (Terraform, report-only): CA001 requires MFA for all users, CA002 blocks legacy authentication. Report-only is deliberate: review sign-in logs and keep a break-glass account excluded (`excluded_user_id`) before enforcing
- User-assigned Managed Identity for service-to-service auth (no secrets)
- Custom RBAC roles scoped to security operations

### Network Security
- Key Vault and Storage reachable over private endpoints; their public endpoints deny by default (trusted Azure services bypass)
- Azure Firewall Standard: allows HTTPS from the mgmt subnet to `*.microsoft.com`, `*.windowsupdate.com`, `*.ubuntu.com`; everything else is denied by default
- NSG on the mgmt subnet: SSH from the Bastion subnet only, all other inbound denied
- Azure Bastion for VM access (the VM has no public IP)

### Data Protection & Compliance
- **Sensitivity Labels:** Public, Internal, Confidential, Highly Confidential
- **DLP Policies:**
  - Deployed in simulation by default, enforced with `-Mode Enable`
  - Block access to content containing credit card numbers (SharePoint, OneDrive, Exchange)
  - Block external access to SharePoint and OneDrive files containing an Israel National ID (built-in, checksum-validated type)
- **Auto-Labeling:** 2 policies in simulation mode (`TestWithoutNotifications`)
- **Custom SIT:** `ASF - Israel ID Number`, an authoring example (9-digit regex + keywords, no checksum)
- **eDiscovery:** case `ASF-Investigation-2026` with legal hold and content search
- **Insider Risk Management:** `ASF-DataTheft-DepartingUsers`, `ASF-DataLeaks-General`
- Key Vault soft delete (90 days) and purge protection

### Monitoring & Threat Detection
- Log Analytics workspace in westeurope (required for the Defender XDR unified portal)
- **Microsoft Sentinel** analytics rules:
  - `ASF-KeyVault-Suspicious-Access`: repeated unauthorized Key Vault calls (Medium, CredentialAccess)
  - `ASF-Failed-SignIns`: possible brute force (High, CredentialAccess). Needs the Entra ID data connector for `SigninLogs`

### Governance
- Azure Policy at subscription level: deny public IPs (networking RG exempt), HTTP-only web apps, missing tags, old TLS, storage without HTTPS; audit roles assigned directly to users
- CanNotDelete locks on resource groups and Key Vault
- Mandatory tags: `environment`, `project`, `owner`

---

## Portal Configuration

Identity governance and cloud app protection, configured in the Microsoft portals:

| Feature | Configuration |
|---------|---------------|
| CA003 | `ASF-SessionControl-UnmanagedDevices`: routes unmanaged device sessions through Defender for Cloud Apps |
| Defender for Cloud Apps | Office 365 app connector, session policy blocking downloads on unmanaged devices |
| PIM | Key Vault Administrator as an eligible (just-in-time) role |
| Access Reviews | Monthly self-review, access removed if there is no response |
| Identity Protection | `ASF-SignIn-Risk-Policy` (Medium+ risk → MFA), `ASF-User-Risk-Policy` (High risk → password change) |
| Defender for Cloud | Secure Score monitoring |
| Sentinel | Defender XDR portal connection; Azure Activity, Defender for Cloud and Entra ID data connectors |

---

## Prerequisites

- Azure subscription with Owner role
- Microsoft 365 E5 license (Purview compliance, Identity Protection, PIM, Defender for Cloud Apps)
- Terraform >= 1.8
- Azure CLI (`az login`)
- PowerShell 7+ with the ExchangeOnlineManagement module

---

## Deploy

```bash
cd terraform
cp example.tfvars terraform.tfvars   # fill in your values
terraform init
terraform plan
terraform apply
```

### On-demand resources (deploy → demo → remove)

```bash
export TF_VAR_vm_ssh_public_key="$(cat ~/.ssh/id_rsa.pub)"

# deploy
terraform apply -var="deploy_bastion=true" -var="deploy_firewall=true"

# remove (flags default to false, the networking lock is restored)
terraform apply
```

---

## M365 Compliance Scripts

Run from `scripts/powershell` in an external PowerShell 7 window (WAM authentication does not work in the VS Code embedded terminal). Each script connects to Security & Compliance PowerShell itself.

| Order | Script | What it does |
|-------|--------|--------------|
| 1 | `New-SensitivityLabels.ps1` | Creates 4 sensitivity labels |
| 2 | `New-CustomSITs.ps1` | Creates the example custom SIT |
| 3 | `New-DLPPolicies.ps1` | 2 DLP policies: credit cards, external sharing of Israel National ID |
| 4 | `New-AutoLabelingPolicies.ps1` | 2 auto-labeling policies in simulation mode |
| 5 | `New-EDiscoveryCase.ps1` | eDiscovery case + legal hold + content search |
| 6 | `New-InsiderRiskPolicy.ps1` | 2 insider risk policies |

```powershell
.\New-SensitivityLabels.ps1 -AdminUPN admin@tenant.onmicrosoft.com
```

> Auto-labeling requires the Unified Audit Log. Allow up to 60 minutes after enabling it before running the script.

---

## Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `subscription_id` | Azure Subscription ID | required |
| `location` | Primary Azure region | `israelcentral` |
| `monitoring_location` | Region for Log Analytics + Sentinel | `westeurope` |
| `environment` / `project` / `owner` | Tag values | see [variables.tf](terraform/variables.tf) |
| `excluded_user_id` | Object ID excluded from Conditional Access (break-glass) | `""` |
| `deploy_bastion` | Deploy Bastion + jump VM | `false` |
| `deploy_firewall` | Deploy Azure Firewall + UDR | `false` |
| `vm_ssh_public_key` | Jump VM SSH public key (RSA), needed with `deploy_bastion` | `null` |

---

## CI

[GitHub Actions](.github/workflows/terraform-validate.yml) runs on pushes and pull requests to `main`: `terraform fmt -check`, `terraform validate` and a PowerShell syntax check, a Gitleaks secret scan and a Checkov IaC scan (report-only). Dependabot proposes provider and action updates. CI does not authenticate to Azure and does not run `plan`.

---

## Scope and Next Steps

This is a single-subscription, single-operator lab. For production I would:

1. Move state to an `azurerm` backend with a dedicated storage account
2. Deploy from the pipeline with OIDC federation and an approval gate, with `plan` on pull requests
3. Assign the policies as an initiative at management group level
4. Triage the Checkov findings and make the scan blocking
5. Run the compliance scripts with certificate-based app-only authentication

---

## Certification Coverage

| Exam | Topics demonstrated |
|------|---------------------|
| **AZ-500** | Key Vault, NSG, Firewall, Bastion, Defender for Cloud, Sentinel, Managed Identity, RBAC |
| **SC-300** | Conditional Access, PIM, Access Reviews, Identity Protection, Defender for Cloud Apps |
| **SC-401** | Sensitivity Labels, DLP, Auto-Labeling, eDiscovery, Insider Risk, Custom SITs |
