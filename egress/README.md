# Egress-Only Internet Gateway

## What is it?

Egress-Only Internet Gateway (EIGW) is an AWS VPC component that allows outbound-only IPv6 internet connectivity. Think of it as NAT Gateway for IPv6, but without address translation.

## Why does it exist?

IPv6 addresses are public by default and globally routable. There's no NAT for IPv6 since it was designed to eliminate address scarcity. But this creates a problem: what if you want instances to reach the internet but not be reachable from it?

That's where EIGW comes in.

## EIGW vs NAT Gateway

| Feature | NAT Gateway | Egress-Only IGW |
|---------|------------|-----------------|
| Protocol | IPv4 only | IPv6 only |
| Function | Translates private IPs | Blocks inbound, allows outbound |
| Address Translation | Yes | No |
| Cost | ~$45/month + data | Free (data charges only) |

## Architecture Scenarios

**Public Subnet with IPv6**
- Instance has public IPv6 address
- Internet Gateway provides full bidirectional access
- Instance is reachable from internet

**Private Subnet with EIGW**  
- Instance has IPv6 address (still public)
- EIGW allows outbound only
- Internet cannot initiate connections to instance

**Dual-Stack Private Instance**
- IPv4 outbound via NAT Gateway (costs money)
- IPv6 outbound via EIGW (free)
- Use IPv6 where possible to save costs

## Common Use Cases

1. Cost optimization - Use EIGW for IPv6 to avoid NAT charges
2. Security - Instances can fetch updates without being exposed
3. Hybrid connectivity - Mix public and private resources as needed

## This Demo Creates

Three instance types to demonstrate the differences:

1. **Bastion in public subnet** - Full IPv4 and IPv6 internet access
2. **Private instance with EIGW** - IPv6 outbound only (no IPv4 without NAT)
3. **Isolated instance** - No internet access at all

## Deployment

Prerequisites:
- AWS CLI configured
- Terraform >= 1.0

Deploy:
```bash
cd egress/terraform
terraform init
terraform plan
terraform apply
```

Test connectivity:
```bash
./test_connectivity.sh
```

Connect via SSM:
```bash
aws ssm start-session --target <instance-id> --region us-east-1
```

Manual testing from instances:
```bash
# On bastion
curl -4 https://api.ipify.org  # Works
curl -6 https://v6.ident.me/    # Works

# On private instance  
curl -4 https://api.ipify.org  # Fails (no NAT)
curl -6 https://v6.ident.me/    # Works (via EIGW)

# On isolated instance
curl -4 https://api.ipify.org  # Fails
curl -6 https://v6.ident.me/    # Fails
```

Cleanup:
```bash
terraform destroy
```

## Cost Comparison

Traditional (IPv4 only):
- NAT Gateway: ~$45/month
- Data processing: $0.045/GB

With EIGW (Dual-stack):
- EIGW: Free
- NAT Gateway: Still needed for IPv4
- Save money by using IPv6 where possible

Pure IPv6 with EIGW:
- EIGW: Free
- Only pay for data transfer

## Security Model

EIGW is stateful:
- Outbound connections: Allowed
- New inbound connections: Blocked  
- Return traffic: Allowed

Combined with security groups and NACLs for defense in depth.

## Best Practices

- Use EIGW for IPv6 private subnets
- Prefer IPv6 to reduce NAT costs
- Combine with VPC endpoints for AWS services
- Test both protocols
- Monitor data transfer costs

## Summary

Egress-Only Internet Gateway provides secure, cost-effective outbound IPv6 connectivity. It blocks inbound traffic while allowing instances to reach the internet, similar to NAT but without translation and without hourly charges.

Use EIGW when:
- Private instances need outbound IPv6 access
- You want to block inbound IPv6
- Cost optimization is important
- Building modern dual-stack architectures

Don't use EIGW for:
- IPv4 traffic (need NAT Gateway)
- Inbound connections (use Internet Gateway)
- Complete isolation (use no gateway)