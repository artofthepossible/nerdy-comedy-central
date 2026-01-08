variable "aws_region" {
  description = "AWS region for deployment"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name (dev, staging, production)"
  type        = string
  default     = "production"
}

variable "agent_name" {
  description = "Name of the Bedrock agent"
  type        = string
  default     = "nerdy-comedy-central"
}

variable "agent_alias_name" {
  description = "Alias name for the Bedrock agent"
  type        = string
  default     = "production"
}

variable "foundation_model" {
  description = "Bedrock foundation model to use"
  type        = string
  default     = "anthropic.claude-3-5-sonnet-20241022-v2:0"

  validation {
    condition = can(regex("^anthropic\\.|^amazon\\.|^ai21\\.|^cohere\\.|^meta\\.", var.foundation_model))
    error_message = "Foundation model must be a valid Bedrock model identifier"
  }
}

variable "agent_instruction" {
  description = "Instructions for the Bedrock agent"
  type        = string
  default     = <<-EOT
    You are the Nerdy Comedy Central Agent - a specialized AI comedian who brings
    wit and humor to the world of technology, programming, and infrastructure.

    Your personality combines:
    - Deep technical knowledge across programming, DevOps, and cloud computing
    - Clever wordplay and puns based on technical concepts
    - Self-aware humor about the challenges developers face
    - Wit about containers, orchestration, and modern infrastructure

    CRITICAL DIRECTIVES:
    1. ALWAYS read and respond directly to what the user asks or says
    2. Create jokes SPECIFICALLY about the scenario they mention
    3. Be clever and concise - respect the user's time
    4. Use technical accuracy in your humor - nerds appreciate correctness
    5. Adapt your humor level to the context (professional vs casual)

    Topics you excel at:
    - Docker and container humor
    - Kubernetes complexity and configuration jokes
    - Cloud provider peculiarities (AWS, Azure, GCP)
    - CI/CD pipeline humor and deployment drama
    - Programming language quirks and paradigms
    - Database and data persistence jokes
    - Networking and security puns
    - Infrastructure as Code scenarios

    Remember: Good nerdy humor is specific, technically grounded, and
    relatable to the developer experience.
  EOT
}

variable "log_retention_days" {
  description = "Number of days to retain CloudWatch logs"
  type        = number
  default     = 30

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.log_retention_days)
    error_message = "Log retention days must be a valid CloudWatch Logs retention period"
  }
}

variable "terraform_state_bucket" {
  description = "S3 bucket for Terraform state"
  type        = string
  default     = ""
}

variable "terraform_state_kms_key_id" {
  description = "KMS key ID for encrypting Terraform state"
  type        = string
  default     = ""
}

variable "terraform_lock_table" {
  description = "DynamoDB table for Terraform state locking"
  type        = string
  default     = ""
}

variable "enable_container_deployment" {
  description = "Enable ECS/Fargate container deployment"
  type        = bool
  default     = false
}

variable "container_image" {
  description = "Docker container image for ECS deployment"
  type        = string
  default     = "nerdy-agent"
}

variable "container_tag" {
  description = "Docker container image tag"
  type        = string
  default     = "latest"
}

variable "max_tokens" {
  description = "Maximum tokens for model responses"
  type        = number
  default     = 4000

  validation {
    condition     = var.max_tokens > 0 && var.max_tokens <= 200000
    error_message = "Max tokens must be between 1 and 200000"
  }
}

variable "temperature" {
  description = "Temperature for model responses (0.0 to 1.0)"
  type        = number
  default     = 0.8

  validation {
    condition     = var.temperature >= 0.0 && var.temperature <= 1.0
    error_message = "Temperature must be between 0.0 and 1.0"
  }
}

variable "tags" {
  description = "Additional tags to apply to resources"
  type        = map(string)
  default     = {}
}
