# stratum-factory-gcp-firewall/variables.tf
#
# FACTORY pattern: all configuration received as input. NOTHING is hardcoded.

variable "environment" {
  description = "Deployment environment. Must be one of the approved environment names."
  type        = string

  validation {
    condition     = contains(["dev", "stage", "main"], var.environment)
    error_message = "environment must be one of: dev, stage, main."
  }
}

variable "project_id" {
  description = "GCP project ID to deploy into."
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

variable "internal_source_ranges" {
  description = "CIDR ranges allowed for internal STRATUM service communication (gNMI, SNMP, SSH, NETCONF)."
  type        = list(string)
  default     = ["10.0.0.0/8"]

  validation {
    condition     = length(var.internal_source_ranges) > 0 && alltrue([for cidr in var.internal_source_ranges : can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}/[0-9]{1,2}$", cidr))])
    error_message = "internal_source_ranges must be a non-empty list of valid IPv4 CIDR blocks (e.g. [\"10.100.0.0/24\"])."
  }
}

variable "vpn_source_ranges" {
  description = "CIDR ranges allowed for SSL-VPN and SSH inbound to the bastion."
  type        = list(string)
  default     = ["0.0.0.0/0"]

  validation {
    condition     = length(var.vpn_source_ranges) > 0 && alltrue([for cidr in var.vpn_source_ranges : can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}/[0-9]{1,2}$", cidr))])
    error_message = "vpn_source_ranges must be a non-empty list of valid IPv4 CIDR blocks."
  }
}

variable "bastion_target_tags" {
  description = "Network tags that identify the bastion VM(s) targeted by the VPN inbound rule."
  type        = list(string)
  default     = ["bastion"]

  validation {
    condition     = length(var.bastion_target_tags) > 0 && alltrue([for t in var.bastion_target_tags : length(t) > 0])
    error_message = "bastion_target_tags must be a non-empty list of non-empty strings."
  }
}

variable "tags" {
  description = "Map of labels to apply to all resources. Keys and values must be non-empty strings."
  type        = map(string)
  default     = {}

  validation {
    condition     = alltrue([for k, v in var.tags : length(k) > 0 && length(v) > 0])
    error_message = "All tag keys and values must be non-empty strings."
  }
}
