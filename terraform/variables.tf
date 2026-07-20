variable "subscription_id" {
  description = "Azure subscription ID (KINGSRULE50)"
  type        = string
  default     = "b1f22cc6-e2e2-4271-8d3b-b16fd3f6cc88"
}

variable "resource_group_name" {
  description = "Resource group for the static website lab"
  type        = string
  default     = "RG-StaticWebLab"
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "eastus"
}

variable "storage_account_prefix" {
  description = "Prefix for the globally unique storage account name (lowercase letters/numbers only)"
  type        = string
  default     = "stwebkingsrule"
}

variable "tags" {
  description = "Standard tags applied to all lab resources"
  type        = map(string)
  default = {
    Project     = "Static-Website-Lab"
    Environment = "Lab"
    ManagedBy   = "Terraform"
    Owner       = "Chinedu"
  }
}
