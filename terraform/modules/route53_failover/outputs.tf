output "fqdn" {
  description = "Fully qualified failover record name."
  value       = aws_route53_record.primary.fqdn
}

output "primary_health_check_id" {
  description = "Route53 health check ID for the primary target."
  value       = aws_route53_health_check.primary.id
}
