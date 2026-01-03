# =======================================
# Outputs
# =======================================

# VPC Information
output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "vpc_ipv4_cidr" {
  description = "IPv4 CIDR block of the VPC"
  value       = aws_vpc.main.cidr_block
}

output "vpc_ipv6_cidr" {
  description = "IPv6 CIDR block of the VPC"
  value       = var.enable_ipv6 ? aws_vpc.main.ipv6_cidr_block : "IPv6 not enabled"
}

# Gateway Information
output "internet_gateway_id" {
  description = "ID of the Internet Gateway"
  value       = aws_internet_gateway.main.id
}

output "egress_only_gateway_id" {
  description = "ID of the Egress-Only Internet Gateway"
  value       = var.enable_eigw ? aws_egress_only_internet_gateway.main[0].id : "EIGW not enabled"
}

# Instance Information
output "bastion_instance_id" {
  description = "Instance ID of the bastion host"
  value       = aws_instance.bastion.id
}

output "private_ipv6_egress_instance_id" {
  description = "Instance ID of the private IPv6 egress instance"
  value       = aws_instance.private_ipv6_egress.id
}

output "isolated_instance_id" {
  description = "Instance ID of the isolated instance"
  value       = aws_instance.isolated.id
}

output "bastion_public_ip" {
  description = "Public IPv4 address of the bastion host"
  value       = aws_instance.bastion.public_ip
}

output "bastion_public_ipv6" {
  description = "Public IPv6 address of the bastion host"
  value       = var.enable_ipv6 && length(aws_instance.bastion.ipv6_addresses) > 0 ? aws_instance.bastion.ipv6_addresses[0] : "IPv6 not assigned"
}

output "bastion_private_ip" {
  description = "Private IPv4 address of the bastion host"
  value       = aws_instance.bastion.private_ip
}

output "private_ipv6_egress_instance_ip" {
  description = "Private IPv4 address of the IPv6 egress-only instance"
  value       = aws_instance.private_ipv6_egress.private_ip
}

output "private_ipv6_egress_instance_ipv6" {
  description = "IPv6 address of the IPv6 egress-only instance"
  value       = var.enable_ipv6 && length(aws_instance.private_ipv6_egress.ipv6_addresses) > 0 ? aws_instance.private_ipv6_egress.ipv6_addresses[0] : "IPv6 not assigned"
}

output "isolated_instance_ip" {
  description = "Private IPv4 address of the isolated instance"
  value       = aws_instance.isolated.private_ip
}

output "isolated_instance_ipv6" {
  description = "IPv6 address of the isolated instance"
  value       = var.enable_ipv6 && length(aws_instance.isolated.ipv6_addresses) > 0 ? aws_instance.isolated.ipv6_addresses[0] : "IPv6 not assigned"
}

# Connection Commands
output "ssh_key_location" {
  description = "Location of the generated SSH private key (if using SSH)"
  value       = var.key_name == "" ? "${path.module}/${var.environment}-eigw-demo-key.pem" : "Using existing key: ${var.key_name}"
}

output "ssm_commands" {
  description = "SSM Session Manager commands to connect to instances (recommended)"
  value = {
    note = "Use SSM Session Manager for secure, keyless access"
    
    bastion = "aws ssm start-session --target ${aws_instance.bastion.id} --region ${var.aws_region}"
    
    private_ipv6_egress = "aws ssm start-session --target ${aws_instance.private_ipv6_egress.id} --region ${var.aws_region}"
    
    isolated = "aws ssm start-session --target ${aws_instance.isolated.id} --region ${var.aws_region}"
    
    requirements = "Ensure AWS CLI is configured with proper credentials and Session Manager plugin is installed"
  }
}

output "ssh_commands" {
  description = "SSH commands to connect to instances (alternative method)"
  value = {
    bastion = "ssh -i ${var.key_name == "" ? "${var.environment}-eigw-demo-key.pem" : "YOUR_KEY.pem"} ec2-user@${aws_instance.bastion.public_ip}"
    
    private_ipv6_egress_from_bastion = "ssh -i ${var.key_name == "" ? "${var.environment}-eigw-demo-key.pem" : "YOUR_KEY.pem"} -J ec2-user@${aws_instance.bastion.public_ip} ec2-user@${aws_instance.private_ipv6_egress.private_ip}"
    
    isolated_from_bastion = "ssh -i ${var.key_name == "" ? "${var.environment}-eigw-demo-key.pem" : "YOUR_KEY.pem"} -J ec2-user@${aws_instance.bastion.public_ip} ec2-user@${aws_instance.isolated.private_ip}"
  }
}

# Testing Commands
output "test_commands" {
  description = "Commands to test connectivity"
  value = {
    note = "Run these commands after SSHing into the instances"
    
    test_from_bastion = {
      ipv4 = "curl -4 https://ifconfig.me/ip"
      ipv6 = "curl -6 https://ifconfig.co"
    }
    
    test_from_private = {
      description = "SSH to private instance first, then run:"
      script = "./test-connectivity.sh"
    }
    
    test_inbound_block = {
      description = "From external host, this should fail for private instance:"
      command = "curl -6 http://[${var.enable_ipv6 && length(aws_instance.private_ipv6_egress.ipv6_addresses) > 0 ? aws_instance.private_ipv6_egress.ipv6_addresses[0] : "IPv6_ADDRESS"}]"
    }
  }
}

# Route Table Summaries
output "route_tables" {
  description = "Summary of route tables and their routes"
  value = {
    public = {
      id = aws_route_table.public.id
      routes = [
        "0.0.0.0/0 → Internet Gateway",
        var.enable_ipv6 ? "::/0 → Internet Gateway" : null
      ]
    }
    private_ipv6_egress = {
      id = aws_route_table.private_ipv6_egress.id
      routes = [
        "Local VPC routes only for IPv4",
        var.enable_eigw ? "::/0 → Egress-Only Internet Gateway" : null
      ]
    }
    isolated = {
      id = aws_route_table.isolated.id
      routes = ["Local VPC routes only"]
    }
  }
}
