# stratum-factory-gcp-firewall/outputs.tf

output "firewall_internal_allow_id" {
  description = <<-EOT
    ID of the internal-allow firewall rule.
    Type: string. Example: "projects/stratum-dev-sandbox/global/firewalls/stratum-dev-allow-internal"
  EOT
  value       = google_compute_firewall.internal_allow.id
}

output "firewall_vpn_inbound_id" {
  description = <<-EOT
    ID of the vpn-inbound firewall rule.
    Type: string. Example: "projects/stratum-dev-sandbox/global/firewalls/stratum-dev-allow-vpn-inbound"
  EOT
  value       = google_compute_firewall.vpn_inbound.id
}

output "firewall_egress_https_id" {
  description = <<-EOT
    ID of the egress-https firewall rule.
    Type: string. Example: "projects/stratum-dev-sandbox/global/firewalls/stratum-dev-allow-egress-https"
  EOT
  value       = google_compute_firewall.egress_https.id
}

output "firewall_names" {
  description = <<-EOT
    List of all firewall rule names created by this module.
    Type: list(string). Example: ["stratum-dev-allow-internal", "stratum-dev-allow-vpn-inbound", "stratum-dev-allow-egress-https"]
  EOT
  value = [
    google_compute_firewall.internal_allow.name,
    google_compute_firewall.vpn_inbound.name,
    google_compute_firewall.egress_https.name,
  ]
}
