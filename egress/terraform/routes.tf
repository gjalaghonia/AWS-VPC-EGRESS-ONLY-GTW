# Public route table
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  
  tags = {
    Name = "${var.environment}-public-rt"
    Type = "Public"
  }
}

resource "aws_route" "public_ipv4_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.main.id
}

resource "aws_route" "public_ipv6_internet" {
  count = var.enable_ipv6 ? 1 : 0
  
  route_table_id              = aws_route_table.public.id
  destination_ipv6_cidr_block = "::/0"
  gateway_id                  = aws_internet_gateway.main.id
}

resource "aws_route_table_association" "public" {
  count = length(aws_subnet.public)
  
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# Private route table with IPv6 egress
resource "aws_route_table" "private_ipv6_egress" {
  vpc_id = aws_vpc.main.id
  
  tags = {
    Name = "${var.environment}-private-ipv6-egress-rt"
    Type = "Private-IPv6-Egress"
  }
}

resource "aws_route" "private_ipv6_egress" {
  count = var.enable_eigw ? 1 : 0
  
  route_table_id              = aws_route_table.private_ipv6_egress.id
  destination_ipv6_cidr_block = "::/0"
  egress_only_gateway_id      = aws_egress_only_internet_gateway.main[0].id
}

resource "aws_route_table_association" "private_ipv6_egress" {
  count = length(aws_subnet.private_ipv6_egress)
  
  subnet_id      = aws_subnet.private_ipv6_egress[count.index].id
  route_table_id = aws_route_table.private_ipv6_egress.id
}

# Isolated route table
resource "aws_route_table" "isolated" {
  vpc_id = aws_vpc.main.id
  
  tags = {
    Name = "${var.environment}-isolated-rt"
    Type = "Isolated"
  }
}

resource "aws_route_table_association" "isolated" {
  count = length(aws_subnet.private_isolated)
  
  subnet_id      = aws_subnet.private_isolated[count.index].id
  route_table_id = aws_route_table.isolated.id
}
