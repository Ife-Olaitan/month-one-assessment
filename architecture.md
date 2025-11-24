# TechCorp AWS Infrastructure Architecture

## Visual Architecture Diagram

![TechCorp AWS Infrastructure Architecture](architecture-diagram.png)

The diagram above illustrates the complete AWS infrastructure with color-coded traffic flows:
- **Blue arrows**: Inbound web traffic (Users → Internet → IGW → ALB → Web Servers)
- **Red arrows**: Outbound internet traffic from AZ-1 private instances (Web Server 1 & DB Server → NAT GW 1 → IGW)
- **Green arrows**: Outbound internet traffic from AZ-2 private instances (Web Server 2 → NAT GW 2 → IGW)
- **Green dashed lines**: Internal application traffic (Web Servers → Database Server)

## Traffic Flow Diagrams

### 1. User Web Traffic Flow
```
Internet User
    ↓
Internet Gateway
    ↓
Application Load Balancer (Public Subnets)
    ↓
Web Server 1 or 2 (Private Subnets)
    ↓ (if needed)
Database Server (Private Subnet)
```

### 2. SSH Access Flow
```
Your Computer
    ↓ (SSH with keypair)
Bastion Host (Public Subnet)
    ↓ (SSH with username/password: webadmin or dbadmin)
Web Server / DB Server (Private Subnets)
```

**User Credentials:**
- **Bastion Host**: SSH keypair only (ec2-user)
- **Web Servers**: `webadmin` / `webpassword`
- **Database Server**: `dbadmin` / `dbpassword`

### 3. Outbound Internet Flow (from Private Instances)
```
Web/DB Server (Private Subnet)
    ↓
NAT Gateway (Public Subnet in same AZ)
    ↓
Internet Gateway
    ↓
Internet (for yum updates, package downloads)
```

## Security Group Rules

### Bastion Security Group
```
INGRESS:
- Port 22 (SSH) from YOUR_IP/32

EGRESS:
- All traffic to 0.0.0.0/0
```

### Application Load Balancer Security Group
```
INGRESS:
- Port 80 (HTTP) from 0.0.0.0/0
- Port 443 (HTTPS) from 0.0.0.0/0

EGRESS:
- All traffic to 0.0.0.0/0
```

### Web Server Security Group
```
INGRESS:
- Port 80 (HTTP) from ALB Security Group
- Port 22 (SSH) from Bastion Security Group

EGRESS:
- All traffic to 0.0.0.0/0
```

### Database Security Group
```
INGRESS:
- Port 5432 (PostgreSQL) from Web Server Security Group
- Port 22 (SSH) from Bastion Security Group

EGRESS:
- All traffic to 0.0.0.0/0
```

## Component Details

### VPC Configuration
- **CIDR**: 10.0.0.0/16
- **DNS Hostnames**: Enabled
- **DNS Support**: Enabled

### Subnets
| Type    | Name                | CIDR         | AZ   | Purpose                          |
|---------|---------------------|--------------|------|----------------------------------|
| Public  | public-subnet-1     | 10.0.1.0/24  | AZ-1 | Bastion, NAT GW 1, ALB           |
| Public  | public-subnet-2     | 10.0.2.0/24  | AZ-2 | NAT GW 2, ALB                    |
| Private | private-subnet-1    | 10.0.3.0/24  | AZ-1 | Web Server 1, DB Server          |
| Private | private-subnet-2    | 10.0.4.0/24  | AZ-2 | Web Server 2                     |

### Route Tables

**Public Route Table:**
```
Destination         Target
10.0.0.0/16         local
0.0.0.0/0           igw-xxxxx
```

**Private Route Table 1 (for private-subnet-1):**
```
Destination         Target
10.0.0.0/16         local
0.0.0.0/0           nat-gateway-1
```

**Private Route Table 2 (for private-subnet-2):**
```
Destination         Target
10.0.0.0/16         local
0.0.0.0/0           nat-gateway-2
```

