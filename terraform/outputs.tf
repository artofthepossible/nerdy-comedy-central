output "bedrock_agent_id" {
  description = "The ID of the Bedrock agent"
  value       = aws_bedrockagent_agent.nerdy_comedian.agent_id
}

output "bedrock_agent_arn" {
  description = "The ARN of the Bedrock agent"
  value       = aws_bedrockagent_agent.nerdy_comedian.agent_arn
}

output "bedrock_agent_alias_id" {
  description = "The ID of the Bedrock agent alias"
  value       = aws_bedrockagent_agent_alias.nerdy_comedian.agent_alias_id
}

output "bedrock_agent_alias_arn" {
  description = "The ARN of the Bedrock agent alias"
  value       = aws_bedrockagent_agent_alias.nerdy_comedian.agent_alias_arn
}

output "kms_key_id" {
  description = "The ID of the KMS key for encryption"
  value       = aws_kms_key.nerdy_agent.key_id
}

output "kms_key_arn" {
  description = "The ARN of the KMS key for encryption"
  value       = aws_kms_key.nerdy_agent.arn
}

output "kms_key_alias" {
  description = "The alias of the KMS key"
  value       = aws_kms_alias.nerdy_agent.name
}

output "execution_role_arn" {
  description = "The ARN of the agent execution role"
  value       = aws_iam_role.nerdy_agent_execution.arn
}

output "execution_role_name" {
  description = "The name of the agent execution role"
  value       = aws_iam_role.nerdy_agent_execution.name
}

output "cloudwatch_log_group_name" {
  description = "The name of the CloudWatch log group"
  value       = aws_cloudwatch_log_group.nerdy_agent.name
}

output "cloudwatch_log_group_arn" {
  description = "The ARN of the CloudWatch log group"
  value       = aws_cloudwatch_log_group.nerdy_agent.arn
}

output "s3_bucket_name" {
  description = "The name of the S3 bucket for agent resources"
  value       = aws_s3_bucket.nerdy_agent_resources.bucket
}

output "s3_bucket_arn" {
  description = "The ARN of the S3 bucket for agent resources"
  value       = aws_s3_bucket.nerdy_agent_resources.arn
}

output "ecs_cluster_name" {
  description = "The name of the ECS cluster (if enabled)"
  value       = var.enable_container_deployment ? aws_ecs_cluster.nerdy_agent[0].name : null
}

output "ecs_cluster_arn" {
  description = "The ARN of the ECS cluster (if enabled)"
  value       = var.enable_container_deployment ? aws_ecs_cluster.nerdy_agent[0].arn : null
}

output "ecs_task_definition_arn" {
  description = "The ARN of the ECS task definition (if enabled)"
  value       = var.enable_container_deployment ? aws_ecs_task_definition.nerdy_agent[0].arn : null
}

output "environment_variables" {
  description = "Environment variables for local development"
  value = {
    AWS_REGION              = var.aws_region
    BEDROCK_AGENT_ID        = aws_bedrockagent_agent.nerdy_comedian.agent_id
    BEDROCK_AGENT_ALIAS_ID  = aws_bedrockagent_agent_alias.nerdy_comedian.agent_alias_id
    KMS_KEY_ID              = aws_kms_key.nerdy_agent.key_id
    AI_MODEL                = var.foundation_model
    AI_MAX_TOKENS           = var.max_tokens
    AI_TEMPERATURE          = var.temperature
  }
  sensitive = false
}

output "deployment_instructions" {
  description = "Instructions for deploying the agent"
  value = <<-EOT
    Deployment Instructions:
    =======================

    1. Export the following environment variables:
       export AWS_REGION=${var.aws_region}
       export BEDROCK_AGENT_ID=${aws_bedrockagent_agent.nerdy_comedian.agent_id}
       export BEDROCK_AGENT_ALIAS_ID=${aws_bedrockagent_agent_alias.nerdy_comedian.agent_alias_id}
       export KMS_KEY_ID=${aws_kms_key.nerdy_agent.key_id}
       export AI_MODEL=${var.foundation_model}

    2. For Docker deployment:
       docker compose up -d

    3. For Docker sandbox deployment:
       docker compose -f docker-compose.sandbox.yml up -d

    4. Test the deployment:
       curl http://localhost:8080/health
       curl -X POST http://localhost:8080/joke \
         -H "Content-Type: application/json" \
         -d '{"topic":"Docker","context":"containers"}'

    5. View logs:
       docker compose logs -f nerdy-agent

    CloudWatch Logs: ${aws_cloudwatch_log_group.nerdy_agent.name}
    S3 Resources: ${aws_s3_bucket.nerdy_agent_resources.bucket}
  EOT
}
