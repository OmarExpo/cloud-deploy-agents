# Run once by a human. Creates what the pipeline needs: state storage, registry, platform and identities.

terraform {
  required_version = ">= 1.11"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.55"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id                 = var.subscription_id
  storage_use_azuread             = true
  resource_provider_registrations = "none"
  resource_providers_to_register = [
    "Microsoft.App",
    "Microsoft.ContainerRegistry",
    "Microsoft.ManagedIdentity",
    "Microsoft.OperationalInsights",
    "Microsoft.Storage",
  ]
}

data "azurerm_client_config" "me" {}

locals {
  # Storage and registry names must be unique worldwide.
  unique = "${var.project}${substr(sha1(var.subscription_id), 0, 8)}"
  tags   = { project = var.project, stack = "bootstrap" }
}

resource "azurerm_resource_group" "main" {
  name     = "${var.project}-rg"
  location = var.location
  tags     = local.tags
}

# --- State and plan files (private, encrypted, versioned, no account keys)

resource "azurerm_storage_account" "state" {
  name                            = "${local.unique}tf"
  resource_group_name             = azurerm_resource_group.main.name
  location                        = azurerm_resource_group.main.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  shared_access_key_enabled       = false
  tags                            = local.tags

  blob_properties {
    versioning_enabled = true
  }
}

# The provider reads blob settings with your own login, so you need data access.
resource "azurerm_role_assignment" "me_state" {
  scope                = azurerm_resource_group.main.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = data.azurerm_client_config.me.object_id
}

resource "azurerm_storage_container" "state" {
  for_each           = toset(["tfstate", "plans"])
  name               = each.key
  storage_account_id = azurerm_storage_account.state.id
}

# --- Registry and platform

resource "azurerm_container_registry" "app" {
  name                = "${local.unique}acr"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  sku                 = "Basic"
  admin_enabled       = false
  tags                = local.tags
}

resource "azurerm_log_analytics_workspace" "main" {
  name                = "${var.project}-logs"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  sku                 = "PerGB2018"
  retention_in_days   = 30
  daily_quota_gb      = 0.5
  tags                = local.tags
}

resource "azurerm_container_app_environment" "main" {
  name                       = "${var.project}-env"
  resource_group_name        = azurerm_resource_group.main.name
  location                   = azurerm_resource_group.main.location
  logs_destination           = "log-analytics"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id
  tags                       = local.tags
}

# --- Identities: the running app, plan, and deploy

resource "azurerm_user_assigned_identity" "id" {
  for_each            = toset(["run", "plan", "deploy"])
  name                = "${var.project}-${each.key}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  tags                = local.tags
}

# --- Trust in GitHub. Exact subjects only.
# Azure rejects parallel writes to one identity, so the second plan credential waits for the first.

resource "azurerm_federated_identity_credential" "plan_pr" {
  name                = "github-pull-request"
  resource_group_name = azurerm_resource_group.main.name
  parent_id           = azurerm_user_assigned_identity.id["plan"].id
  issuer              = "https://token.actions.githubusercontent.com"
  audience            = ["api://AzureADTokenExchange"]
  subject             = "${var.github_subject_prefix}:pull_request"
}

resource "azurerm_federated_identity_credential" "plan_main" {
  name                = "github-main"
  resource_group_name = azurerm_resource_group.main.name
  parent_id           = azurerm_user_assigned_identity.id["plan"].id
  issuer              = "https://token.actions.githubusercontent.com"
  audience            = ["api://AzureADTokenExchange"]
  subject             = "${var.github_subject_prefix}:ref:refs/heads/main"
  depends_on          = [azurerm_federated_identity_credential.plan_pr]
}

resource "azurerm_federated_identity_credential" "deploy" {
  name                = "github-azure-prod"
  resource_group_name = azurerm_resource_group.main.name
  parent_id           = azurerm_user_assigned_identity.id["deploy"].id
  issuer              = "https://token.actions.githubusercontent.com"
  audience            = ["api://AzureADTokenExchange"]
  subject             = "${var.github_subject_prefix}:environment:azure-prod"
}

# --- Permissions

# Terraform asks for the secret list when it reads a container app. This app has no secrets.
resource "azurerm_role_definition" "plan" {
  name              = "${var.project}-app-plan"
  scope             = azurerm_resource_group.main.id
  assignable_scopes = [azurerm_resource_group.main.id]
  permissions {
    actions = ["Microsoft.App/containerApps/listSecrets/action"]
  }
}

resource "azurerm_role_definition" "deploy" {
  name              = "${var.project}-app-deploy"
  scope             = azurerm_resource_group.main.id
  assignable_scopes = [azurerm_resource_group.main.id]
  permissions {
    actions = [
      "Microsoft.App/containerApps/read",
      "Microsoft.App/containerApps/write",
      "Microsoft.App/containerApps/delete",
      "Microsoft.App/containerApps/listSecrets/action",
      "Microsoft.App/managedEnvironments/read",
      "Microsoft.App/managedEnvironments/join/action",
    ]
  }
}

locals {
  principal = { for name, id in azurerm_user_assigned_identity.id : name => id.principal_id }

  grants = {
    run_pull          = { who = "run", role = "AcrPull", scope = azurerm_container_registry.app.id }
    plan_read         = { who = "plan", role = "Reader", scope = azurerm_resource_group.main.id }
    plan_read_state   = { who = "plan", role = "Storage Blob Data Reader", scope = azurerm_storage_container.state["tfstate"].id }
    plan_save_plan    = { who = "plan", role = "Storage Blob Data Contributor", scope = azurerm_storage_container.state["plans"].id }
    deploy_read       = { who = "deploy", role = "Reader", scope = azurerm_resource_group.main.id }
    deploy_state      = { who = "deploy", role = "Storage Blob Data Contributor", scope = azurerm_storage_container.state["tfstate"].id }
    deploy_read_plan  = { who = "deploy", role = "Storage Blob Data Reader", scope = azurerm_storage_container.state["plans"].id }
    deploy_push       = { who = "deploy", role = "AcrPush", scope = azurerm_container_registry.app.id }
    deploy_use_app_id = { who = "deploy", role = "Managed Identity Operator", scope = azurerm_user_assigned_identity.id["run"].id }
  }
}

resource "azurerm_role_assignment" "grant" {
  for_each             = local.grants
  scope                = each.value.scope
  role_definition_name = each.value.role
  principal_id         = local.principal[each.value.who]
  principal_type       = "ServicePrincipal"
}

resource "azurerm_role_assignment" "plan_custom" {
  scope              = azurerm_resource_group.main.id
  role_definition_id = azurerm_role_definition.plan.role_definition_resource_id
  principal_id       = local.principal["plan"]
  principal_type     = "ServicePrincipal"
}

resource "azurerm_role_assignment" "deploy_custom" {
  scope              = azurerm_resource_group.main.id
  role_definition_id = azurerm_role_definition.deploy.role_definition_resource_id
  principal_id       = local.principal["deploy"]
  principal_type     = "ServicePrincipal"
}
