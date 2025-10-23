# AWS Transfer Family Server
resource "aws_transfer_server" "sftp" {
  identity_provider_type = "SERVICE_MANAGED"
  protocols              = ["SFTP"]
  endpoint_type          = "VPC"

  endpoint_details {
    subnet_ids         = aws_subnet.private[*].id
    vpc_id             = aws_vpc.main.id
    security_group_ids = [aws_security_group.transfer_family.id]
  }

  domain                 = "S3"
  logging_role          = aws_iam_role.transfer_logging.arn
  structured_log_destinations = [aws_cloudwatch_log_group.transfer_family.arn]

  tags = {
    Name = "${var.project_name}-sftp-server"
  }
}

# CloudWatch Log Group for Transfer Family
resource "aws_cloudwatch_log_group" "transfer_family" {
  name              = "/aws/transfer/${var.project_name}"
  retention_in_days = var.cloudwatch_log_retention_days

  tags = {
    Name = "${var.project_name}-transfer-family-logs"
  }
}

# IAM Role for Transfer Family Logging
resource "aws_iam_role" "transfer_logging" {
  name = "${var.project_name}-transfer-logging-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "transfer.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-transfer-logging-role"
  }
}

resource "aws_iam_role_policy" "transfer_logging" {
  name = "${var.project_name}-transfer-logging-policy"
  role = aws_iam_role.transfer_logging.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:DescribeLogGroups",
          "logs:DescribeLogStreams",
          "logs:PutLogEvents"
        ]
        Resource = "${aws_cloudwatch_log_group.transfer_family.arn}:*"
      }
    ]
  })
}

# IAM Role for Transfer Family Users
resource "aws_iam_role" "transfer_user" {
  name = "${var.project_name}-transfer-user-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "transfer.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-transfer-user-role"
  }
}

resource "aws_iam_role_policy" "transfer_user_s3_access" {
  name = "${var.project_name}-transfer-user-s3-policy"
  role = aws_iam_role.transfer_user.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:DeleteObject",
          "s3:DeleteObjectVersion",
          "s3:GetObject",
          "s3:GetObjectVersion",
          "s3:PutObject",
          "s3:GetObjectAcl",
          "s3:PutObjectAcl"
        ]
        Resource = [
          "${aws_s3_bucket.file_ingestion.arn}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ]
        Resource = aws_s3_bucket.file_ingestion.arn
        Condition = {
          StringLike = {
            "s3:prefix" = [
              "uploads/*",
              "home/*"
            ]
          }
        }
      }
    ]
  })
}

# Example Transfer Family Users (created from variables)
resource "aws_transfer_user" "users" {
  count = length(var.sftp_users)

  server_id = aws_transfer_server.sftp.id
  user_name = var.sftp_users[count.index].username
  role      = aws_iam_role.transfer_user.arn

  home_directory_type = "LOGICAL"
  home_directory_mappings {
    entry  = "/"
    target = "/${aws_s3_bucket.file_ingestion.bucket}/${var.sftp_users[count.index].home_dir}"
  }

  tags = {
    Name = "${var.project_name}-sftp-user-${var.sftp_users[count.index].username}"
  }
}

# SSH Keys for Transfer Family Users
resource "aws_transfer_ssh_key" "user_keys" {
  count = length(var.sftp_users)

  server_id = aws_transfer_server.sftp.id
  user_name = aws_transfer_user.users[count.index].user_name
  body      = var.sftp_users[count.index].public_key
}

# Network Load Balancer for Transfer Family (for static IP)
resource "aws_lb" "transfer_nlb" {
  name               = "${var.project_name}-transfer-nlb"
  internal           = false
  load_balancer_type = "network"
  subnets            = aws_subnet.public[*].id

  enable_deletion_protection = var.environment == "production" ? true : false

  tags = {
    Name = "${var.project_name}-transfer-nlb"
  }
}

# Target Group for Transfer Family
resource "aws_lb_target_group" "transfer" {
  name     = "${var.project_name}-transfer-tg"
  port     = 22
  protocol = "TCP"
  vpc_id   = aws_vpc.main.id
  target_type = "ip"

  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 30
    port                = "traffic-port"
    protocol            = "TCP"
    timeout             = 10
    unhealthy_threshold = 2
  }

  tags = {
    Name = "${var.project_name}-transfer-tg"
  }
}

# NLB Listener for SFTP
resource "aws_lb_listener" "transfer" {
  load_balancer_arn = aws_lb.transfer_nlb.arn
  port              = "22"
  protocol          = "TCP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.transfer.arn
  }
}

# Route 53 Record for SFTP Endpoint
resource "aws_route53_zone" "main" {
  count = var.environment == "production" ? 1 : 0
  name  = "example.com"

  tags = {
    Name = "${var.project_name}-dns-zone"
  }
}

resource "aws_route53_record" "sftp" {
  count   = var.environment == "production" ? 1 : 0
  zone_id = aws_route53_zone.main[0].zone_id
  name    = "sftp"
  type    = "CNAME"
  ttl     = "300"
  records = [aws_lb.transfer_nlb.dns_name]
}

# CloudWatch Alarms for Transfer Family
resource "aws_cloudwatch_metric_alarm" "transfer_bytes_in" {
  alarm_name          = "${var.project_name}-transfer-bytes-in"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "BytesIn"
  namespace           = "AWS/Transfer"
  period              = "300"
  statistic           = "Sum"
  threshold           = "1000000000"  # 1GB
  alarm_description   = "This metric monitors Transfer Family bytes in"

  dimensions = {
    ServerId = aws_transfer_server.sftp.id
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

resource "aws_cloudwatch_metric_alarm" "transfer_files_in" {
  alarm_name          = "${var.project_name}-transfer-files-in"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "FilesIn"
  namespace           = "AWS/Transfer"
  period              = "300"
  statistic           = "Sum"
  threshold           = "1000"
  alarm_description   = "This metric monitors Transfer Family files in"

  dimensions = {
    ServerId = aws_transfer_server.sftp.id
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}