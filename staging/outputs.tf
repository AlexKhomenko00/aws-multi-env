output "tgw_attachment_id" {
  value = aws_ec2_transit_gateway_vpc_attachment.hub.id
}

output "alb_dns_name" {
  value = aws_lb.this.dns_name
}
