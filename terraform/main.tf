
terraform {
  backend "azurerm" {}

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

variable "admin_ssh_public_key" {
  description = "SSH public key for Azure VM access"
  type        = string
  default     = ""
}

resource "azurerm_resource_group" "taskflow" {
  name     = "taskflow-rg"
  location = "malaysiawest"
}

resource "azurerm_virtual_network" "taskflow" {
  name                = "taskflow-vnet"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.taskflow.location
  resource_group_name = azurerm_resource_group.taskflow.name
}

resource "azurerm_subnet" "taskflow" {
  name                 = "taskflow-subnet"
  resource_group_name  = azurerm_resource_group.taskflow.name
  virtual_network_name = azurerm_virtual_network.taskflow.name
  address_prefixes     = ["10.0.1.0/24"]

  depends_on = [
    azurerm_virtual_network.taskflow
  ]
}

resource "azurerm_network_security_group" "taskflow" {
  name                = "taskflow-nsg"
  location            = azurerm_resource_group.taskflow.location
  resource_group_name = azurerm_resource_group.taskflow.name

  security_rule {
    name                       = "Allow-SSH"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "192.248.50.253/32"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "Allow-HTTP"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "taskflow" {
  subnet_id                 = azurerm_subnet.taskflow.id
  network_security_group_id = azurerm_network_security_group.taskflow.id
}

resource "azurerm_public_ip" "taskflow" {
  name                = "taskflow-public-ip"
  location            = azurerm_resource_group.taskflow.location
  resource_group_name = azurerm_resource_group.taskflow.name

  allocation_method = "Static"
  sku               = "Standard"
}

resource "azurerm_network_interface" "taskflow" {
  name                = "taskflow-nic"
  location            = azurerm_resource_group.taskflow.location
  resource_group_name = azurerm_resource_group.taskflow.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.taskflow.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.taskflow.id
  }
}

resource "azurerm_linux_virtual_machine" "taskflow" {
  name                              = "taskflow-linux-vm"
  resource_group_name               = azurerm_resource_group.taskflow.name
  location                          = azurerm_resource_group.taskflow.location
  size                              = "Standard_B2as_v2"
  vm_agent_platform_updates_enabled = true

  admin_username = "azureuser"

  network_interface_ids = [
    azurerm_network_interface.taskflow.id
  ]

  admin_ssh_key {
    username = "azureuser"

    public_key = var.admin_ssh_public_key != "" ? var.admin_ssh_public_key : file(pathexpand("~/.ssh/id_rsa.pub"))
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts"
    version   = "latest"
  }
}

