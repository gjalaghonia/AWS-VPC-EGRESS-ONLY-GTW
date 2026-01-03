# Visual Guide: Egress-Only Internet Gateway

## Gateway Comparison

```
INTERNET GATEWAY (IGW)
- Protocol: IPv4 & IPv6
- Direction: Bidirectional
- Cost: Free
- Use: Public subnets

EGRESS-ONLY INTERNET GATEWAY (EIGW)
- Protocol: IPv6 only
- Direction: Outbound only
- Cost: Free  
- Use: Private subnets needing IPv6 outbound

NAT GATEWAY
- Protocol: IPv4 only
- Direction: Outbound only (via translation)
- Cost: ~$45/month + data
- Use: Private subnets needing IPv4 outbound
```

## Architecture Overview

```
                    INTERNET
                       |
            ┌──────────┴──────────┐
            |                     |
    Internet Gateway      Egress-Only IGW
            |                     |
    ┌───────┴───────────────────┴────────┐
    |              VPC                    |
    |                                     |
    | Public Subnet    Private Subnet     |
    | - Bastion        - App Server       |
    | IPv4: Yes        IPv4: No           |
    | IPv6: Yes        IPv6: Outbound     |
    |                                     |
    |         Isolated Subnet             |
    |         - Database                  |
    |         IPv4: No                    |
    |         IPv6: No                    |
    └─────────────────────────────────────┘
```

## Traffic Flow

Public Instance with IPv6:
- Instance → IGW → Internet (Allowed)
- Internet → IGW → Instance (Allowed)

Private Instance with EIGW:
- Instance → EIGW → Internet (Allowed)
- Internet → EIGW → Instance (Blocked)
- Return traffic is allowed (stateful)

Private Instance without NAT:
- Instance → Internet (No route for IPv4)

## Route Tables

Public Subnet:
```
10.0.0.0/16    → local
0.0.0.0/0      → igw-xxxxx
::/0           → igw-xxxxx
```

Private with EIGW:
```
10.0.0.0/16    → local
::/0           → eigw-xxxxx
```

Isolated:
```
10.0.0.0/16    → local
```

## Real-World Scenarios

Traditional Setup:
- Public: Web Server → IGW → Internet
- Private: App Server → NAT ($45/mo) → IGW → Internet
- Database: No internet

Modern Dual-Stack:
- Public: Web Server → IGW → Internet (IPv4 & IPv6)
- Private: App Server → EIGW → Internet (IPv6 free)
- Private: App Server → NAT → Internet (IPv4 when needed)
- Database: No internet

Cost savings: Use IPv6 with EIGW where possible to reduce NAT usage.

## Decision Tree

```
Does instance need internet?
├─ No → Isolated subnet
└─ Yes → Should it be reachable from internet?
    ├─ Yes → Public subnet + IGW
    └─ No → Need which protocol?
        ├─ IPv4 only → NAT Gateway
        ├─ IPv6 only → EIGW
        └─ Both → NAT + EIGW
```

## Testing Script

```bash
#!/bin/bash
echo "Connectivity Test"

# IPv4
echo -n "IPv4: "
if curl -4 -s --max-time 2 ifconfig.me/ip 2>/dev/null; then
    echo "Connected"
else
    echo "No connection"
fi

# IPv6  
echo -n "IPv6: "
if curl -6 -s --max-time 2 ifconfig.co 2>/dev/null; then
    echo "Connected"
else
    echo "No connection"
fi
```

## Key Points

- EIGW is like NAT for IPv6 but without translation
- Free alternative to NAT Gateway for IPv6
- Blocks unwanted inbound by default
- Stateful - return traffic allowed
- Use both EIGW and NAT for complete dual-stack private subnets