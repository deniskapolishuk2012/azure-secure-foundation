resource "azurerm_sentinel_log_analytics_workspace_onboarding" "this" {
  workspace_id = var.log_analytics_workspace_id
}

resource "azurerm_sentinel_alert_rule_scheduled" "keyvault_suspicious_access" {
  name                       = "ASF-KeyVault-Suspicious-Access"
  log_analytics_workspace_id = azurerm_sentinel_log_analytics_workspace_onboarding.this.workspace_id
  display_name               = "ASF-KeyVault-Suspicious-Access"
  severity                   = "Medium"
  enabled                    = true

  query = <<-EOT
    AzureDiagnostics
    | where ResourceProvider == "MICROSOFT.KEYVAULT"
    // 401 is skipped: Key Vault clients receive it during the normal auth challenge
    | where column_ifexists("httpStatusCode_d", real(null)) == 403
    | summarize Count = count() by CallerIPAddress, Resource, bin(TimeGenerated, 1h)
    | where Count > 2
  EOT

  query_frequency = "PT1H"
  query_period    = "PT1H"

  trigger_operator  = "GreaterThan"
  trigger_threshold = 0

  tactics = ["CredentialAccess"]

  entity_mapping {
    entity_type = "IP"
    field_mapping {
      identifier  = "Address"
      column_name = "CallerIPAddress"
    }
  }
}

resource "azurerm_sentinel_alert_rule_scheduled" "failed_signins" {
  name                       = "ASF-Failed-SignIns"
  log_analytics_workspace_id = azurerm_sentinel_log_analytics_workspace_onboarding.this.workspace_id
  display_name               = "ASF-Failed-SignIns"
  severity                   = "High"
  enabled                    = true

  query = <<-EOT
    SigninLogs
    // 50126: invalid username or password, 50053: account locked
    | where ResultType in ("50126", "50053")
    | summarize FailureCount = count() by UserPrincipalName, IPAddress, bin(TimeGenerated, 1h)
    | where FailureCount > 5
  EOT

  query_frequency = "PT1H"
  query_period    = "PT1H"

  trigger_operator  = "GreaterThan"
  trigger_threshold = 0

  tactics = ["CredentialAccess"]

  entity_mapping {
    entity_type = "Account"
    field_mapping {
      identifier  = "FullName"
      column_name = "UserPrincipalName"
    }
  }

  entity_mapping {
    entity_type = "IP"
    field_mapping {
      identifier  = "Address"
      column_name = "IPAddress"
    }
  }
}
