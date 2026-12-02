variable "location" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "bastion_subnet_id" {
  type = string
}

variable "mgmt_subnet_id" {
  type = string
}

variable "admin_ssh_public_key" {
  type = string
}

variable "common_tags" {
  type = map(string)
}
