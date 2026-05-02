output "models_bucket_name" {
  value = aws_s3_bucket.buckets["models"].id
}

output "data_bucket_name" {
  value = aws_s3_bucket.buckets["data"].id
}

output "logs_bucket_name" {
  value = aws_s3_bucket.buckets["logs"].id
}

output "bucket_arns" {
  value = { for k, b in aws_s3_bucket.buckets : k => b.arn }
}
