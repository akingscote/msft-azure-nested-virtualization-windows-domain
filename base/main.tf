resource "azurerm_resource_group" "hyperv" {
  name     = "base"
  location = "UK South"
}

resource "azurerm_virtual_network" "hyperv" {
  name                = "hyperv-network"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.hyperv.location
  resource_group_name = azurerm_resource_group.hyperv.name
}

resource "azurerm_subnet" "hyperv" {
  name                 = "internal"
  resource_group_name  = azurerm_resource_group.hyperv.name
  virtual_network_name = azurerm_virtual_network.hyperv.name
  address_prefixes     = ["10.0.2.0/24"]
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
  name                = "hyperv-base"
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
    disk_size_gb         = 500
  }

  source_image_id = var.source_image_id

  additional_capabilities {
    ultra_ssd_enabled = false
  }
}