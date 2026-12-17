data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

data "aws_region" "current" {}

locals {
  error_log_group_name = "/aws/kinesisfirehose/${var.name}/delivery"
}

resource "aws_kms_key" "stream" {
  description         = "${var.name}-stream"
  enable_key_rotation = true
  policy              = data.aws_iam_policy_document.stream.json
}

data "aws_iam_policy_document" "stream" {
  statement {
    sid = "CMKOwnerPolicy"

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }

    actions   = ["kms:*"]
    resources = ["*"]
  }

  # CloudWatch Logs encrypts this stream's error log group with the same key,
  # and only that group (encryption context bound to its ARN).
  statement {
    sid = "CloudWatchLogsErrorLogGroup"

    principals {
      type        = "Service"
      identifiers = ["logs.${data.aws_region.current.name}.amazonaws.com"]
    }

    actions = [
      "kms:Encrypt*",
      "kms:Decrypt*",
      "kms:ReEncrypt*",
      "kms:GenerateDataKey*",
      "kms:Describe*",
    ]
    resources = ["*"]

    condition {
      test     = "ArnEquals"
      variable = "kms:EncryptionContext:aws:logs:arn"
      values   = ["arn:${data.aws_partition.current.partition}:logs:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:log-group:${local.error_log_group_name}"]
    }
  }
}

# Firehose delivery errors. Encrypted with the stream's key and kept a year by
# default, so the group meets the log retention and encryption checks
# (Prowler cloudwatch_log_group_kms_encryption_enabled and
# cloudwatch_log_group_retention_policy_specific_days_enabled) without each
# caller setting them.
resource "aws_cloudwatch_log_group" "firehose_errors" {
  # The console's default is /aws/kinesisfirehose/<stream name>. Stream names
  # cannot contain slashes, so this nested group can never be that default.
  name              = local.error_log_group_name
  retention_in_days = var.error_log_retention_days
  kms_key_id        = aws_kms_key.stream.arn
}

resource "aws_cloudwatch_log_stream" "firehose_errors" {
  name           = "HttpEndpointDelivery"
  log_group_name = aws_cloudwatch_log_group.firehose_errors.name
}

resource "aws_kinesis_firehose_delivery_stream" "kinesis_firehose_stream_logs" {
  name        = var.name
  destination = "http_endpoint"

  server_side_encryption {
    enabled  = true
    key_type = "CUSTOMER_MANAGED_CMK"
    key_arn  = aws_kms_key.stream.arn
  }

  http_endpoint_configuration {
    url                = var.datadog_endpoint
    name               = "Datadog"
    access_key         = var.datadog_access_key
    buffering_size     = var.buffering_size
    buffering_interval = var.buffering_interval
    role_arn           = var.role_arn
    s3_backup_mode     = "FailedDataOnly"

    s3_configuration {
      role_arn   = var.role_arn
      bucket_arn = aws_s3_bucket.failed.arn
    }

    request_configuration {
      content_encoding = var.content_encoding
    }

    cloudwatch_logging_options {
      enabled         = true
      log_group_name  = aws_cloudwatch_log_group.firehose_errors.name
      log_stream_name = aws_cloudwatch_log_stream.firehose_errors.name
    }
  }
}

resource "aws_kms_key" "failed" {
  description         = "${var.name}-failed"
  enable_key_rotation = true
  policy              = data.aws_iam_policy_document.failed.json
}

data "aws_iam_policy_document" "failed" {
  statement {
    sid = "CMKOwnerPolicy"

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }

    actions   = ["kms:*"]
    resources = ["*"]
  }
}

resource "aws_s3_bucket" "failed" {
  bucket = "${data.aws_caller_identity.current.account_id}-${var.name}-failed"
}

resource "aws_s3_bucket_server_side_encryption_configuration" "failed" {
  bucket = aws_s3_bucket.failed.bucket
  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = aws_kms_key.failed.arn
      sse_algorithm     = "aws:kms"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "failed" {
  bucket = aws_s3_bucket.failed.id

  rule {
    id     = "delete"
    status = "Enabled"

    filter {}

    noncurrent_version_expiration {
      noncurrent_days = var.s3_retention_days
    }

    expiration {
      days = var.s3_retention_days
    }
  }
}

resource "aws_s3_bucket_logging" "failed" {
  bucket        = aws_s3_bucket.failed.id
  target_bucket = var.s3_access_log_bucket
  target_prefix = "logs/"
}

resource "aws_s3_bucket_versioning" "failed" {
  bucket = aws_s3_bucket.failed.id
  versioning_configuration {
    status = "Enabled"
  }
}

data "aws_iam_policy_document" "failed_bucket" {
  # Deny any request not made over TLS, on the bucket and its objects
  # (Vanta: "S3 buckets allow only HTTPS traffic").
  statement {
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]
    resources = [
      aws_s3_bucket.failed.arn,
      "${aws_s3_bucket.failed.arn}/*",
    ]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "failed" {
  bucket = aws_s3_bucket.failed.id
  policy = data.aws_iam_policy_document.failed_bucket.json
}

resource "aws_s3_bucket_public_access_block" "failed" {
  bucket = aws_s3_bucket.failed.id

  block_public_acls       = true
  block_public_policy     = true
  restrict_public_buckets = true
  ignore_public_acls      = true
}
