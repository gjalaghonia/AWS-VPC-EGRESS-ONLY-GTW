# Manual Testing Guide

## Deployed Resources

VPC: `vpc-04d2b187242ede337`
IPv4 CIDR: `10.0.0.0/16`
IPv6 CIDR: `2600:1f10:4cb8:3600::/56`
Egress-Only IGW: `eigw-0ed89a10de5d3b85b`

### Instances

Bastion (Public):
- ID: `i-0a941f83904ad755a`
- Public IPv4: `xxxxx`
- Public IPv6: `2600:1f10:4cb8:3600:5614:ee88:3ec9:63ad`

Private with EIGW:
- ID: `i-04805f0a3e40a051a`
- Private IPv4: `10.0.10.110`
- IPv6: `2600:1f10:4cb8:360a:557a:9fd:d39f:8cdc`

Isolated:
- ID: `i-03270be1239ccb44f`
- Private IPv4: `10.0.20.37`
- IPv6: `2600:1f10:4cb8:3614:62f8:169f:8c88:ba95`

## Testing Steps

### Connect to Bastion

```bash
ssh -i demo-eigw-demo-key.pem ec2-user@xxxx
```

### Test Bastion Connectivity

```bash
# IPv4 should work
curl -4 https://api.ipify.org

# IPv6 should work
curl -6 https://v6.ident.me/
```

### Test Private Instance

From bastion:
```bash
ssh ec2-user@10.0.10.110

# IPv4 should fail (no NAT)
curl -4 --max-time 5 https://api.ipify.org

# IPv6 should work via EIGW
curl -6 --max-time 5 https://v6.ident.me/
```

### Test Inbound Blocking

From external host:
```bash
# Should timeout (EIGW blocks inbound)
curl -6 --max-time 5 http://[2600:1f10:4cb8:360a:557a:9fd:d39f:8cdc]

# Bastion should be reachable
curl -6 --max-time 5 http://[2600:1f10:4cb8:3600:5614:ee88:3ec9:63ad]
```

### Test Isolated Instance

From bastion:
```bash
ssh ec2-user@10.0.20.37

# Both should fail
curl -4 --max-time 5 https://api.ipify.org
curl -6 --max-time 5 https://v6.ident.me/
```

## Route Tables

Public: `rtb-0f489f07a3856ff11`
- 0.0.0.0/0 → Internet Gateway
- ::/0 → Internet Gateway

Private IPv6 Egress: `rtb-0c187cc6eaf1739e3`  
- IPv4: Local only (no NAT)
- ::/0 → Egress-Only Internet Gateway

Isolated: `rtb-0a1bb722630acb4d0`
- Local VPC routes only

## What This Proves

1. EIGW works for IPv6 outbound
2. EIGW blocks inbound IPv6
3. No IPv4 without NAT
4. EIGW is free vs NAT at ~$45/month

## Alternative IPv6 Endpoints

If v6.ident.me doesn't work:
```bash
curl -6 https://ipv6.icanhazip.com/
curl -6 https://api6.ipify.org/
curl -6 https://v6.ipv6-test.com/api/myip.php
```

## Cleanup

```bash
terraform destroy
```