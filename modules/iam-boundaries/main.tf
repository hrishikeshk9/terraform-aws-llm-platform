################################################################################
# IAM Permission Boundaries
#
# Permission boundaries cap the maximum permissions any IAM role created by
# EKS workloads can have, even if the role's policy allows more.
# This prevents privilege escalation: a compromised pod cannot create an
# IAM role with admin permissions even if it has iam:CreateRole.
################################################################################

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.name
}

################################################################################
# Workload Permission Boundary
# Applied to all IRSA roles created for EKS workloads.
################################################################################

resource "aws_iam_policy" "workload_boundary" {
  name        = "${var.prefix}-workload-boundary"
  description = "Permission boundary for EKS workload IAM roles"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowS3ModelArtifacts"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListBucket",
        ]
        Resource = [
          "arn:aws:s3:::${var.model_bucket_name}",
          "arn:aws:s3:::${var.model_bucket_name}/*",
          "arn:aws:s3:::${var.data_bucket_name}",
          "arn:aws:s3:::${var.data_bucket_name}/*",
        ]
      },
      {
        Sid    = "AllowCloudWatchMetrics"
        Effect = "Allow"
        Action = [
          "cloudwatch:PutMetricData",
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "cloudwatch:namespace" = "LLMPlatform"
          }
        }
      },
      {
        Sid    = "AllowECRPull"
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer",
        ]
        Resource = "*"
      },
      {
        Sid    = "DenyIAMEscalation"
        Effect = "Deny"
        Action = [
          "iam:CreateRole",
          "iam:AttachRolePolicy",
          "iam:PutRolePolicy",
          "iam:PassRole",
          "sts:AssumeRole",
        ]
        Resource = "*"
        Condition = {
          StringNotEquals = {
            "iam:PermissionsBoundary" = "arn:aws:iam::${local.account_id}:policy/${var.prefix}-workload-boundary"
          }
        }
      },
    ]
  })

  tags = var.tags
}

################################################################################
# Outputs
################################################################################

output "workload_boundary_arn" {
  value       = aws_iam_policy.workload_boundary.arn
  description = "ARN to attach as PermissionsBoundary on all workload IAM roles"
}
