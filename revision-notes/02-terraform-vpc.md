# 02 — VPC and subnet design revision guide

## Objective
Build a two-AZ VPC suitable for private EKS worker nodes and public-facing load balancers.

## CIDR plan
- VPC: `10.0.0.0/16`
- Public: `10.0.1.0/24`, `10.0.2.0/24`
- Private: `10.0.11.0/24`, `10.0.12.0/24`

## Traffic model
Internet -> Internet Gateway -> public subnet resources.
Private nodes -> NAT Gateway -> Internet Gateway for outbound internet.
Unsolicited inbound Internet traffic is not routed directly to private nodes.

## Resources
VPC, Internet Gateway, public/private subnets, Elastic IP, NAT Gateway, route tables, route table associations.

## Trade-off
One NAT Gateway reduces cost but creates a single-AZ egress dependency. Production HA commonly uses a NAT Gateway per AZ. NAT Gateways and public IPv4 addresses incur charges.

## Recreate
Draw the CIDR map, create the VPC, attach IGW, create two subnet tiers, create NAT, create route tables, associate routes, and export subnet IDs.

## Validate
```bash
aws ec2 describe-vpcs
aws ec2 describe-subnets
aws ec2 describe-route-tables
aws ec2 describe-nat-gateways
```

## Questions
- Why do EKS worker nodes usually live in private subnets?
- What is the difference between IGW and NAT Gateway?
- Why does a route table association matter?
- Why tag subnets for Kubernetes load balancer discovery?
