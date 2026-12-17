# ============================================================
# outputs.tf – TechUStart Dev Server
# ============================================================

output "ip_publica_vm" {
  description = "Dirección IP pública asignada a la VM de desarrollo TechUStart."
  value       = azurerm_public_ip.techUstart_public_ip.ip_address
}
