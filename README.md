# stratum-factory-gcp-firewall

**STRATUM Factory module — GCP firewall rules for service communication.**

Creates three GCP firewall rules for STRATUM service communication: internal service
traffic (gNMI/SNMP/SSH/NETCONF), VPN/SSH inbound to bastion (D-ENV-13), and HTTPS
egress for external API calls (LiteLLM → AI providers, OpenTofu → Azure ARM).

Part of the STRATUM platform IaC architecture. Consumed by the STRATUM Wrapper, which
computes all inputs from YAML descriptors — this module is **stateless and input-only**.

---

## Usage

```hcl
module "gcp_firewall" {
  source = "git::https://github.com/apellini/stratum-factory-gcp-firewall.git?ref=v0.1.0"

  environment = "dev"
  project_id  = "stratum-dev-sandbox"
  name_prefix = "stratum-dev"
  network     = "https://www.googleapis.com/compute/v1/projects/stratum-dev-sandbox/global/networks/stratum-dev-vpc"

  # Optional — defaults shown
  internal_source_ranges = ["10.0.0.0/8"]
  vpn_source_ranges      = ["0.0.0.0/0"]
  bastion_target_tags    = ["bastion"]

  tags = {
    environment = "dev"
    managed-by  = "opentofu"
    module      = "stratum-factory-gcp-firewall"
  }
}
```

---

## Firewall rules created

| Rule | Direction | Ports | Source / Destination | Purpose |
|------|-----------|-------|---------------------|---------|
| `<name_prefix>-allow-internal` | INGRESS | TCP 22, 830, 57400 / UDP 161, 162 | `internal_source_ranges` | STRATUM service communication: SSH, NETCONF, gNMI, SNMP |
| `<name_prefix>-allow-vpn-inbound` | INGRESS | TCP 22, 443 / UDP 443 | `vpn_source_ranges` → `bastion_target_tags` | OpenConnect SSL-VPN + SSH to bastion (D-ENV-13) |
| `<name_prefix>-allow-egress-https` | EGRESS | TCP 443 | 0.0.0.0/0 | LiteLLM → external AI APIs; OpenTofu → Azure ARM |

---

## Inputs

| Name | Type | Required | Default | Description |
|------|------|----------|---------|-------------|
| `environment` | `string` | yes | — | Deployment environment. Must be `dev`, `stage`, or `main`. |
| `project_id` | `string` | yes | — | GCP project ID to deploy into. No whitespace. |
| `name_prefix` | `string` | yes | — | Prefix for all resource names. 3–24 chars, starts with a letter, lowercase alphanumeric or hyphens. |
| `network` | `string` | yes | — | Self-link URI of the VPC network. Must match `https://www.googleapis.com/compute/v1/projects/.../global/networks/...`. |
| `internal_source_ranges` | `list(string)` | no | `["10.0.0.0/8"]` | CIDR ranges for internal STRATUM service communication. |
| `vpn_source_ranges` | `list(string)` | no | `["0.0.0.0/0"]` | CIDR ranges for SSL-VPN and SSH inbound to bastion. |
| `bastion_target_tags` | `list(string)` | no | `["bastion"]` | Network tags identifying the bastion VM(s). |
| `tags` | `map(string)` | no | `{}` | Labels to apply to all resources. Keys and values must be non-empty. |

---

## Outputs

| Name | Type | Description |
|------|------|-------------|
| `firewall_internal_allow_id` | `string` | ID of the internal-allow firewall rule. |
| `firewall_vpn_inbound_id` | `string` | ID of the vpn-inbound firewall rule. |
| `firewall_egress_https_id` | `string` | ID of the egress-https firewall rule. |
| `firewall_names` | `list(string)` | List of all firewall rule names created by this module. |

---

## Factory rules checklist

- [x] **Stateless** — no remote state reads, no `data` sources, no hardcoded values.
- [x] **Input-only** — all configuration flows in via `variables.tf`; none is computed internally.
- [x] **Validation blocks** — every variable has a `validation` block with a clear error message.
- [x] **OpenTofu only** — `required_version >= 1.8.0`; no Terraform binary references.
- [x] **Provider pinned** — `hashicorp/google ~> 6.0`.
- [x] **Module at root** — no subdirectory nesting.
- [x] **No secrets** — gitleaks scan enforced in CI; `.gitleaks.toml` configured.
- [x] **Tests** — Terratest credential-free unit tests cover positive validate and all validation rejections.
- [x] **Human + RAG docs** — inputs, outputs, and examples are explicit in this README.

---

## Release

Releases are git tags on this repo. The Wrapper pins a specific tag:

```hcl
source = "git::https://github.com/apellini/stratum-factory-gcp-firewall.git?ref=v0.1.0"
```

| Tag | Changes |
|-----|---------|
| `v0.1.0` | Initial release — three firewall rules: internal allow, VPN inbound (D-ENV-13), egress HTTPS. |

---

## Development

```bash
# Format
tofu fmt -recursive .

# Init and validate (no credentials required)
tofu init -backend=false -input=false
tofu validate

# Run tests (no credentials required)
cd tests
go mod tidy
go test -v -timeout 10m ./...
```

CI runs on every PR and push (non-main): `lint`, `test`, and `secret-scan` workflows.
All three must pass before merging.
