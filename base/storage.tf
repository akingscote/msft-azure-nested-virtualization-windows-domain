resource "azurerm_storage_account" "vhdstorage" {
  name                     = format("vhdstorage%s", tostring(split("-", uuid())[0]))
  resource_group_name      = azurerm_resource_group.hyperv.name
  location                = azurerm_resource_group.hyperv.location
  account_tier            = "Standard"
  account_replication_type = "LRS"
  
  lifecycle {
    ignore_changes = [
        name
    ]
  }
}

resource "azurerm_storage_container" "vhds" {
  name                  = "vhds"
  storage_account_id  = azurerm_storage_account.vhdstorage.id
  container_access_type = "private"
}

# Generate SAS token for the container
data "azurerm_storage_account_sas" "vhd_sas" {
  connection_string = azurerm_storage_account.vhdstorage.primary_connection_string
  https_only       = true
  signed_version   = "2020-02-10"

  resource_types {
    service   = false
    container = true
    object    = true
  }

  services {
    blob  = true
    queue = false
    table = false
    file  = false
  }

  start  = timestamp()
  expiry = timeadd(timestamp(), "48h")

  permissions {
    read    = true
    write   = true
    delete  = false
    list    = false
    add     = true
    create  = true
    update  = false
    process = false
    tag     = false
    filter  = false
  }
}