### EC2 Instances

| Instance        | Type     | Subnet             | Private IP  | Public Access        | Role                |
|-----------------|----------|--------------------| ------------|----------------------|---------------------|
| Bastion Host    | t3.micro | public-subnet-1    | 10.0.1.x    | EIP (static)         | SSH Jump Server     |
| Web Server 1    | t3.micro | private-subnet-1   | 10.0.3.x    | via NAT GW 1         | Apache Web Server   |
| Web Server 2    | t3.micro | private-subnet-2   | 10.0.4.x    | via NAT GW 2         | Apache Web Server   |
| DB Server       | t3.small | private-subnet-1   | 10.0.3.x    | via NAT GW 1         | PostgreSQL Database |

### Load Balancer Configuration

**Application Load Balancer:**
- **Type**: Application
- **Scheme**: Internet-facing
- **Subnets**: public-subnet-1, public-subnet-2
- **Listener**: HTTP:80
- **Target Group**: web-servers-tg
  - **Health Check**: HTTP:80 / (every 30s)
  - **Healthy Threshold**: 2
  - **Unhealthy Threshold**: 2

## Deployment Flow

### Initial Deployment (terraform apply)
```
1. Create VPC
   ↓
2. Create Internet Gateway
   ↓
3. Create Public & Private Subnets
   ↓
4. Create Route Tables and Associations
   ↓
5. Create Elastic IPs for NAT Gateways
   ↓
6. Create NAT Gateways (depends_on IGW)
   ↓
7. Create Security Groups
   ↓
8. Create Bastion Host (public subnet)
   ↓
9. Attach Elastic IP to Bastion
   ↓
10. Create EC2 Instances in Private Subnets (depends_on NAT GW)
    - Wait for NAT Gateway to be ready ✓
    - Run user_data scripts with retry logic ✓
   ↓
11. Create Application Load Balancer
   ↓
12. Create Target Group
   ↓
13. Register Web Servers to Target Group
   ↓
14. Create ALB Listener
```

### User Data Script Execution Flow
```
EC2 Instance Boots
    ↓
Cloud-init starts
    ↓
Wait for internet connectivity (retry loop)
    ↓ (NAT Gateway ready)
yum update -y (package updates)
    ↓
Install application (httpd/postgresql)
    ↓
Configure application
    ↓
Start and enable services
    ↓
Create users and configure SSH
    ↓
Instance Ready ✓
```

## High Availability Features

1. **Multi-AZ Deployment**: Resources spread across 2 Availability Zones
2. **Redundant NAT Gateways**: One per AZ for fault tolerance
3. **Application Load Balancer**: Distributes traffic across both web servers
4. **Health Checks**: ALB continuously monitors web server health
5. **Auto-recovery**: Unhealthy instances automatically removed from rotation

## Useful Commands

### SSH Access
```bash
# SSH to bastion
terraform output bastion_public_ip
ssh -i /path/to/your-key.pem ec2-user@<bastion-eip>

# From bastion, SSH to web server with password
ssh webadmin@<web-server-private-ip>
# Password: webpassword

# SSH to database server with password
ssh dbadmin@<db-server-private-ip>
# Password: dbpassword
```

### Testing
```bash
# Test ALB
terraform output alb_dns_name
curl http://<alb-dns-name>

# Test PostgreSQL from web server (after installing postgresql client)
psql -h <db-server-private-ip> -U techcorp_user -d techcorp_db
# Password: userpassword

# Check NAT Gateway connectivity from private instance
curl -I https://www.google.com
# Or check your public IP (should be NAT Gateway's EIP)
curl ifconfig.me
```

### Terraform Operations
```bash
# Deploy infrastructure
terraform init
terraform plan
terraform apply

# View outputs
terraform output
terraform output -json

# Destroy infrastructure
terraform destroy
```