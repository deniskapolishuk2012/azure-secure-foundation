# Copy this file to terraform.tfvars and fill in your values
# terraform.tfvars is gitignored

subscription_id = "YOUR-SUBSCRIPTION-ID-HERE"
location        = "israelcentral"
environment     = "lab"
project         = "azure-secure-foundation"
owner           = "Denis"

# On-demand resources (billed hourly)
deploy_bastion  = false
deploy_firewall = false
