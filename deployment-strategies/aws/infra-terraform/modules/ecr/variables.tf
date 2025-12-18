# ECR Module Variables

variable "name_prefix" {
  description = "Prefix for repository names"
  type        = string
}

variable "repository_names" {
  description = "List of repository names to create"
  type        = list(string)
}

variable "scan_on_push" {
  description = "Enable image scanning on push"
  type        = bool
  default     = true
}

variable "enable_cross_account_access" {
  description = "Enable cross-account access to repositories"
  type        = bool
  default     = false
}

variable "allowed_principal_arns" {
  description = "List of ARNs allowed to access repositories"
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Common tags for all resources"
  type        = map(string)
  default     = {}
}

