#!/bin/bash

set -e

# Wait for internet connectivity (NAT Gateway to be ready)
echo "Waiting for internet connectivity..."
until curl -s -m 5 https://amazonlinux-2-repos-eu-west-2.s3.amazonaws.com > /dev/null 2>&1; do
  echo "Waiting for NAT Gateway..."
  sleep 5
done
echo "Internet connectivity established"

# Update system packages
yum update -y

# Install Apache web server
yum install -y httpd

# Get instance ID from metadata service
INSTANCE_ID=$(curl -s http://169.254.169.254/latest/meta-data/instance-id)

# Create HTML page with instance ID
cat > /var/www/html/index.html <<HTML
<!DOCTYPE html>
<html>
<head>
    <title>TechCorp Web Server</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            display: flex;
            justify-content: center;
            align-items: center;
            height: 100vh;
            margin: 0;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
        }
        .container {
            text-align: center;
        }
        h1 {
            font-size: 3em;
            margin-bottom: 20px;
        }
        .instance-id {
            font-size: 1.5em;
            background: rgba(255,255,255,0.2);
            padding: 20px;
            border-radius: 10px;
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>Welcome to TechCorp Web Server</h1>
        <div class="instance-id">
            <strong>Instance ID:</strong> $INSTANCE_ID
        </div>
    </div>
</body>
</html>
HTML

# Start Apache
systemctl start httpd

# Enable Apache to start on boot
systemctl enable httpd

# Configure SSH for password authentication
sed -i 's/PasswordAuthentication no/PasswordAuthentication yes/' /etc/ssh/sshd_config
systemctl restart sshd

# Create user with password for SSH access
useradd -m webadmin
echo "webadmin:webpassword" | chpasswd

# Add webadmin to wheel group for sudo access
usermod -aG wheel webadmin