# VPC with dual-stack support
resource "aws_vpc" "main" {
  cidr_block = var.vpc_cidr
  
  assign_generated_ipv6_cidr_block = var.enable_ipv6
  enable_dns_hostnames = true
  enable_dns_support   = true
  
  tags = {
    Name = "${var.environment}-vpc-eigw-demo"
    Type = "Dual-Stack"
  }
}

# Internet Gateway
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
  
  tags = {
    Name = "${var.environment}-igw"
    Type = "Internet-Gateway"
  }
}

# Egress-Only Internet Gateway
resource "aws_egress_only_internet_gateway" "main" {
  count  = var.enable_eigw ? 1 : 0
  vpc_id = aws_vpc.main.id
  
  tags = {
    Name = "${var.environment}-eigw"
    Type = "Egress-Only-IGW"
    Purpose = "IPv6-Outbound-Only"
  }
}

# Public subnets
resource "aws_subnet" "public" {
  count = length(var.availability_zones)
  
  vpc_id            = aws_vpc.main.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, count.index)
  availability_zone = var.availability_zones[count.index]
  
  ipv6_cidr_block = var.enable_ipv6 ? cidrsubnet(aws_vpc.main.ipv6_cidr_block, 8, count.index) : null
  
  map_public_ip_on_launch = true
  
  assign_ipv6_address_on_creation = var.enable_ipv6
  
  tags = {
    Name = "${var.environment}-public-subnet-${count.index + 1}"
    Type = "Public"
    AZ   = var.availability_zones[count.index]
  }
}

# Private subnets with IPv6 egress
resource "aws_subnet" "private_ipv6_egress" {
  count = length(var.availability_zones)
  
  vpc_id            = aws_vpc.main.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, count.index + 10)
  availability_zone = var.availability_zones[count.index]
  
  ipv6_cidr_block = var.enable_ipv6 ? cidrsubnet(aws_vpc.main.ipv6_cidr_block, 8, count.index + 10) : null
  
  map_public_ip_on_launch = false
  
  assign_ipv6_address_on_creation = var.enable_ipv6
  
  tags = {
    Name = "${var.environment}-private-ipv6-egress-${count.index + 1}"
    Type = "Private-IPv6-Egress-Only"
    AZ   = var.availability_zones[count.index]
  }
}

# Isolated subnets
resource "aws_subnet" "private_isolated" {
  count = length(var.availability_zones)
  
  vpc_id            = aws_vpc.main.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, count.index + 20)
  availability_zone = var.availability_zones[count.index]
  
  ipv6_cidr_block = var.enable_ipv6 ? cidrsubnet(aws_vpc.main.ipv6_cidr_block, 8, count.index + 20) : null
  
  map_public_ip_on_launch = false
  
  assign_ipv6_address_on_creation = var.enable_ipv6
  
  tags = {
    Name = "${var.environment}-private-isolated-${count.index + 1}"
    Type = "Private-Isolated"
    AZ   = var.availability_zones[count.index]
  }
}
