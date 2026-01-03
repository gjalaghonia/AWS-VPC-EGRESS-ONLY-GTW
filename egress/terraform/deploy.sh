#!/bin/bash

# =======================================
# Deployment Script for EIGW Demo
# =======================================

set -e

echo "================================================"
echo "🚀 Deploying Egress-Only Internet Gateway Demo"
echo "================================================"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if AWS CLI is installed
if ! command -v aws &> /dev/null; then
    echo -e "${RED}❌ AWS CLI is not installed. Please install it first.${NC}"
    exit 1
fi

# Check AWS credentials
if ! aws sts get-caller-identity &> /dev/null; then
    echo -e "${RED}❌ AWS credentials not configured. Please configure AWS CLI.${NC}"
    exit 1
fi

echo -e "${GREEN}✓ AWS CLI configured${NC}"

# Initialize Terraform
echo -e "\n${YELLOW}Initializing Terraform...${NC}"
terraform init

# Validate configuration
echo -e "\n${YELLOW}Validating Terraform configuration...${NC}"
terraform validate

# Plan deployment
echo -e "\n${YELLOW}Planning deployment...${NC}"
terraform plan -out=tfplan

# Ask for confirmation
echo -e "\n${YELLOW}Do you want to proceed with the deployment? (yes/no)${NC}"
read -r response
if [[ "$response" != "yes" ]]; then
    echo "Deployment cancelled."
    exit 0
fi

# Apply configuration
echo -e "\n${YELLOW}Applying Terraform configuration...${NC}"
terraform apply tfplan

# Clean up plan file
rm -f tfplan

echo -e "\n${GREEN}================================================${NC}"
echo -e "${GREEN}✓ Deployment Complete!${NC}"
echo -e "${GREEN}================================================${NC}"

echo -e "\n${YELLOW}Next Steps:${NC}"
echo "1. Check the outputs with: terraform output"
echo "2. Connect to instances using SSM Session Manager"
echo "3. Run connectivity tests from the instances"
echo ""
echo -e "${YELLOW}To connect via SSM:${NC}"
terraform output -json ssm_commands | jq -r '.bastion'

echo -e "\n${YELLOW}To destroy resources when done:${NC}"
echo "terraform destroy"
