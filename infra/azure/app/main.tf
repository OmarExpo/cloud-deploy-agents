# The app on Azure: one container app that scales to zero. Changed only by the pipeline.

terraform {
  required_version = ">= 1.11"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.55"
    }
  }
  backend "azurerm" {
    container_name   = "tfstate"
    key              = "app.tfstate"
    use_oidc         = true
    use_azuread_auth = true
  }
}

provider "azurerm" {
  features {}
  use_oidc                        = true
  resource_provider_registrations = "none"
}

data "azurerm_client_config" "me" {}

locals {
  group   = "/subscriptions/${data.azurerm_client_config.me.subscription_id}/resourceGroups/${var.project}-rg"
  run_id  = "${local.group}/providers/Microsoft.ManagedIdentity/userAssignedIdentities/${var.project}-run"
  env_id  = "${local.group}/providers/Microsoft.App/managedEnvironments/${var.project}-env"
  app_tag = { project = var.project, stack = "app" }
}

resource "azurerm_container_app" "app" {
  name                         = "${var.project}-app"
  resource_group_name          = "${var.project}-rg"
  container_app_environment_id = local.env_id
  revision_mode                = "Single"
  tags                         = local.app_tag

  identity {
    type         = "UserAssigned"
    identity_ids = [local.run_id]
  }

  registry {
    server   = var.registry
    identity = local.run_id
  }

  ingress {
    external_enabled           = true
    allow_insecure_connections = false
    target_port                = 8080
    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  template {
    min_replicas = 0
    max_replicas = 1

    container {
      name   = "app"
      image  = "${var.registry}/${var.project}-app:${var.image_version}"
      cpu    = 0.25
      memory = "0.5Gi"

      env {
        name  = "CLOUD"
        value = "azure"
      }
      env {
        name  = "VERSION"
        value = var.image_version
      }

      readiness_probe {
        transport = "HTTP"
        path      = "/health"
        port      = 8080
      }
      liveness_probe {
        transport = "HTTP"
        path      = "/health"
        port      = 8080
      }
    }
  }
}
