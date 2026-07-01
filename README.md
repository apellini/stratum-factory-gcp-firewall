# Factory Module: `stratum-factory-gcp-firewall`

Provisions GCP firewall rules for the STRATUM platform.

## Purpose

Creates one `google_compute_firewall` resource per entry in the `firewall_rules` input.
All rules, ports, protocols, source/destination ranges, and priorities are fully configurable
via input — no ports or rules are baked in. When `firewall_rules` is empty (the default),
no firewall resources are created.

## Usage

```hcl
module "dev_firewall" {
  source = "git::https://github.com/apellini/stratum-factory-gcp-firewall.git?ref=v0.2.0"

  environment = "dev"
  project_id  = "stratum-dev-sandbox"
  name_prefix = "stratum-dev"
  network     = module.dev_vpc.vpc_self_link
  tags        = { environment = "dev", managed_by = "opentofu" }

  firewall_rules = [
    {
      name        = "allow-internal"
      direction   = "INGRESS"
      description = "Allow internal STRATUM service communication"
      allow = [
        { protocol = "tcp", ports = ["22", "830", "57400"] },
        { protocol = "udp", ports = ["161", "162"] },
      ]
      source_ranges = ["10.100.0.0/24"]
    },
    {
      name      = "allow-vpn-inbound"
      direction = "INGRESS"
      allow = [
        { protocol = "tcp", ports = ["22", "443"] },
        { protocol = "udp", ports = ["443"] },
      ]
      source_ranges = ["0.0.0.0/0"]
      target_tags   = ["bastion"]
    },
    {
      name        = "allow-egress-https"
      direction   = "EGRESS"
      description = "Allow HTTPS egress to external APIs"
      allow       = [{ protocol = "tcp", ports = ["443"] }]
      destination_ranges = ["0.0.0.0/0"]
    },
  ]
}
```

## Inputs

| Name | Type | Required | Validation | Description |
|------|------|----------|------------|-------------|
| `environment` | `string` | yes | one of `dev`, `stage`, `main` | Deployment environment |
| `project_id` | `string` | yes | non-empty, no whitespace | GCP project ID |
| `name_prefix` | `string` | yes | 3–24 chars, lowercase alphanumeric/hyphens, starts with letter | Resource name prefix |
| `network` | `string` | yes | valid GCP network self-link URI | VPC self-link (from vpc module output) |
| `firewall_rules` | `list(object)` | optional (default `[]`) | see below | List of firewall rule definitions |
| `tags` | `map(string)` | optional (default `{}`) | all keys/values non-empty | Labels applied to all resources |

### `firewall_rules` object attributes

| Attribute | Type | Default | Validation | Description |
|-----------|------|---------|------------|-------------|
| `name` | `string` | — | lowercase letters/digits/hyphens, starts with letter | Rule identifier (appended to `name_prefix`) |
| `direction` | `string` | `"INGRESS"` | `INGRESS` or `EGRESS` | Traffic direction |
| `priority` | `number` | `1000` | — | Rule priority |
| `description` | `string` | `""` | — | Human-readable description |
| `allow` | `list(object)` | `[]` | ≥1 allow or deny required | Allow blocks: `{ protocol, ports }` |
| `deny` | `list(object)` | `[]` | ≥1 allow or deny required | Deny blocks: `{ protocol, ports }` |
| `source_ranges` | `list(string)` | `[]` | valid IPv4 CIDRs | INGRESS: allowed source CIDRs |
| `destination_ranges` | `list(string)` | `[]` | valid IPv4 CIDRs | EGRESS: allowed destination CIDRs |
| `source_tags` | `list(string)` | `[]` | — | INGRESS: source network tags |
| `target_tags` | `list(string)` | `[]` | — | Target network tags |

## Outputs

| Name | Type | Description |
|------|------|-------------|
| `firewall_rule_ids` | `map(string)` | Map of rule logical names → GCP resource IDs |
| `firewall_rule_names` | `map(string)` | Map of rule logical names → GCP resource names |

## Factory rules applied

- **Stateless** — no local state, no remote state reads
- **Input-only** — all configuration via `variables.tf`; no ports hardcoded
- **Strict validation** — every variable has a `validation` block
- **No secrets** — no sensitive values in code or outputs
- **Documented for humans and RAG** — this README + inline comments

## Release

```hcl
source = "git::https://github.com/apellini/stratum-factory-gcp-firewall.git?ref=v0.2.0"
```
