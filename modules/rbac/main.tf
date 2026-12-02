resource "azurerm_role_definition" "security_reader" {
  name        = "ASF Security Reader"
  scope       = "/subscriptions/${var.subscription_id}"
  description = "Read-only access to security resources — Key Vault, Policy, RBAC"

  permissions {
    actions = [
      "Microsoft.KeyVault/vaults/read",
      "Microsoft.Authorization/roleAssignments/read",
      "Microsoft.Authorization/policyAssignments/read",
      "Microsoft.Authorization/policyDefinitions/read",
      "Microsoft.Security/*/read"
    ]
    not_actions = []
  }

  assignable_scopes = [
    "/subscriptions/${var.subscription_id}"
  ]
}

resource "azurerm_role_definition" "security_operator" {
  name        = "ASF Security Operator"
  scope       = "/subscriptions/${var.subscription_id}"
  description = "Operate security resources — manage Key Vault secret objects, review policies, configure logging"

  permissions {
    actions = [
      "Microsoft.KeyVault/vaults/read",
      "Microsoft.KeyVault/vaults/secrets/read",
      "Microsoft.KeyVault/vaults/secrets/write",
      "Microsoft.Authorization/roleAssignments/read",
      "Microsoft.Authorization/policyAssignments/read",
      "Microsoft.Authorization/policyDefinitions/read",
      "Microsoft.Security/*/read",
      # Read and write only: deleting diagnostic settings is not granted
      "Microsoft.Insights/diagnosticSettings/read",
      "Microsoft.Insights/diagnosticSettings/write"
    ]
    not_actions = []
  }

  assignable_scopes = [
    "/subscriptions/${var.subscription_id}"
  ]
}
