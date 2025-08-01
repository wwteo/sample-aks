# Configure the Azure provider
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
  backend "azurerm" {
    resource_group_name  = "terraform-state-rg"
    storage_account_name = "tfstatesamplewwteo"
    container_name       = "tfstate"
    key                  = "aks_module/terraform.tfstate"
  }
}

provider "azurerm" {
  features {}
#   subscription_id = "817700aa-29b2-4239-aa7a-bee823dc0bb6" # Your subscription ID
}

# Create a resource group
resource "azurerm_resource_group" "aks_rg" {
  name     = "aks-module-resource-group" # Updated to match module expectation
  location = "UK South"
}

# Use the AKS module
module "aks" {
  source  = "Azure/aks/azurerm"
  version = "~> 10.0"

  resource_group_name = azurerm_resource_group.aks_rg.name
  location            = azurerm_resource_group.aks_rg.location
  cluster_name        = "example-aks-cluster-module" # Updated to match plan output
  prefix              = "example"
  node_pools = {
    default = {
      name                = "default"
      node_count          = 2
      vm_size             = "Standard_B2s"
      enable_auto_scaling = false
    }
  }
  rbac_aad = true
  rbac_aad_azure_rbac_enabled = true
  agents_size = "Standard_B2s"

  tags = {
    Environment = "Development"
  }

  depends_on = [ azurerm_resource_group.aks_rg ]
}

# Data source to get the current Azure client configuration (includes subscription ID)
data "azurerm_client_config" "current" {}

resource "null_resource" "delete_dcr_association" {
  triggers = {
    # dcr_id               = module.aks.azurerm_monitor_data_collection_rule[0].id
    subscription_id      = data.azurerm_client_config.current.subscription_id
    resource_group_name = module.aks.node_resource_group
    cluster_name        = module.aks.aks_name
  }

  provisioner "local-exec" {
    when    = destroy
    command = <<EOT
      az resource delete \
        --ids /subscriptions/${self.triggers.subscription_id}/resourceGroups/${self.triggers.resource_group_name}/providers/Microsoft.ContainerService/managedClusters/${self.triggers.cluster_name}/providers/Microsoft.Insights/dataCollectionRuleAssociations/containerInsightsExtension
    EOT
  }

  depends_on = [module.aks]
}

# Output the kubeconfig
output "kube_config" {
  value     = module.aks.kube_config_raw
  sensitive = true
}