aws_region           = "ap-south-1"
project_name         = "cloud-native-platform"
environment          = "dev"
vpc_cidr             = "10.0.0.0/16"
availability_zones   = ["ap-south-1a", "ap-south-1b"]
public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
private_subnet_cidrs = ["10.0.11.0/24", "10.0.12.0/24"]
cluster_name         = "cnpe-dev-eks"
kubernetes_version   = "1.36"
node_instance_types  = ["t3.large"]
node_desired_size    = 2
node_min_size        = 2
node_max_size        = 4
single_nat_gateway   = true

# Replace with the CIDR for an approved workstation, VPN, or office exit.
public_access_cidrs = ["0.0.0.0/0"]
