# stratum-factory-gcp-firewall/main.tf
#
# FACTORY MODULE — GCP firewall rules for STRATUM service communication.
#
# STATELESS & INPUT-ONLY. State owned by the calling Wrapper.
# Consumed by the Wrapper as:
#   source = "git::https://github.com/apellini/stratum-factory-gcp-firewall.git?ref=v<semver>"

# ── Internal allow: STRATUM service communication ─────────────────────────────
# gNMI gRPC/TLS 57400 (Collector → devices)
# SNMP UDP 161/162
# SSH/NETCONF TCP 22/830
resource "google_compute_firewall" "internal_allow" {
  project     = var.project_id
  name        = "${var.name_prefix}-allow-internal"
  network     = var.network
  direction   = "INGRESS"
  priority    = 1000
  description = "Allow STRATUM service communication: gNMI (57400), SNMP (161/162), SSH (22), NETCONF (830)"

  allow {
    protocol = "tcp"
    ports    = ["22", "830", "57400"]
  }

  allow {
    protocol = "udp"
    ports    = ["161", "162"]
  }

  source_ranges = var.internal_source_ranges
}

# ── VPN/SSH inbound to bastion (D-ENV-13 OpenConnect bastion) ─────────────────
resource "google_compute_firewall" "vpn_inbound" {
  project     = var.project_id
  name        = "${var.name_prefix}-allow-vpn-inbound"
  network     = var.network
  direction   = "INGRESS"
  priority    = 1000
  description = "Allow SSL-VPN and SSH inbound to the bastion (D-ENV-13)"

  allow {
    protocol = "tcp"
    ports    = ["22", "443"]
  }

  allow {
    protocol = "udp"
    ports    = ["443"]
  }

  source_ranges = var.vpn_source_ranges
  target_tags   = var.bastion_target_tags
}

# ── Egress HTTPS: external API calls ─────────────────────────────────────────
# LiteLLM → Mistral/Anthropic/OpenAI; modules → Azure ARM API
resource "google_compute_firewall" "egress_https" {
  project     = var.project_id
  name        = "${var.name_prefix}-allow-egress-https"
  network     = var.network
  direction   = "EGRESS"
  priority    = 1000
  description = "Allow HTTPS egress: LiteLLM → external AI APIs, OpenTofu → Azure ARM"

  allow {
    protocol = "tcp"
    ports    = ["443"]
  }

  destination_ranges = ["0.0.0.0/0"]
}
