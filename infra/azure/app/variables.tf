variable "project" {
  type    = string
  default = "cda"
}

variable "registry" {
  type        = string
  description = "Container registry login server"
}

variable "image_version" {
  type        = string
  description = "Full commit SHA of the image to run"
  validation {
    condition     = can(regex("^[0-9a-f]{40}$", var.image_version))
    error_message = "Use a full commit SHA."
  }
}
