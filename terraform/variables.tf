variable "subscription_id" {
  description = "Azure Subscription ID"
  type        = string
}

variable "location" {
  description = "Primary Azure region"
  type        = string
  default     = "israelcentral"
}

variable "monitoring_location" {
  description = "Region for Log Analytics workspace and Sentinel (must support Defender XDR unified portal)"
  type        = string
  default     = "westeurope"
}
variable "environment" {
  description = "Environment tag value"
  type        = string
  default     = "lab"
}

variable "project" {
  description = "Project tag value"
  type        = string
  default     = "azure-secure-foundation"
}

variable "owner" {
  description = "Owner tag value"
  type        = string
  default     = "Denis"
}

variable "excluded_user_id" {
  description = "Object ID of the user excluded from Conditional Access policies"
  type        = string
  default     = ""
}

variable "vm_ssh_public_key" {
  description = "SSH public key (RSA) for the demo VM, required with deploy_bastion"
  type        = string
  default     = null
}

variable "deploy_bastion" {
  description = "Deploy Azure Bastion and the demo VM (billed hourly)"
  type        = bool
  default     = false
}

variable "deploy_firewall" {
  description = "Deploy Azure Firewall and route the mgmt subnet through it (billed hourly)"
  type        = bool
  default     = false
}
