# Architecture

## Design principles

- **Preventative over reactive**: Azure Policy Deny effects stop insecure configurations before they deploy
- **Least privilege**: custom RBAC roles and a narrowly scoped managed identity
- **Deny by default**: Key Vault, Storage, the mgmt NSG and Azure Firewall allow only what is listed
- **Protected critical resources**: `prevent_destroy` on resource groups and Key Vault, plus `CanNotDelete` locks
- **RBAC-only Key Vault**: legacy access policies disabled
- **Keys over passwords**: the jump VM accepts SSH keys only

## Module dependency graph

```
terraform/ (root)
├── governance            resource groups, locks
├── policy                Azure Policy definitions + assignments
├── rbac                  custom role definitions
├── conditional-access    CA001, CA002
├── networking            hub VNet, subnets, NSG                  ← governance
├── key-vault             Key Vault                               ← governance
├── storage-secure        Storage account                         ← governance
├── purview               Purview account                         ← governance
├── managed-identity      identity + role assignment              ← key-vault
├── private-endpoint      private endpoints + DNS zones           ← networking, key-vault, storage-secure
├── monitoring            Log Analytics + diagnostic settings     ← key-vault, storage-secure
├── sentinel              onboarding + analytics rules            ← monitoring
├── bastion  (optional)   Bastion + jump VM                       ← networking
└── firewall (optional)   Firewall, policy, route table           ← networking
```

## Networking

```
vnet-hub-asf (10.0.0.0/16)
├── subnet-mgmt          10.0.1.0/24   jump VM, private endpoints, NSG
├── AzureBastionSubnet   10.0.2.0/26
└── AzureFirewallSubnet  10.0.3.0/26
```

When the firewall is enabled, a route table sends `0.0.0.0/0` from `subnet-mgmt` through it. The policy contains a single application allow collection and relies on the implicit deny. An explicit network deny-all would be wrong here: Azure Firewall evaluates network rules before application rules regardless of priority ([rule processing](https://learn.microsoft.com/en-us/azure/firewall/rule-processing)).

## On-demand resources and locks

Bastion and Firewall are controlled by `deploy_bastion` and `deploy_firewall`. A `CanNotDelete` lock on a resource group is inherited by its resources, so the lock on `rg-networking-asf` is removed while either flag is on and recreated once both are off.

## State backend

State is **local** (`terraform/terraform.tfstate`, gitignored). This suits a single-operator lab. For team use, move it to an `azurerm` backend with a dedicated storage account.

## Policy definitions (modules/policy/definitions/)

| File | Effect | Target |
|---|---|---|
| `deny-public-ip.json` | Deny | Public IP addresses (networking RG exempt) |
| `deny-http.json` | Deny | Web apps with `httpsOnly` disabled |
| `require-tags.json` | Deny | Resources missing `environment`, `project` or `owner` |
| `deny-old-tls.json` | Deny | Storage accounts and web apps allowing TLS below 1.2 |
| `deny-unencrypted-storage.json` | Deny | Storage accounts allowing plain HTTP |
| `audit-user-role-assignments.json` | Audit | Roles assigned directly to users instead of groups |

## Related work

Endpoint trust (Intune device compliance) is handled in a separate lab that shares the tenant but has no code coupling with this project.
