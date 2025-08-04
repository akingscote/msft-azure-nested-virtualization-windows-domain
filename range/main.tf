locals {
  storage_account_name = "xxxxx"
}


resource "azurerm_resource_group" "hyperv" {
  name     = "hyperv2"
  location = "UK South"
}

resource "azurerm_virtual_network" "hyperv" {
  name                = "hyperv-network2"
  address_space       = ["10.1.0.0/16"]
  location            = azurerm_resource_group.hyperv.location
  resource_group_name = azurerm_resource_group.hyperv.name
}

resource "azurerm_subnet" "hyperv" {
  name                 = "internal"
  resource_group_name  = azurerm_resource_group.hyperv.name
  virtual_network_name = azurerm_virtual_network.hyperv.name
  address_prefixes     = ["10.1.2.0/24"]
}

resource "azurerm_public_ip" "hyperv" {
  name                = "hyperv-public-ip"
  location            = azurerm_resource_group.hyperv.location
  resource_group_name = azurerm_resource_group.hyperv.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_network_security_group" "hyperv" {
  name                = "hyperv-nsg"
  location            = azurerm_resource_group.hyperv.location
  resource_group_name = azurerm_resource_group.hyperv.name

  security_rule {
    name                       = "AllowSSH"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "AllowRDP"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_network_interface" "hyperv" {
  name                = "hyperv-nic"
  location            = azurerm_resource_group.hyperv.location
  resource_group_name = azurerm_resource_group.hyperv.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.hyperv.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.hyperv.id
  }
}

resource "azurerm_subnet_network_security_group_association" "hyperv" {
  subnet_id                 = azurerm_subnet.hyperv.id
  network_security_group_id = azurerm_network_security_group.hyperv.id
}

resource "azurerm_windows_virtual_machine" "hyperv" {
  name                = "hyperv-range"
  resource_group_name = azurerm_resource_group.hyperv.name
  location            = azurerm_resource_group.hyperv.location
  size                = "Standard_E2bds_v5"
  admin_username      = "ashley"
  admin_password      = "WelcomeToTheJungle!"
  network_interface_ids = [
    azurerm_network_interface.hyperv.id,
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
  }

  source_image_id = var.source_image_id

  additional_capabilities {
    ultra_ssd_enabled = false
  }
}

/*
When importing like this, the disk must be VHD (fixed size) and not VHDX (dynamic)
*/

# DISK1 - Windows Server Domain Controller
resource "azurerm_managed_disk" "disk1_windowsdc" {
  name                 = "datadisk-windowsdc"
  resource_group_name  = azurerm_resource_group.hyperv.name
  location             = azurerm_resource_group.hyperv.location
  storage_account_type = "Premium_LRS"
  create_option        = "Import"
  storage_account_id = format("/subscriptions/xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx/resourceGroups/hyperv/providers/Microsoft.Storage/storageAccounts/%s", local.storage_account_name)
  source_uri           = format("https://%s.blob.core.windows.net/vhds/WindowsServerDC.vhd", local.storage_account_name)
  os_type = "Windows"
}

resource "azurerm_virtual_machine_data_disk_attachment" "attach_disk1" {
  managed_disk_id    = azurerm_managed_disk.disk1_windowsdc.id
  virtual_machine_id = azurerm_windows_virtual_machine.hyperv.id
  lun               = 10 + 1 # LUNs start at 10 (0-9 reserved for OS)
  caching           = "ReadWrite"
}

# DISK2 - Windows Server Member
resource "azurerm_managed_disk" "disk2_windowsmember" {
  depends_on = [azurerm_virtual_machine_data_disk_attachment.attach_disk1] # i want disk1 to take the first slot
  name                 = "datadisk-windowsmember"
  resource_group_name  = azurerm_resource_group.hyperv.name
  location             = azurerm_resource_group.hyperv.location
  storage_account_type = "Premium_LRS"
  create_option        = "Import"
  storage_account_id = format("/subscriptions/xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx/resourceGroups/hyperv/providers/Microsoft.Storage/storageAccounts/%s", local.storage_account_name)
  source_uri           = format("https://%s.blob.core.windows.net/vhds/WindowsServerMember.vhd", local.storage_account_name)
  os_type = "Windows"
}

resource "azurerm_virtual_machine_data_disk_attachment" "attach_disk2" {
  managed_disk_id    = azurerm_managed_disk.disk2_windowsmember.id
  virtual_machine_id = azurerm_windows_virtual_machine.hyperv.id
  lun               = 10 + 2 # LUNs start at 10 (0-9 reserved for OS)
  caching           = "ReadWrite"
}

# Startup script for creating the VMs from the disks
resource "azurerm_virtual_machine_extension" "disk_config" {
  name                 = "disk-configuration"
  virtual_machine_id   = azurerm_windows_virtual_machine.hyperv.id
  publisher            = "Microsoft.Compute"
  type                 = "CustomScriptExtension"
  type_handler_version = "1.10"

  protected_settings = <<PROTECTED
    {
      "commandToExecute": "powershell -ExecutionPolicy Unrestricted -EncodedCommand ${textencodebase64(file("${path.module}/configure-disks.ps1"), "UTF-16LE")}"
    }
  PROTECTED

  depends_on = [
    azurerm_virtual_machine_data_disk_attachment.attach_disk1,
    azurerm_virtual_machine_data_disk_attachment.attach_disk2
  ]
}