# TechCorp AWS Infrastructure

A production-ready, highly available AWS infrastructure deployed with Terraform, featuring a multi-AZ VPC, load-balanced web servers, PostgreSQL database, and secure bastion host access.

## Architecture Overview

This infrastructure includes:
- **VPC** with public and private subnets across 2 Availability Zones
- **Bastion Host** for secure SSH access
- **Application Load Balancer** distributing traffic to web servers
- **2 Web Servers** running Apache (httpd) in private subnets
- **PostgreSQL Database** server in private subnet
- **NAT Gateways** for outbound internet access from private instances

For detailed architecture documentation and diagrams, see [architecture.md](./architecture.md)

## Prerequisites

Before deploying this infrastructure, ensure you have:

### 1. AWS Account & Credentials
- Active AWS account with appropriate permissions
- AWS CLI configured with credentials
  ```bash
  aws configure
  ```
- Verify access:
  ```bash
  aws sts get-caller-identity
  ```

### 2. Terraform Installation
- Terraform v1.0 or later
- Install from: https://www.terraform.io/downloads
- Verify installation:
  ```bash
  terraform version
  ```

### 3. SSH Key Pair
- Create an EC2 key pair in your target AWS region
  ```bash
  aws ec2 create-key-pair \
    --key-name your-keypair-name \
    --query 'KeyMaterial' \
    --output text > ~/.ssh/your-keypair-name.pem

  chmod 400 ~/.ssh/your-keypair-name.pem
  ```

### 4. Your Public IP Address
- Find your public IP for SSH access:
  ```bash
  curl ifconfig.me
  ```

## Deployment Steps

### Step 1: Clone the Repository
```bash
git clone <repository-url>
cd month-one-assessment
```

### Step 2: Configure Variables
1. Copy the example variables file:
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

2. Edit `terraform.tfvars` with your values:
   ```bash
   # General
   aws_region = "eu-west-2"           # Your AWS region
   name       = "techcorp"             # Project name prefix

   # VPC
   vpc_cidr             = "10.0.0.0/16"
   public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
   private_subnet_cidrs = ["10.0.3.0/24", "10.0.4.0/24"]

   # Security
   allowed_ssh_ip = "YOUR_IP/32"       # Replace with your public IP
   key_name       = "your-keypair-name" # Your EC2 key pair name

   # Compute
   instance_type    = "t3.micro"
   db_instance_type = "t3.small"
   ```

### Step 3: Initialize Terraform
```bash
terraform init
```
This downloads required provider plugins and initializes the backend.

### Step 4: Review the Plan
```bash
terraform plan
```
Review the execution plan to see what resources will be created.

### Step 5: Deploy Infrastructure
```bash
terraform apply
```
- Type `yes` when prompted to confirm
- Deployment takes approximately 5-10 minutes
- NAT Gateways and EC2 user data scripts may take additional time

### Step 6: Retrieve Outputs
```bash
terraform output
```
Save the following important outputs:
- **bastion_public_ip**: SSH access point
- **alb_dns_name**: Load balancer URL
- **web_server_private_ips**: Web server IPs (for SSH via bastion)
- **db_server_private_ip**: Database server IP

## Verification & Testing

### 1. Test Web Application
```bash
# Get ALB DNS from terraform output, then test
terraform output alb_dns_name

# Test web servers (replace with actual ALB DNS)
curl http://<alb-dns-name>
```
You should see the Apache welcome page or your application response.

### 2. SSH Access to Bastion
```bash
# Get bastion IP from terraform output
terraform output bastion_public_ip

# SSH to bastion (replace with actual IP)
ssh -i /path/to/your-key.pem ec2-user@<bastion-public-ip>
```

### 3. SSH to Web Servers and Database Server

**Primary Method: Username & Password (from Bastion)**

Custom users with password authentication have been configured on each server.

First, get the private IPs by running `terraform output` - you'll see:
- `web_server_private_ips` - IPs for both web servers
- `db_server_private_ip` - IP for database server

```bash
# Step 1: SSH to bastion with keypair
ssh -i /path/to/your-key.pem ec2-user@<bastion-public-ip>

# Step 2: From bastion, SSH to web servers with password
ssh webadmin@<web-server-private-ip>
# Password: webpassword

# Or SSH to database server with password
ssh dbadmin@<db-server-private-ip>
# Password: dbpassword
```

**User Credentials:**
- **Web Servers**: Username: `webadmin` | Password: `webpassword`
- **Database Server**: Username: `dbadmin` | Password: `dbpassword`

**Alternative Method: Using SSH Keypair**

If you prefer keypair authentication, you can:

1. Copy your keypair to the bastion:
   ```bash
   scp -i /path/to/your-key.pem /path/to/your-key.pem ec2-user@<bastion-public-ip>:~/.ssh/
   ```

2. From bastion, SSH with keypair:
   ```bash
   ssh -i ~/.ssh/your-key.pem ec2-user@<web-server-private-ip>
   ```

**Note**: Password authentication is enabled for convenience. For production environments, consider using SSH keys only and AWS Systems Manager Session Manager.

### 4. Test Database Connection
```bash
# SSH to web server, then:
psql -h <db-server-private-ip> -U techcorp_user -d techcorp_db
# Password: techcorp_password
```

### 5. Verify NAT Gateway Connectivity
```bash
# From web server or DB server:
curl -I https://www.google.com

# Or check your public IP (should be NAT Gateway's EIP)
curl ifconfig.me
```

## Infrastructure Management

### View Current State
```bash
terraform show
```

### List All Resources
```bash
terraform state list
```

### Update Infrastructure
After modifying Terraform files:
```bash
terraform plan   # Review changes
terraform apply  # Apply changes
```

### View Outputs Again
```bash
terraform output
terraform output -json  # JSON format
```

## Cleanup & Destroy

### Important Notes Before Destroying
- All EC2 instances will be terminated
- All data will be lost (no backups in this setup)
- Elastic IPs will be released
- NAT Gateways will be deleted (stops hourly charges)

### Destroy Infrastructure
```bash
terraform destroy
```
- Type `yes` when prompted
- Destruction takes approximately 5-10 minutes
- Verify all resources are deleted in AWS Console

## Project Structure

```
.
├── README.md                    # This file
├── architecture.md              # Detailed architecture documentation
├── architecture-diagram.png     # Infrastructure diagram
├── main.tf                      # Main Terraform configuration
├── variables.tf                 # Variable definitions
├── outputs.tf                   # Output definitions
├── terraform.tfvars.example     # Example variables file
├── terraform.tfvars             # Your variables (gitignored)
├── .terraform.lock.hcl          # Terraform dependency lock file
└── user_data/                   # EC2 bootstrap scripts
    ├── web_server_setup.sh      # Web server initialization script
    └── db_server_setup.sh       # Database server initialization script
```

## Security Considerations

- Bastion host is the only instance with public IP
- Web and database servers are in private subnets
- Security groups follow least-privilege principle
- Password authentication enabled for web/db servers (use SSH keys only in production)
- Database credentials in user data (use AWS Secrets Manager in production)

## Support

For issues or questions, please open an issue in the repository.