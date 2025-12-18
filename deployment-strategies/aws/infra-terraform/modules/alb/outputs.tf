# ALB Module Outputs

output "alb_id" {
  description = "ALB ID"
  value       = aws_lb.main.id
}

output "alb_arn" {
  description = "ALB ARN"
  value       = aws_lb.main.arn
}

output "alb_dns_name" {
  description = "ALB DNS name"
  value       = aws_lb.main.dns_name
}

output "alb_zone_id" {
  description = "ALB zone ID"
  value       = aws_lb.main.zone_id
}

output "https_listener_arn" {
  description = "HTTPS listener ARN (port 443)"
  value       = aws_lb_listener.https.arn
}

output "https_test_listener_arn" {
  description = "HTTPS test listener ARN (port 8443)"
  value       = aws_lb_listener.https_test.arn
}

output "http_listener_arn" {
  description = "HTTP listener ARN (port 80)"
  value       = aws_lb_listener.http.arn
}

