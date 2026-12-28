output "app_url" {
  description = "Open this address in the browser"
  value       = "http://${aws_lb.main.dns_name}"
}

output "ssh_command" {
  description = "Connect to the EC2 instance"
  value       = "ssh -i ${trimsuffix(var.public_key_path, ".pub")} ec2-user@${aws_instance.app.public_ip}"
}

output "rds_endpoint" {
  description = "Private database address, reachable only from the EC2 instance"
  value       = aws_db_instance.main.address
}

output "avatar_bucket" {
  description = "Bucket for user avatars"
  value       = aws_s3_bucket.avatars.bucket
}
