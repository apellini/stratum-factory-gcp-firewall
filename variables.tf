# stratum-factory-gcp-firewall/variables.tf
#
# FACTORY pattern: all configuration received as input. NOTHING is hardcoded.
# Every variable carries a strict validation block.

variable "environment" {
  description = "Deployment environment. Must be one of the approved environment names."
  type        = string

  validation {
    condition     = contains(["dev", "stage", "main"], var.environment)
    error_message = "environment must be one of: dev, stage, main."
  }
}

variable "project_id" {
  description = "GCP project ID to deploy into. Must be non-empty with no whitespace."
  type        = string

  validation {
    condition     = length(var.project_id) > 0 && !can(regex("\\s", var.project_id))
    error_message = "project_id must be a non-empty string with no whitespace."
  }
}

variable "name_prefix" {
  description = "Prefix applied to all resource names. 3–24 lowercase alphanumeric or hyphens, starts with a letter."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,23}$", var.name_prefix))
    error_message = "name_prefix must be 3–24 chars, start with a letter, lowercase alphanumeric or hyphens only."
  }
}

variable "network" {
  description = "Self-link URI of the VPC network for the firewall rules."
  type        = string

  validation {
    condition     = can(regex("^https://www\\.googleapis\\.com/compute/v1/projects/.+/global/networks/.+$", var.network))
    error_message = "network must be a valid GCP compute network self-link URI."
  }
}

variable "firewall_rules" {
  description = <<-EOT
    List of firewall rules to create. Each entry maps to one google_compute_firewall resource.

    Attributes:
      name               - (required) Rule identifier appended to name_prefix. Lowercase letters, digits, hyphens; starts with a letter.
      direction          - (optional, default "INGRESS") INGRESS or EGRESS.
      priority           - (optional, default 1000) Rule priority.
      description        - (optional, default "") Human-readable description.
      allow              - (optional, default []) Allow blocks: { protocol, ports }.
      deny               - (optional, default []) Deny blocks: { protocol, ports }.
      source_ranges      - (optional, default []) INGRESS: allowed source CIDRs.
      destination_ranges - (optional, default []) EGRESS: allowed destination CIDRs.
      source_tags        - (optional, default []) INGRESS: source network tags.
      target_tags        - (optional, default []) Target network tags.

    At least one of allow or deny is required per rule.
    Default [] — no firewall resources created when empty.
  EOT
  type = list(object({
    name        = string
    direction   = optional(string, "INGRESS")
    priority    = optional(number, 1000)
    description = optional(string, "")
    allow = optional(list(object({
      protocol = string
      ports    = optional(list(string), [])
    })), [])
    deny = optional(list(object({
      protocol = string
      ports    = optional(list(string), [])
    })), [])
    source_ranges      = optional(list(string), [])
    destination_ranges = optional(list(string), [])
    source_tags        = optional(list(string), [])
    target_tags        = optional(list(string), [])
  }))
  default = []

  validation {
    condition     = alltrue([for r in var.firewall_rules : can(regex("^[a-z][a-z0-9-]*$", r.name))])
    error_message = "Each rule name must start with a lowercase letter and contain only lowercase letters, digits, or hyphens."
  }

  validation {
    condition     = alltrue([for r in var.firewall_rules : contains(["INGRESS", "EGRESS"], r.direction)])
    error_message = "Each rule direction must be INGRESS or EGRESS."
  }

  validation {
    condition     = alltrue([for r in var.firewall_rules : length(r.allow) > 0 || length(r.deny) > 0])
    error_message = "Each firewall rule must have at least one allow or deny block."
  }

  validation {
    condition = alltrue([
      for r in var.firewall_rules :
      alltrue([for cidr in r.source_ranges : can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}/[0-9]{1,2}$", cidr))])
    ])
    error_message = "All source_ranges entries must be valid IPv4 CIDR blocks (e.g. \"10.0.0.0/8\")."
  }

  validation {
    condition = alltrue([
      for r in var.firewall_rules :
      alltrue([for cidr in r.destination_ranges : can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}/[0-9]{1,2}$", cidr))])
    ])
    error_message = "All destination_ranges entries must be valid IPv4 CIDR blocks (e.g. \"0.0.0.0/0\")."
  }
}

# tflint-ignore: terraform_unused_declarations
variable "tags" {
  description = "Map of labels to apply to all resources. Keys and values must be non-empty strings."
  type        = map(string)
  default     = {}

  validation {
    condition     = alltrue([for k, v in var.tags : length(k) > 0 && length(v) > 0])
    error_message = "All tag keys and values must be non-empty strings."
  }
}
