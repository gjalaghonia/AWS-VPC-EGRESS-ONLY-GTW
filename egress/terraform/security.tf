# Bastion security group
resource "aws_security_group" "bastion" {
  name        = "${var.environment}-bastion-sg"
  description = "Security group for bastion host in public subnet"
  vpc_id      = aws_vpc.main.id
  
  # SSH from anywhere (IPv4)
  ingress {
    description = "SSH from anywhere IPv4"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  # SSH from anywhere (IPv6)
  ingress {
    description      = "SSH from anywhere IPv6"
    from_port        = 22
    to_port          = 22
    protocol         = "tcp"
    ipv6_cidr_blocks = var.enable_ipv6 ? ["::/0"] : null
  }
  
  # Allow all outbound traffic (IPv4)
  egress {
    description = "All outbound IPv4"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  # Allow all outbound traffic (IPv6)
  egress {
    description      = "All outbound IPv6"
    from_port        = 0
    to_port          = 0
    protocol         = "-1"
    ipv6_cidr_blocks = var.enable_ipv6 ? ["::/0"] : null
  }
  
  tags = {
    Name = "${var.environment}-bastion-sg"
    Type = "Bastion"
  }
}

# ---------------------------------------
# Private Instance Security Group (IPv6 Egress-Only)
# ---------------------------------------
resource "aws_security_group" "private_ipv6_egress" {
  name        = "${var.environment}-private-ipv6-egress-sg"
  description = "Security group for instances in private subnet with IPv6 egress-only"
  vpc_id      = aws_vpc.main.id
  
  # SSH from bastion only
  ingress {
    description     = "SSH from bastion"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.bastion.id]
  }
  
  # ICMP ping from VPC (IPv4)
  ingress {
    description = "ICMP from VPC"
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = [var.vpc_cidr]
  }
  
  # ICMPv6 from VPC (IPv6)
  ingress {
    description      = "ICMPv6 from VPC"
    from_port        = -1
    to_port          = -1
    protocol         = "58"
    ipv6_cidr_blocks = var.enable_ipv6 ? [aws_vpc.main.ipv6_cidr_block] : null
  }
  
  # Allow all outbound traffic (IPv4) - won't work without NAT
  egress {
    description = "All outbound IPv4"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  # Allow all outbound traffic (IPv6) - will work through EIGW
  egress {
    description      = "All outbound IPv6 via EIGW"
    from_port        = 0
    to_port          = 0
    protocol         = "-1"
    ipv6_cidr_blocks = var.enable_ipv6 ? ["::/0"] : null
  }
  
  tags = {
    Name = "${var.environment}-private-ipv6-egress-sg"
    Type = "Private-IPv6-Egress"
  }
}

# ---------------------------------------
# Isolated Instance Security Group
# ---------------------------------------
resource "aws_security_group" "isolated" {
  name        = "${var.environment}-isolated-sg"
  description = "Security group for isolated instances with no internet access"
  vpc_id      = aws_vpc.main.id
  
  # SSH from bastion only
  ingress {
    description     = "SSH from bastion"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.bastion.id]
  }
  
  # ICMP ping from VPC (IPv4)
  ingress {
    description = "ICMP from VPC"
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = [var.vpc_cidr]
  }
  
  # ICMPv6 from VPC (IPv6)
  ingress {
    description      = "ICMPv6 from VPC"
    from_port        = -1
    to_port          = -1
    protocol         = "58"
    ipv6_cidr_blocks = var.enable_ipv6 ? [aws_vpc.main.ipv6_cidr_block] : null
  }
  
  # Only allow VPC internal traffic (IPv4)
  egress {
    description = "VPC internal traffic only IPv4"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [var.vpc_cidr]
  }
  
  # Only allow VPC internal traffic (IPv6)
  egress {
    description      = "VPC internal traffic only IPv6"
    from_port        = 0
    to_port          = 0
    protocol         = "-1"
    ipv6_cidr_blocks = var.enable_ipv6 ? [aws_vpc.main.ipv6_cidr_block] : null
  }
  
  tags = {
    Name = "${var.environment}-isolated-sg"
    Type = "Isolated"
  }
}

# =======================================
# Network ACLs (Optional - for demonstration)
# =======================================

# Custom NACL for IPv6 Egress-Only Subnets
resource "aws_network_acl" "ipv6_egress" {
  vpc_id = aws_vpc.main.id
  
  subnet_ids = aws_subnet.private_ipv6_egress[*].id
  
  # Inbound rules
  
  # Allow established connections (IPv6)
  ingress {
    rule_no    = 100
    protocol   = "tcp"
    action     = "allow"
    from_port  = 1024
    to_port    = 65535
    ipv6_cidr_block = "::/0"
  }
  
  # Allow SSH from VPC (IPv6)
  ingress {
    rule_no    = 110
    protocol   = "tcp"
    action     = "allow"
    from_port  = 22
    to_port    = 22
    ipv6_cidr_block = aws_vpc.main.ipv6_cidr_block
  }
  
  # Allow ICMPv6 (protocol 58)
  ingress {
    rule_no    = 120
    protocol   = "58"
    action     = "allow"
    from_port  = 0
    to_port    = 0
    ipv6_cidr_block = "::/0"
  }
  
  # Allow VPC traffic (IPv4)
  ingress {
    rule_no    = 200
    protocol   = "-1"
    action     = "allow"
    from_port  = 0
    to_port    = 0
    cidr_block = var.vpc_cidr
  }
  
  # Outbound rules
  
  # Allow all outbound (IPv6)
  egress {
    rule_no    = 100
    protocol   = "-1"
    action     = "allow"
    from_port  = 0
    to_port    = 0
    ipv6_cidr_block = "::/0"
  }
  
  # Allow all outbound (IPv4)
  egress {
    rule_no    = 200
    protocol   = "-1"
    action     = "allow"
    from_port  = 0
    to_port    = 0
    cidr_block = "0.0.0.0/0"
  }
  
  tags = {
    Name = "${var.environment}-ipv6-egress-nacl"
    Type = "Custom-NACL"
  }
}
