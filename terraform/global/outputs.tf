output "failover_fqdn" {
  description = "Route 53 failover record FQDN."
  value       = module.route53_failover.fqdn
}

output "primary_health_check_id" {
  description = "Route 53 health check ID monitoring the primary endpoint."
  value       = module.route53_failover.primary_health_check_id
}
