variable "name" {
  description = "Name"
  type        = string
  default     = "datadog-firehose"
}

variable "datadog_access_key" {
  description = "DataDog access key"
  type        = string
}

variable "datadog_metrics_endpoint" {
  description = "DataDog endpoint"
  type        = string
}

variable "datadog_logs_endpoint" {
  description = "DataDog endpoint"
  type        = string
}

variable "content_encoding" {
  description = "Firehose Content Encoding"
  type        = string
  default     = "GZIP"
}

variable "firehose_logs" {
  description = "Firehose Logs Enabled"
  type        = bool
  default     = true
}

# tflint-ignore: terraform_unused_declarations
variable "firehose_logs_encryption_key_arn" {
  description = "Deprecated, unused: the module creates its own KMS keys. Kept so existing callers don't break. SSE Key ARN"
  type        = string
  default     = null
}

variable "firehose_logs_buffering_size" {
  description = "Firehose Buffering Size"
  type        = number
  default     = 4
}

variable "firehose_logs_buffering_interval" {
  description = "Firehose Buffering Interval"
  type        = number
  default     = 60
}

# tflint-ignore: terraform_unused_declarations
variable "firehose_logs_s3_encryption_key_arn" {
  description = "Deprecated, unused: the module creates its own KMS keys. Kept so existing callers don't break. S3 Failed Bucket SSE Key ARN"
  type        = string
  default     = null
}

variable "firehose_metrics" {
  description = "Firehose Metrics Enabled"
  type        = bool
  default     = true
}

# tflint-ignore: terraform_unused_declarations
variable "firehose_metrics_encryption_key_arn" {
  description = "Deprecated, unused: the module creates its own KMS keys. Kept so existing callers don't break. SSE Key ARN"
  type        = string
  default     = null
}

variable "firehose_metrics_buffering_size" {
  description = "Firehose Buffering Size"
  type        = number
  default     = 4
}

variable "firehose_metrics_buffering_interval" {
  description = "Firehose Buffering Interval"
  type        = number
  default     = 60
}

# tflint-ignore: terraform_unused_declarations
variable "firehose_metrics_s3_encryption_key_arn" {
  description = "Deprecated, unused: the module creates its own KMS keys. Kept so existing callers don't break. S3 Failed Bucket SSE Key ARN"
  type        = string
  default     = null
}

variable "s3_metrics_failed_retention_days" {
  description = "S3 Metrics Failed Bucket Retention in Days"
  type        = number
  default     = 14
}

variable "s3_logs_failed_retention_days" {
  description = "S3 Logs Failed Bucket Retention in Days"
  type        = number
  default     = 14
}

variable "s3_access_logs_retention_days" {
  description = "S3 Failed Buckets Access Logs Retention in Days"
  type        = number
  default     = 1
}

variable "firehose_error_log_retention_days" {
  description = "CloudWatch Firehose error log retention in days"
  type        = number
  default     = 365
}
