output "sas_url" {
  value = "https://${azurerm_storage_account.vhdstorage.name}.blob.core.windows.net/${azurerm_storage_container.vhds.name}${data.azurerm_storage_account_sas.vhd_sas.sas}"
  sensitive = true
}