# =======================================
# Data Sources
# =======================================

# Get the latest Amazon Linux 2023 AMI
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]
  
  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }
  
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
  
  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}

# =======================================
# Key Pair
# =======================================

# Generate a new key pair if none provided
resource "tls_private_key" "main" {
  count     = var.key_name == "" ? 1 : 0
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "generated" {
  count      = var.key_name == "" ? 1 : 0
  key_name   = "${var.environment}-eigw-demo-key"
  public_key = tls_private_key.main[0].public_key_openssh
  
  tags = {
    Name = "${var.environment}-eigw-demo-key"
  }
}

# Save private key locally
resource "local_file" "private_key" {
  count           = var.key_name == "" ? 1 : 0
  content         = tls_private_key.main[0].private_key_pem
  filename        = "${path.module}/${var.environment}-eigw-demo-key.pem"
  file_permission = "0400"
}

# =======================================
# EC2 Instances
# =======================================

# ---------------------------------------
# Bastion Host (Public Subnet)
# ---------------------------------------
resource "aws_instance" "bastion" {
  ami           = data.aws_ami.amazon_linux_2023.id
  instance_type = var.instance_type
  subnet_id     = aws_subnet.public[0].id
  key_name      = var.key_name != "" ? var.key_name : aws_key_pair.generated[0].key_name
  
  vpc_security_group_ids = [aws_security_group.bastion.id]
  iam_instance_profile   = aws_iam_instance_profile.ssm_profile.name
  
  # Enable IPv6
  ipv6_address_count = var.enable_ipv6 ? 1 : 0
  
  user_data = <<-EOF
    #!/bin/bash
    # Update system
    yum update -y
    
    # Install useful tools
    yum install -y htop tmux git curl wget nc telnet
    
    # Install IPv6 tools
    yum install -y iputils nmap-ncat
    
    # Configure IPv6
    if [ "${var.enable_ipv6}" = "true" ]; then
      echo "IPv6 is enabled on this instance"
      # Display IPv6 configuration
      ip -6 addr show
    fi
    
    # Create test scripts
    cat > /home/ec2-user/test-ipv4.sh << 'SCRIPT'
    #!/bin/bash
    echo "Testing IPv4 connectivity..."
    curl -4 -s https://ifconfig.me/ip || echo "IPv4 connection failed"
    SCRIPT
    
    cat > /home/ec2-user/test-ipv6.sh << 'SCRIPT'
    #!/bin/bash
    echo "Testing IPv6 connectivity..."
    curl -6 -s https://ifconfig.co || echo "IPv6 connection failed"
    SCRIPT
    
    chmod +x /home/ec2-user/*.sh
    chown ec2-user:ec2-user /home/ec2-user/*.sh
  EOF
  
  tags = {
    Name = "${var.environment}-bastion"
    Type = "Bastion"
    Subnet = "Public"
  }
}

# ---------------------------------------
# Private Instance with IPv6 Egress-Only
# ---------------------------------------
resource "aws_instance" "private_ipv6_egress" {
  ami           = data.aws_ami.amazon_linux_2023.id
  instance_type = var.instance_type
  subnet_id     = aws_subnet.private_ipv6_egress[0].id
  key_name      = var.key_name != "" ? var.key_name : aws_key_pair.generated[0].key_name
  
  vpc_security_group_ids = [aws_security_group.private_ipv6_egress.id]
  iam_instance_profile   = aws_iam_instance_profile.ssm_profile.name
  
  # Enable IPv6
  ipv6_address_count = var.enable_ipv6 ? 1 : 0
  
  user_data = <<-EOF
    #!/bin/bash
    # Update system
    yum update -y
    
    # Install useful tools
    yum install -y htop tmux git curl wget nc telnet
    
    # Install IPv6 tools
    yum install -y iputils nmap-ncat
    
    # Configure IPv6
    if [ "${var.enable_ipv6}" = "true" ]; then
      echo "IPv6 is enabled with Egress-Only access"
      ip -6 addr show
    fi
    
    # Create connectivity test scripts
    cat > /home/ec2-user/test-connectivity.sh << 'SCRIPT'
    #!/bin/bash
    echo "================================"
    echo "Testing Connectivity"
    echo "================================"
    
    echo -e "\n--- IPv4 Test ---"
    echo "Attempting IPv4 connection (should fail without NAT):"
    timeout 5 curl -4 -s https://ifconfig.me/ip || echo "✗ IPv4: No internet access (expected - no NAT Gateway)"
    
    echo -e "\n--- IPv6 Test ---"
    echo "Attempting IPv6 connection (should work via EIGW):"
    IPV6_RESULT=$(timeout 5 curl -6 -s https://ifconfig.co)
    if [ -n "$IPV6_RESULT" ]; then
      echo "✓ IPv6: Outbound connection successful!"
      echo "  My IPv6 address: $IPV6_RESULT"
    else
      echo "✗ IPv6: Connection failed"
    fi
    
    echo -e "\n--- Testing if we can be reached from internet ---"
    echo "This test would need to be run from outside to confirm"
    echo "Instance should NOT be reachable from internet on IPv6"
    SCRIPT
    
    chmod +x /home/ec2-user/*.sh
    chown ec2-user:ec2-user /home/ec2-user/*.sh
  EOF
  
  tags = {
    Name = "${var.environment}-private-ipv6-egress"
    Type = "Private-Instance"
    Subnet = "Private-IPv6-Egress"
  }
}

# ---------------------------------------
# Isolated Instance (No Internet Access)
# ---------------------------------------
resource "aws_instance" "isolated" {
  ami           = data.aws_ami.amazon_linux_2023.id
  instance_type = var.instance_type
  subnet_id     = aws_subnet.private_isolated[0].id
  key_name      = var.key_name != "" ? var.key_name : aws_key_pair.generated[0].key_name
  
  vpc_security_group_ids = [aws_security_group.isolated.id]
  iam_instance_profile   = aws_iam_instance_profile.ssm_profile.name
  
  # Enable IPv6
  ipv6_address_count = var.enable_ipv6 ? 1 : 0
  
  user_data = <<-EOF
    #!/bin/bash
    # Note: System updates won't work without internet access
    
    # Install tools (if available in cache)
    yum install -y htop tmux nc telnet 2>/dev/null || true
    
    # Create connectivity test script
    cat > /home/ec2-user/test-connectivity.sh << 'SCRIPT'
    #!/bin/bash
    echo "================================"
    echo "Testing Connectivity (Isolated)"
    echo "================================"
    
    echo -e "\n--- IPv4 Test ---"
    timeout 5 curl -4 -s https://ifconfig.me/ip || echo "✗ IPv4: No internet access (expected - isolated subnet)"
    
    echo -e "\n--- IPv6 Test ---"
    timeout 5 curl -6 -s https://ifconfig.co || echo "✗ IPv6: No internet access (expected - isolated subnet)"
    
    echo -e "\n--- VPC Internal Test ---"
    echo "Pinging bastion (should work):"
    ping -c 3 ${aws_instance.bastion.private_ip} || echo "Failed to ping bastion"
    SCRIPT
    
    chmod +x /home/ec2-user/*.sh
    chown ec2-user:ec2-user /home/ec2-user/*.sh
  EOF
  
  tags = {
    Name = "${var.environment}-isolated"
    Type = "Isolated-Instance"
    Subnet = "Private-Isolated"
  }
}
