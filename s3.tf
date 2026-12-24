# KMS Key for S3 Encryption
resource "aws_kms_key" "s3" {
  description             = "KMS key for S3 bucket encryption"
  deletion_window_in_days = 7

  tags = {
    Name = "${var.project_name}-s3-kms-key"
  }
}

resource "aws_kms_alias" "s3" {
  name          = "alias/${var.project_name}-s3"
  target_key_id = aws_kms_key.s3.key_id
}

# Main S3 bucket for application data
resource "aws_s3_bucket" "main" {
  bucket        = "${var.project_name}-data-${random_id.vpc_suffix.hex}"
  force_destroy = var.environment != "production"

  tags = {
    Name = "${var.project_name}-data-bucket"
  }
}

resource "aws_s3_bucket_ownership_controls" "main" {
  bucket = aws_s3_bucket.main.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_versioning" "main" {
  bucket = aws_s3_bucket.main.id
  versioning_configuration {
    status = var.s3_bucket_versioning ? "Enabled" : "Disabled"
  }
}

resource "aws_s3_bucket_encryption" "main" {
  bucket = aws_s3_bucket.main.id

  server_side_encryption_configuration {
    rule {
      apply_server_side_encryption_by_default {
        kms_master_key_id = aws_kms_key.s3.arn
        sse_algorithm     = "aws:kms"
      }
      bucket_key_enabled = true
    }
  }
}

resource "aws_s3_bucket_public_access_block" "main" {
  bucket = aws_s3_bucket.main.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "main" {
  bucket = aws_s3_bucket.main.id

  rule {
    id     = "main_lifecycle"
    status = "Enabled"

    expiration {
      days = 365
    }

    noncurrent_version_expiration {
      noncurrent_days = 90
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

resource "aws_s3_bucket_notification" "main" {
  bucket = aws_s3_bucket.main.id

  cloudwatch_configuration {
    cloudwatch_configuration_id = "${var.project_name}-s3-events"
    events                      = ["s3:ObjectCreated:*"]
  }
}

# S3 bucket for file ingestion
resource "aws_s3_bucket" "file_ingestion" {
  bucket        = "${var.project_name}-file-ingestion-${random_id.vpc_suffix.hex}"
  force_destroy = var.environment != "production"

  tags = {
    Name = "${var.project_name}-file-ingestion-bucket"
  }
}

resource "aws_s3_bucket_ownership_controls" "file_ingestion" {
  bucket = aws_s3_bucket.file_ingestion.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_versioning" "file_ingestion" {
  bucket = aws_s3_bucket.file_ingestion.id
  versioning_configuration {
    status = var.s3_bucket_versioning ? "Enabled" : "Disabled"
  }
}

resource "aws_s3_bucket_encryption" "file_ingestion" {
  bucket = aws_s3_bucket.file_ingestion.id

  server_side_encryption_configuration {
    rule {
      apply_server_side_encryption_by_default {
        kms_master_key_id = aws_kms_key.s3.arn
        sse_algorithm     = "aws:kms"
      }
      bucket_key_enabled = true
    }
  }
}

resource "aws_s3_bucket_public_access_block" "file_ingestion" {
  bucket = aws_s3_bucket.file_ingestion.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# S3 bucket for analytics and Athena results
resource "aws_s3_bucket" "analytics" {
  bucket        = "${var.project_name}-analytics-${random_id.vpc_suffix.hex}"
  force_destroy = var.environment != "production"

  tags = {
    Name = "${var.project_name}-analytics-bucket"
  }
}

resource "aws_s3_bucket_ownership_controls" "analytics" {
  bucket = aws_s3_bucket.analytics.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_versioning" "analytics" {
  bucket = aws_s3_bucket.analytics.id
  versioning_configuration {
    status = var.s3_bucket_versioning ? "Enabled" : "Disabled"
  }
}

resource "aws_s3_bucket_encryption" "analytics" {
  bucket = aws_s3_bucket.analytics.id

  server_side_encryption_configuration {
    rule {
      apply_server_side_encryption_by_default {
        kms_master_key_id = aws_kms_key.s3.arn
        sse_algorithm     = "aws:kms"
      }
      bucket_key_enabled = true
    }
  }
}

resource "aws_s3_bucket_public_access_block" "analytics" {
  bucket = aws_s3_bucket.analytics.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# S3 VPC Endpoint for private access
resource "aws_vpc_endpoint" "s3" {
  vpc_id       = aws_vpc.main.id
  service_name = "com.amazonaws.${var.aws_region}.s3"

  tags = {
    Name = "${var.project_name}-s3-endpoint"
  }
}

resource "aws_vpc_endpoint_route_table_association" "s3_private" {
  count = length(aws_route_table.private)

  vpc_endpoint_id = aws_vpc_endpoint.s3.id
  route_table_id  = aws_route_table.private[count.index].id
}

# CloudWatch event rule for S3 monitoring
resource "aws_cloudwatch_event_rule" "s3_events" {
  name        = "${var.project_name}-s3-events"
  description = "Capture S3 bucket events"

  event_pattern = jsonencode({
    source      = ["aws.s3"]
    detail-type = ["S3 Bucket Logging"]
    detail = {
      eventSource = ["s3.amazonaws.com"]
      eventName   = ["ObjectCreated:*", "ObjectRemoved:*"]
    }
  })
}

# CloudWatch log group for S3 events
resource "aws_cloudwatch_log_group" "s3_events" {
  name              = "/aws/s3/${var.project_name}"
  retention_in_days = var.cloudwatch_log_retention_days

  tags = {
    Name = "${var.project_name}-s3-logs"
  }
}

# CloudWatch event target
resource "aws_cloudwatch_event_target" "s3_log_target" {
  rule      = aws_cloudwatch_event_rule.s3_events.name
  target_id = "S3EventLogTarget"
  arn       = aws_cloudwatch_log_group.s3_events.arn
}

# S3 bucket policy for application access
resource "aws_s3_bucket_policy" "main" {
  bucket = aws_s3_bucket.main.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "DenyInsecureConnections"
        Effect = "Deny"
        Principal = "*"
        Action = "s3:*"
        Resource = [
          aws_s3_bucket.main.arn,
          "${aws_s3_bucket.main.arn}/*",
        ]
        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      },
      {
        Sid    = "AllowECSTaskAccess"
        Effect = "Allow"
        Principal = {
          AWS = aws_iam_role.ecs_task_role.arn
        }
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.main.arn,
          "${aws_s3_bucket.main.arn}/*"
        ]
      }
    ]
  })
}