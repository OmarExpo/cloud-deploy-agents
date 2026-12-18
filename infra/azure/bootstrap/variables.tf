variable "project" {
  type    = string
  default = "cda"
  validation {
    condition     = can(regex("^[a-z][a-z0-9]{1,9}$", var.project))
    error_message = "Use 2 to 10 lowercase letters or digits, starting with a letter."
  }
}

variable "subscription_id" {
  type = string
}

variable "location" {
  type    = string
  default = "swedencentral"
}

variable "github_subject_prefix" {
  type        = string
  description = "Output of setup/oidc-subject.sh"
  validation {
    condition     = can(regex("^repo:[^*?:/]+/[^*?:/]+$", var.github_subject_prefix))
    error_message = "Use the exact output of setup/oidc-subject.sh, without wildcards."
  }
}
