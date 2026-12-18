# setup/github.sh copies these into GitHub repository variables.

output "AZURE_SUBSCRIPTION_ID" {
  value = var.subscription_id
}

output "AZURE_TENANT_ID" {
  value = data.azurerm_client_config.me.tenant_id
}

output "AZURE_LOCATION" {
  value = var.location
}

output "AZURE_STATE_ACCOUNT" {
  value = azurerm_storage_account.state.name
}

output "AZURE_REGISTRY" {
  value = azurerm_container_registry.app.login_server
}

output "AZURE_PLAN_CLIENT_ID" {
  value = azurerm_user_assigned_identity.id["plan"].client_id
}

output "AZURE_DEPLOY_CLIENT_ID" {
  value = azurerm_user_assigned_identity.id["deploy"].client_id
}

output "PROJECT" {
  value = var.project
}
