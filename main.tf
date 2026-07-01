# stratum-factory-gcp-firewall/main.tf
#
# FACTORY MODULE — GCP firewall rules.
#
# STATELESS & INPUT-ONLY. State owned by the calling Wrapper.
# All rules are defined via the firewall_rules input variable.
# Consumed by the Wrapper as:
#   source = "git::https://github.com/apellini/stratum-factory-gcp-firewall.git?ref=v<semver>"

# ── Firewall rules ────────────────────────────────────────────────────────────
# Creates one google_compute_firewall resource per entry in var.firewall_rules.
# When firewall_rules is empty (the default), no firewall resources are created.
resource "google_compute_firewall" "rule" {
  for_each = { for r in var.firewall_rules : r.name => r }

  project     = var.project_id
  name        = "${var.name_prefix}-${each.value.name}"
  network     = var.network
  direction   = each.value.direction
  priority    = each.value.priority
  description = each.value.description != "" ? each.value.description : "STRATUM ${var.environment} firewall rule — managed by OpenTofu (stratum-factory-gcp-firewall)"
  labels      = var.tags

  dynamic "allow" {
    for_each = each.value.allow
    content {
      protocol = allow.value.protocol
      ports    = length(allow.value.ports) > 0 ? allow.value.ports : null
    }
  }

  dynamic "deny" {
    for_each = each.value.deny
    content {
      protocol = deny.value.protocol
      ports    = length(deny.value.ports) > 0 ? deny.value.ports : null
    }
  }

  source_ranges      = length(each.value.source_ranges) > 0 ? each.value.source_ranges : null
  destination_ranges = length(each.value.destination_ranges) > 0 ? each.value.destination_ranges : null
  source_tags        = length(each.value.source_tags) > 0 ? each.value.source_tags : null
  target_tags        = length(each.value.target_tags) > 0 ? each.value.target_tags : null
}
