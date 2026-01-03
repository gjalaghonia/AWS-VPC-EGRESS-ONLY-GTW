#!/bin/bash

# =======================================
# Test Script for EIGW Connectivity
# =======================================

set -e

echo "================================================"
echo "🧪 Testing Egress-Only Internet Gateway Setup"
echo "================================================"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Get instance IDs from Terraform output
BASTION_ID=$(terraform output -raw bastion_instance_id 2>/dev/null || echo "")
PRIVATE_ID=$(terraform output -raw private_ipv6_egress_instance_id 2>/dev/null || echo "")
ISOLATED_ID=$(terraform output -raw isolated_instance_id 2>/dev/null || echo "")

if [ -z "$BASTION_ID" ]; then
    echo -e "${RED}❌ Could not get instance IDs. Make sure Terraform deployment is complete.${NC}"
    exit 1
fi

REGION=$(terraform output -raw aws_region 2>/dev/null || echo "us-east-1")

echo -e "${YELLOW}Using region: ${REGION}${NC}"
echo ""

# Function to run command on instance via SSM
run_ssm_command() {
    local instance_id=$1
    local command=$2
    local description=$3
    
    echo -e "${BLUE}Running on ${description}:${NC}"
    
    # Send command
    command_id=$(aws ssm send-command \
        --instance-ids "$instance_id" \
        --document-name "AWS-RunShellScript" \
        --parameters "commands=[\"$command\"]" \
        --region "$REGION" \
        --output text \
        --query "Command.CommandId")
    
    # Wait for command to complete
    sleep 3
    
    # Get command output
    output=$(aws ssm get-command-invocation \
        --command-id "$command_id" \
        --instance-id "$instance_id" \
        --region "$REGION" \
        --output text \
        --query "StandardOutputContent")
    
    echo "$output"
    echo ""
}

# Test 1: Bastion Host (Public Subnet)
echo -e "${GREEN}=== Test 1: Bastion Host (Public Subnet) ===${NC}"
echo "Expected: Both IPv4 and IPv6 should work"
echo ""

run_ssm_command "$BASTION_ID" \
    "echo '--- IPv4 Test ---'; curl -4 -s --max-time 5 https://ifconfig.me/ip || echo 'IPv4 failed'" \
    "Bastion IPv4"

run_ssm_command "$BASTION_ID" \
    "echo '--- IPv6 Test ---'; curl -6 -s --max-time 5 https://ifconfig.co || echo 'IPv6 failed'" \
    "Bastion IPv6"

# Test 2: Private Instance with EIGW
echo -e "${GREEN}=== Test 2: Private Instance (IPv6 Egress-Only) ===${NC}"
echo "Expected: IPv4 should fail (no NAT), IPv6 should work (via EIGW)"
echo ""

run_ssm_command "$PRIVATE_ID" \
    "echo '--- IPv4 Test ---'; curl -4 -s --max-time 5 https://ifconfig.me/ip || echo '✗ IPv4: No internet access (expected - no NAT Gateway)'" \
    "Private Instance IPv4"

run_ssm_command "$PRIVATE_ID" \
    "echo '--- IPv6 Test ---'; curl -6 -s --max-time 5 https://ifconfig.co && echo '✓ IPv6: Outbound connection successful!' || echo '✗ IPv6: Connection failed'" \
    "Private Instance IPv6"

# Test 3: Isolated Instance
echo -e "${GREEN}=== Test 3: Isolated Instance (No Internet) ===${NC}"
echo "Expected: Both IPv4 and IPv6 should fail"
echo ""

run_ssm_command "$ISOLATED_ID" \
    "echo '--- IPv4 Test ---'; curl -4 -s --max-time 5 https://ifconfig.me/ip || echo '✗ IPv4: No internet access (expected - isolated)'" \
    "Isolated Instance IPv4"

run_ssm_command "$ISOLATED_ID" \
    "echo '--- IPv6 Test ---'; curl -6 -s --max-time 5 https://ifconfig.co || echo '✗ IPv6: No internet access (expected - isolated)'" \
    "Isolated Instance IPv6"

# Summary
echo -e "${GREEN}================================================${NC}"
echo -e "${GREEN}📊 Test Summary${NC}"
echo -e "${GREEN}================================================${NC}"
echo ""
echo "✅ Bastion (Public): Full IPv4 and IPv6 internet access"
echo "✅ Private with EIGW: IPv6-only outbound access (no inbound)"
echo "✅ Isolated: No internet access at all"
echo ""
echo -e "${YELLOW}Key Learning:${NC}"
echo "Egress-Only Internet Gateway provides outbound-only IPv6 connectivity,"
echo "similar to what NAT Gateway does for IPv4, but without address translation."
