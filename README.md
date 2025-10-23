# Well-Architected AWS Infrastructure

This Terraform configuration implements a comprehensive, production-ready AWS infrastructure following the [AWS Well-Architected Framework](https://docs.aws.amazon.com/wellarchitected/latest/framework/the-pillars-of-the-framework.html) principles and best practices.

## Architecture Overview

This infrastructure implements a multi-tier, highly available application platform with the following components:

### Core Infrastructure
- **VPC**: Multi-AZ Virtual Private Cloud with public/private subnet architecture
- **Compute**: ECS clusters with Fargate and EC2 capacity providers, auto-scaling
- **Storage**: S3 buckets with encryption, EFS file system with multi-AZ mount targets
- **Networking**: Application Load Balancer, NAT Gateways, VPC endpoints
- **Security**: WAF, GuardDuty, security groups with least privilege access

### Data & Analytics
- **File Transfer**: AWS Transfer Family for SFTP access
- **Analytics**: S3 buckets configured for Athena queries
- **Container Registry**: ECR with image scanning and lifecycle policies

### Monitoring & Compliance
- **Observability**: CloudWatch dashboards, alarms, log aggregation
- **Security Monitoring**: GuardDuty threat detection, VPC Flow Logs
- **Compliance**: AWS Config for resource compliance monitoring
- **Audit**: CloudTrail for API activity logging

## Well-Architected Framework Compliance

### 🏗️ Operational Excellence
- **Infrastructure as Code**: Complete Terraform automation
- **Monitoring**: Comprehensive CloudWatch dashboards and alarms
- **Automation**: Auto-scaling, automated backups, lifecycle policies

### 🛡️ Security
- **Defense in Depth**: WAF, security groups, NACLs, GuardDuty
- **Encryption**: At-rest and in-transit encryption for all data stores
- **Access Control**: IAM roles with least privilege principles
- **Network Security**: Private subnets, VPC isolation, secure endpoints

### 🔄 Reliability
- **Multi-AZ**: Resources distributed across availability zones
- **Auto-scaling**: Automatic capacity adjustment based on demand
- **Health Checks**: Load balancer and service health monitoring
- **Backup**: Automated EFS backups, S3 versioning

### ⚡ Performance Efficiency
- **Right-sizing**: Configurable instance types and auto-scaling
- **Caching**: EFS performance modes, S3 transfer acceleration ready
- **Monitoring**: Performance insights and metrics collection

### 💰 Cost Optimization
- **Spot Instances**: Optional Spot instance support for cost savings
- **Lifecycle Management**: S3 lifecycle policies, ECR image cleanup
- **Resource Optimization**: Configurable capacity and performance settings

### 🌱 Sustainability
- **Efficient Scaling**: Automated resource allocation to minimize waste
- **Optimized Workloads**: Container-based architecture for resource efficiency

## Quick Start

### Prerequisites
- [Terraform](https://www.terraform.io/) >= 1.0
- AWS CLI configured with appropriate credentials
- An AWS account with necessary permissions

### 1. Clone and Configure
```bash
# Copy the example variables file
cp terraform.tfvars.example terraform.tfvars

# Edit terraform.tfvars with your specific values
# Important: Add your SSH public keys for SFTP users
# Important: Add your SSL certificate ARN if you have one
```

### 2. Deploy Infrastructure
```bash
# Initialize Terraform
terraform init

# Review the plan
terraform plan

# Apply the infrastructure
terraform apply
```

### 3. Post-Deployment
After deployment, you'll receive outputs including:
- Load balancer DNS name
- ECS cluster details
- S3 bucket names
- SFTP endpoint information

## Configuration

### Environment-Specific Deployment

For development environment:
```bash
terraform apply -var-file="terraform.tfvars.development"
```

For production environment:
```bash
terraform apply -var-file="terraform.tfvars.example"
```

### Key Configuration Options

| Variable | Description | Default | Production Recommendation |
|----------|-------------|---------|-------------------------|
| `enable_guardduty` | Enable threat detection | `true` | `true` |
| `enable_waf` | Enable web application firewall | `true` | `true` |
| `enable_spot_instances` | Use Spot instances for cost savings | `false` | `false` |
| `container_insights_enabled` | Enable ECS Container Insights | `true` | `true` |
| `efs_throughput_mode` | EFS throughput mode | `provisioned` | `provisioned` for predictable workloads |

## Security Considerations

### Network Security
- Private subnets for application workloads
- Security groups with minimal required access
- VPC Flow Logs for network monitoring
- WAF protection for web applications

### Data Protection
- KMS encryption for S3 and EFS
- S3 bucket policies preventing public access
- SSL/TLS for all data in transit
- IAM roles with least privilege access

### Compliance & Monitoring
- GuardDuty for threat detection
- Config for compliance monitoring
- CloudTrail for audit logging
- Automated security scanning in ECR

## Cost Estimation

Approximate monthly costs (varies by usage):

| Component | Estimated Monthly Cost |
|-----------|----------------------|
| NAT Gateways (2) | ~$90 |
| Application Load Balancer | ~$20 |
| ECS Fargate (moderate usage) | ~$50-300 |
| Transfer Family | ~$216 |
| EFS (100 GB) | ~$30 |
| S3 Storage (moderate) | ~$20-50 |
| CloudWatch/Monitoring | ~$20-40 |
| **Total** | **~$450-750** |

*Costs can be reduced by:*
- Using Spot instances (`enable_spot_instances = true`)
- Reducing Transfer Family usage
- Optimizing EFS performance modes
- Using S3 lifecycle policies

## Scaling & Performance

### Auto Scaling Configuration
The infrastructure includes multiple auto-scaling mechanisms:
- **ECS Service Scaling**: Based on CPU and memory utilization
- **EC2 Auto Scaling**: For ECS capacity providers
- **Application Load Balancer**: Automatic load distribution

### Performance Optimization
- **EFS Performance Modes**: Configurable based on workload
- **ECS Task Sizing**: Adjustable CPU and memory allocations
- **Multi-AZ Deployment**: Reduced latency through geographic distribution

## Monitoring & Alerting

### CloudWatch Integration
- Custom dashboards for infrastructure overview
- Automated alarms for critical metrics
- Log aggregation from all components

### Alert Conditions
- High CPU/memory utilization
- Application errors (5XX responses)
- Storage capacity thresholds
- Security events via GuardDuty

## Backup & Disaster Recovery

### Automated Backups
- **EFS**: Automatic backup policies enabled
- **S3**: Versioning and lifecycle management
- **ECR**: Image lifecycle policies

### Multi-AZ Resilience
- All critical components deployed across multiple AZs
- Automatic failover capabilities
- Load balancer health checks

## Maintenance & Updates

### Infrastructure Updates
```bash
# Update Terraform configuration
terraform plan
terraform apply

# For infrastructure changes, consider:
# - Blue/green deployments for applications
# - Rolling updates for ECS services
# - Maintenance windows for database changes
```

### Container Updates
```bash
# Build and push new container image
docker build -t your-app .
docker tag your-app:latest ${ECR_REPOSITORY_URL}:latest
docker push ${ECR_REPOSITORY_URL}:latest

# Update ECS service (automatic rolling deployment)
aws ecs update-service --cluster ${CLUSTER_NAME} --service ${SERVICE_NAME} --force-new-deployment
```

## Support & Resources

### AWS Well-Architected Framework
- [Framework Overview](https://docs.aws.amazon.com/wellarchitected/latest/framework/the-pillars-of-the-framework.html)
- [Security Pillar](https://docs.aws.amazon.com/wellarchitected/latest/security-pillar/welcome.html)
- [Reliability Pillar](https://docs.aws.amazon.com/wellarchitected/latest/reliability-pillar/welcome.html)

### Terraform Resources
- [AWS Provider Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [Terraform Best Practices](https://www.terraform.io/docs/language/syntax/style.html)

### Troubleshooting
Common issues and solutions:
- **ECS Tasks Not Starting**: Check security group rules and IAM permissions
- **High Costs**: Review auto-scaling policies and consider Spot instances
- **Performance Issues**: Monitor CloudWatch metrics and adjust resource allocation

## Contributing

When modifying this infrastructure:
1. Test changes in development environment first
2. Follow Terraform best practices
3. Update documentation for any new components
4. Ensure security groups follow least privilege principle
5. Add appropriate monitoring and alerting for new resources

## License

This infrastructure template is provided as-is for educational and production use. Ensure you understand AWS costs and security implications before deployment.