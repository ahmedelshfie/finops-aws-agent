data "aws_route53_zone" "this" {
  name         = var.zone_name
  private_zone = false
}

resource "aws_route53_health_check" "primary" {
  fqdn              = var.primary_target_fqdn
  port              = 443
  type              = "HTTPS"
  resource_path     = var.health_check_path
  request_interval  = 30
  failure_threshold = 3
  tags              = merge(var.tags, { Name = "${var.record_name}-primary" })
}

resource "aws_route53_record" "primary" {
  zone_id = data.aws_route53_zone.this.zone_id
  name    = "${var.record_name}.${trimsuffix(var.zone_name, ".")}"
  type    = "CNAME"
  ttl     = 60

  set_identifier  = "primary"
  records         = [var.primary_target_fqdn]
  health_check_id = aws_route53_health_check.primary.id

  failover_routing_policy {
    type = "PRIMARY"
  }
}

resource "aws_route53_record" "secondary" {
  zone_id = data.aws_route53_zone.this.zone_id
  name    = "${var.record_name}.${trimsuffix(var.zone_name, ".")}"
  type    = "CNAME"
  ttl     = 60

  set_identifier = "secondary"
  records        = [var.secondary_target_fqdn]

  failover_routing_policy {
    type = "SECONDARY"
  }
}
