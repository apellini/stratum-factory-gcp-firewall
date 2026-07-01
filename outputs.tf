# stratum-factory-gcp-firewall/outputs.tf
#
# FACTORY MODULE outputs — documented for humans and RAG.
# All outputs include type, purpose, and example value.

output "firewall_rule_ids" {
  description = <<-EOT
    Map of firewall rule logical names to GCP resource IDs.
    Type: map(string).
    Example: { "allow-internal" = "projects/stratum-dev-sandbox/global/firewalls/stratum-dev-allow-internal" }
    Keys match the name attributes in the firewall_rules input variable.
  EOT
  value       = { for name, rule in google_compute_firewall.rule : name => rule.id }
}

output "firewall_rule_names" {
  description = <<-EOT
    Map of firewall rule logical names to GCP resource names.
    Type: map(string).
    Example: { "allow-internal" = "stratum-dev-allow-internal" }
    Keys match the name attributes in the firewall_rules input variable.
  EOT
  value       = { for name, rule in google_compute_firewall.rule : name => rule.name }
}
