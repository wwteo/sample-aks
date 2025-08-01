# Configure the Azure provider
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  features {}
}

# Resource Group
resource "azurerm_resource_group" "terraform_state" {
  name     = "terraform-state-rg"
  location = "UK South"
}

# Storage Account
resource "azurerm_storage_account" "terraform_state" {
  name                     = "tfstatesamplewwteo"
  resource_group_name      = azurerm_resource_group.terraform_state.name
  location                 = azurerm_resource_group.terraform_state.location
  account_tier             = "Standard"
  account_replication_type = "GRS"
  min_tls_version          = "TLS1_2"

  # Enable versioning for blobs
  blob_properties {
    versioning_enabled = true
  }

  tags = {
    purpose = "terraform-state"
  }
}

# # Random string for unique storage account name
# resource "random_string" "storage_account_suffix" {
#   length  = 8
#   special = false
#   upper   = false
# }

# Storage Container
resource "azurerm_storage_container" "terraform_state" {
  name                  = "tfstate"
  storage_account_name  = azurerm_storage_account.terraform_state.name
  container_access_type = "private"
}

# Role Assignment for access control (Contributor role for the current user)
data "azurerm_client_config" "current" {}

resource "azurerm_role_assignment" "terraform_state_access" {
  scope                = azurerm_storage_account.terraform_state.id
  role_definition_name = "Contributor"
  principal_id         = data.azurerm_client_config.current.object_id
}

# Example backend configuration (uncomment and update in your Terraform files)
# terraform {
#   backend "azurerm" {
#     resource_group_name  = "terraform-state-rg"
#     storage_account_name = "tfstatesamplewwteo"
#     container_name       = "tfstate"
#     key                  = "terraform.tfstate"
#   }
# }