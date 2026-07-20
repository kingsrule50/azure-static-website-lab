output "website_url" {
  description = "Public URL of the static website (put this on the resume)"
  value       = azurerm_storage_account.web.primary_web_endpoint
}

output "storage_account_name" {
  description = "Storage account name — set this as the STORAGE_ACCOUNT GitHub Actions variable"
  value       = azurerm_storage_account.web.name
}

output "resource_group_name" {
  description = "Resource group containing the lab"
  value       = azurerm_resource_group.lab.name
}
