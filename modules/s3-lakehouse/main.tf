# S3 lakehouse for ML artifacts.
#
# Three buckets with separate access policies:
#   models/   — model artifacts (training outputs, ROM checkpoints, serving snapshots)
#   data/     — training datasets and feature exports
#   logs/     — inference traces, eval results, cost metrics
#
# All buckets: versioning + server-side encryption (SSE-S3 or KMS).
# models/ additionally enforces MFA delete to prevent accidental deletion of
# production model artifacts. Lifecycle rules transition to IA after 30 days
# and Glacier after 90 days — model artifacts are read-rarely after deployment.

locals {
  buckets = {
    models = {
      name        = "${var.name_prefix}-models"
      mfa_delete  = var.enable_mfa_delete
      lifecycle_transitions = [
        { days = 30, storage_class = "STANDARD_IA" },
        { days = 90, storage_class = "GLACIER" },
      ]
    }
    data = {
      name        = "${var.name_prefix}-data"
      mfa_delete  = false
      lifecycle_transitions = [
        { days = 60, storage_class = "STANDARD_IA" },
      ]
    }
    logs = {
      name        = "${var.name_prefix}-logs"
      mfa_delete  = false
      lifecycle_transitions = [
        { days = 14, storage_class = "STANDARD_IA" },
        { days = 60, storage_class = "GLACIER" },
      ]
    }
  }
}

resource "aws_s3_bucket" "buckets" {
  for_each = local.buckets
  bucket   = each.value.name
  tags     = merge(var.tags, { Purpose = each.key })
}

resource "aws_s3_bucket_versioning" "buckets" {
  for_each = local.buckets
  bucket   = aws_s3_bucket.buckets[each.key].id

  versioning_configuration {
    status     = "Enabled"
    mfa_delete = each.value.mfa_delete ? "Enabled" : "Disabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "buckets" {
  for_each = local.buckets
  bucket   = aws_s3_bucket.buckets[each.key].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = var.kms_key_arn != "" ? "aws:kms" : "AES256"
      kms_master_key_id = var.kms_key_arn != "" ? var.kms_key_arn : null
    }
    bucket_key_enabled = var.kms_key_arn != "" ? true : false
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "buckets" {
  for_each = local.buckets
  bucket   = aws_s3_bucket.buckets[each.key].id

  rule {
    id     = "tiering"
    status = "Enabled"

    dynamic "transition" {
      for_each = each.value.lifecycle_transitions
      content {
        days          = transition.value.days
        storage_class = transition.value.storage_class
      }
    }

    expiration {
      days = 365  # Remove old versions after 1 year
    }
  }
}

resource "aws_s3_bucket_public_access_block" "buckets" {
  for_each = local.buckets
  bucket   = aws_s3_bucket.buckets[each.key].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
