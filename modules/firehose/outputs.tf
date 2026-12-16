output "firehose_delivery_stream_arn" {
  value = aws_kinesis_firehose_delivery_stream.kinesis_firehose_stream_logs.arn
}

output "stream_kms_key_arn" {
  value = aws_kms_key.stream.arn
}

output "failed_bucket_arn" {
  value = aws_s3_bucket.failed.arn
}

output "failed_kms_key_arn" {
  value = aws_kms_key.failed.arn
}

output "error_log_stream_arn" {
  value = aws_cloudwatch_log_stream.firehose_errors.arn
}
