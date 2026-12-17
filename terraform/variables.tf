# ============================================================
# variables.tf – TechUStart Dev Server
# ============================================================

variable "azure_region" {
  type        = string
  description = "Región de Azure donde se desplegará la infraestructura."
  default     = "eastus"
}

variable "tamano_vm" {
  type        = string
  description = "Tamaño/SKU de la máquina virtual (Azure VM size)."
  default     = "Standard_B1s"
}
