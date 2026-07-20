# -----------------------------------------------------------------------------
# Lab: Secure Static Website Hosting on Azure Blob Storage
# Pattern: Terraform provisions infrastructure; GitHub Actions deploys content.
# -----------------------------------------------------------------------------

resource "azurerm_resource_group" "lab" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

# Random suffix guarantees global uniqueness for the storage account name
resource "random_string" "suffix" {
  length  = 4
  lower   = true
  upper   = false
  special = false
}

resource "azurerm_storage_account" "web" {
  name                = "${var.storage_account_prefix}${random_string.suffix.result}"
  resource_group_name = azurerm_resource_group.lab.name
  location            = azurerm_resource_group.lab.location

  account_tier             = "Standard"
  account_replication_type = "LRS" # cheapest option — appropriate for a lab

  # --- Security hardening ---
  min_tls_version                 = "TLS1_2"
  https_traffic_only_enabled      = true
  allow_nested_items_to_be_public = false # static site is served via the web
  # endpoint, so anonymous blob access
  # can stay fully disabled
  shared_access_key_enabled = true # required by the static website data-plane
  # config; content deploys use Entra ID (OIDC)

  tags = var.tags
}

# In azurerm v4.x the static website config is a standalone resource,
# not an inline block on the storage account.
resource "azurerm_storage_account_static_website" "web" {
  storage_account_id = azurerm_storage_account.web.id
  index_document     = "index.html"
  error_404_document = "404.html"
}
