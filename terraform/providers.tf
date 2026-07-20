terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  # Remote state — same storage account used across my lab series
  backend "azurerm" {
    resource_group_name  = "RG-TerraformState"
    storage_account_name = "tfstatechinedu2025"
    container_name       = "tfstate"
    key                  = "static-website.tfstate"
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}
