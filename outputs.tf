# VPC Outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.main.cidr_block
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = aws_subnet.private[*].id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = aws_subnet.public[*].id
}

output "availability_zones" {
  description = "Availability zones used"
  value       = aws_subnet.private[*].availability_zone
}

# Load Balancer Outputs
output "load_balancer_dns_name" {
  description = "DNS name of the load balancer"
  value       = aws_lb.main.dns_name
}

output "load_balancer_zone_id" {
  description = "Zone ID of the load balancer"
  value       = aws_lb.main.zone_id
}

output "load_balancer_arn" {
  description = "ARN of the load balancer"
  value       = aws_lb.main.arn
}

# ECS Outputs
output "ecs_cluster_id" {
  description = "ID of the ECS cluster"
  value       = aws_ecs_cluster.main.id
}

output "ecs_cluster_arn" {
  description = "ARN of the ECS cluster"
  value       = aws_ecs_cluster.main.arn
}

output "ecs_service_name" {
  description = "Name of the ECS service"
  value       = aws_ecs_service.web_app.name
}

# S3 Outputs
output "s3_bucket_main" {
  description = "Name of the main S3 bucket"
  value       = aws_s3_bucket.main.bucket
}

output "s3_bucket_file_ingestion" {
  description = "Name of the file ingestion S3 bucket"
  value       = aws_s3_bucket.file_ingestion.bucket
}

output "s3_bucket_analytics" {
  description = "Name of the analytics S3 bucket"
  value       = aws_s3_bucket.analytics.bucket
}

output "s3_kms_key_id" {
  description = "KMS key ID used for S3 encryption"
  value       = aws_kms_key.s3.id
}

# EFS Outputs
output "efs_file_system_id" {
  description = "ID of the EFS file system"
  value       = aws_efs_file_system.main.id
}

output "efs_file_system_arn" {
  description = "ARN of the EFS file system"
  value       = aws_efs_file_system.main.arn
}

output "efs_mount_target_ids" {
  description = "IDs of the EFS mount targets"
  value       = aws_efs_mount_target.main[*].id
}

output "efs_access_point_web_app_id" {
  description = "ID of the EFS access point for web app"
  value       = aws_efs_access_point.web_app.id
}

output "efs_access_point_rstudio_id" {
  description = "ID of the EFS access point for R Studio"
  value       = aws_efs_access_point.rstudio.id
}

# Transfer Family Outputs
output "transfer_server_id" {
  description = "ID of the Transfer Family server"
  value       = aws_transfer_server.sftp.id
}

output "transfer_server_endpoint" {
  description = "Endpoint of the Transfer Family server"
  value       = aws_transfer_server.sftp.endpoint
}

# Security Group Outputs
output "alb_security_group_id" {
  description = "ID of the ALB security group"
  value       = aws_security_group.alb.id
}

output "ecs_service_security_group_id" {
  description = "ID of the ECS service security group"
  value       = aws_security_group.ecs_service.id
}

output "ecs_ec2_security_group_id" {
  description = "ID of the ECS EC2 security group"
  value       = aws_security_group.ecs_ec2.id
}

# Monitoring Outputs
output "cloudwatch_log_group_ecs" {
  description = "Name of the ECS CloudWatch log group"
  value       = aws_cloudwatch_log_group.ecs.name
}

output "sns_topic_alerts_arn" {
  description = "ARN of the SNS topic for alerts"
  value       = aws_sns_topic.alerts.arn
}

output "guardduty_detector_id" {
  description = "ID of the GuardDuty detector"
  value       = var.enable_guardduty ? aws_guardduty_detector.main[0].id : null
}

# ECR Output
output "ecr_repository_url" {
  description = "URL of the ECR repository"
  value       = aws_ecr_repository.main.repository_url
}

# WAF Output
output "waf_web_acl_arn" {
  description = "ARN of the WAF web ACL"
  value       = var.enable_waf ? aws_wafv2_web_acl.main[0].arn : null
}

# IAM Role Outputs
output "ecs_task_execution_role_arn" {
  description = "ARN of the ECS task execution role"
  value       = aws_iam_role.ecs_execution_role.arn
}

output "ecs_task_role_arn" {
  description = "ARN of the ECS task role"
  value       = aws_iam_role.ecs_task_role.arn
}

# Network Load Balancer for Transfer Family
output "transfer_nlb_dns_name" {
  description = "DNS name of the Transfer Family Network Load Balancer"
  value       = aws_lb.transfer_nlb.dns_name
}

# Route 53 (if enabled)
output "route53_zone_id" {
  description = "Route 53 hosted zone ID"
  value       = var.environment == "production" ? aws_route53_zone.main[0].zone_id : null
}

output "sftp_dns_name" {
  description = "DNS name for SFTP access"
  value       = var.environment == "production" ? aws_route53_record.sftp[0].fqdn : aws_lb.transfer_nlb.dns_name
}

# CloudWatch Dashboard
output "cloudwatch_dashboard_url" {
  description = "URL to the CloudWatch dashboard"
  value       = "https://${var.aws_region}.console.aws.amazon.com/cloudwatch/home?region=${var.aws_region}#dashboards:name=${aws_cloudwatch_dashboard.main.dashboard_name}"
}

# Cost and compliance information
output "estimated_monthly_cost_usd" {
  description = "Estimated monthly cost in USD (approximate)"
  value = "This architecture will cost approximately $500-1500/month depending on usage. Major cost drivers: NAT Gateways (~$90/month), ALB (~$20/month), ECS Fargate (~$30-300/month), EFS (~$20-100/month), Transfer Family (~$216/month)"
}

output "well_architected_pillars_implemented" {
  description = "Well-Architected Framework pillars addressed by this infrastructure"
  value = {
    operational_excellence = "CloudWatch monitoring, automated scaling, Infrastructure as Code"
    security = "WAF, GuardDuty, VPC isolation, encryption at rest/transit, least privilege IAM"
    reliability = "Multi-AZ deployment, auto-scaling, health checks, backup policies"
    performance_efficiency = "Auto-scaling, CloudWatch insights, EFS performance mode selection"
    cost_optimization = "Spot instances (optional), lifecycle policies, resource right-sizing"
    sustainability = "Efficient resource allocation, automated scaling to minimize waste"
  }
}