# ============================================================
# main.tf – TechUStart Dev Server
# ============================================================

# ------------------------------------------------------------
# 1. BLOQUE DE CONFIGURACIÓN DE TERRAFORM
#    Fija la versión del proveedor para evitar roturas por
#    actualizaciones automáticas del registro de Terraform.
# ------------------------------------------------------------
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }

  required_version = ">= 1.3.0"
}

# ------------------------------------------------------------
# 2. PROVEEDOR AZURE
# ------------------------------------------------------------
provider "azurerm" {
  features {}
}

# ------------------------------------------------------------
# 3. GRUPO DE RECURSOS
# ------------------------------------------------------------
resource "azurerm_resource_group" "techUstart_rg" {
  name     = "rg-techUstart-dev"
  location = var.azure_region

  tags = {
    proyecto   = "TechUStart"
    entorno    = "desarrollo"
    gestionado = "terraform"
  }
}

# ------------------------------------------------------------
# 4. RED BÁSICA
# ------------------------------------------------------------

# 4a. Red Virtual
resource "azurerm_virtual_network" "techUstart_vnet" {
  name                = "vnet-techUstart-dev"
  location            = azurerm_resource_group.techUstart_rg.location
  resource_group_name = azurerm_resource_group.techUstart_rg.name
  address_space       = ["10.0.0.0/16"]

  tags = {
    proyecto = "TechUStart"
  }
}

# 4b. Subred
resource "azurerm_subnet" "techUstart_subnet" {
  name                 = "subnet-techUstart-dev"
  resource_group_name  = azurerm_resource_group.techUstart_rg.name
  virtual_network_name = azurerm_virtual_network.techUstart_vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

# 4c. IP Pública (con SKU estándar para garantizar estabilidad)
resource "azurerm_public_ip" "techUstart_public_ip" {
  name                = "pip-techUstart-dev"
  location            = azurerm_resource_group.techUstart_rg.location
  resource_group_name = azurerm_resource_group.techUstart_rg.name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = {
    proyecto = "TechUStart"
  }
}

# ------------------------------------------------------------
# 5. GRUPO DE SEGURIDAD DE RED (NSG)
#    Permite únicamente tráfico HTTP entrante en el puerto 80.
# ------------------------------------------------------------
resource "azurerm_network_security_group" "techUstart_nsg" {
  name                = "nsg-techUstart-dev"
  location            = azurerm_resource_group.techUstart_rg.location
  resource_group_name = azurerm_resource_group.techUstart_rg.name

  security_rule {
    name                       = "allow-http-inbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  tags = {
    proyecto = "TechUStart"
  }
}

# Asociar el NSG a la subred
resource "azurerm_subnet_network_security_group_association" "techUstart_nsg_assoc" {
  subnet_id                 = azurerm_subnet.techUstart_subnet.id
  network_security_group_id = azurerm_network_security_group.techUstart_nsg.id
}

# ------------------------------------------------------------
# 6. INTERFAZ DE RED (NIC)
#    Vincula la VM a la subred y a la IP pública.
# ------------------------------------------------------------
resource "azurerm_network_interface" "techUstart_nic" {
  name                = "nic-techUstart-dev"
  location            = azurerm_resource_group.techUstart_rg.location
  resource_group_name = azurerm_resource_group.techUstart_rg.name

  ip_configuration {
    name                          = "ipconfig-techUstart"
    subnet_id                     = azurerm_subnet.techUstart_subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.techUstart_public_ip.id
  }

  tags = {
    proyecto = "TechUStart"
  }
}

# ------------------------------------------------------------
# 7. MÁQUINA VIRTUAL LINUX (Ubuntu Server 22.04 LTS)
# ------------------------------------------------------------

# Script Bash codificado en Base64 que instala Apache al arranque.
# Se define aquí para mantener el código legible antes de codificarlo.
locals {
  apache_install_script = base64encode(<<-EOT
    #!/bin/bash
    sudo apt update -y
    sudo apt install apache2 -y
    sudo systemctl enable apache2
    sudo systemctl start apache2
  EOT
  )
}

resource "azurerm_linux_virtual_machine" "techUstart_vm" {
  name                = "vm-techUstart-dev"
  location            = azurerm_resource_group.techUstart_rg.location
  resource_group_name = azurerm_resource_group.techUstart_rg.name

  # Variable de tamaño/SKU de VM
  size = var.tamano_vm

  # Credenciales de acceso
  admin_username                  = "azureuser"
  disable_password_authentication = true

  admin_ssh_key {
    username = "azureuser"
    # IMPORTANTE: reemplaza este valor con tu clave pública SSH real antes de aplicar.
    # Genera una con: ssh-keygen -t ed25519 -C "techUstart-dev"
    public_key = file("~/.ssh/id_rsa.pub")
  }

  # NIC asociada
  network_interface_ids = [azurerm_network_interface.techUstart_nic.id]

  # Imagen: Ubuntu Server 22.04 LTS (Canonical)
  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  # Disco del SO
  os_disk {
    name                 = "osdisk-techUstart-dev"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  # Script de automatización codificado en Base64 (instala Apache)
  custom_data = local.apache_install_script

  tags = {
    proyecto = "TechUStart"
    entorno  = "desarrollo"
  }
}
