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

# Install PostgreSQL 14
amazon-linux-extras enable postgresql14
yum clean metadata
yum install -y postgresql postgresql-server postgresql-contrib

# Initialize PostgreSQL database
postgresql-setup initdb

# Start PostgreSQL service
systemctl start postgresql
systemctl enable postgresql

# Configure PostgreSQL to accept connections from web servers
# Backup original config
cp /var/lib/pgsql/data/postgresql.conf /var/lib/pgsql/data/postgresql.conf.backup
cp /var/lib/pgsql/data/pg_hba.conf /var/lib/pgsql/data/pg_hba.conf.backup

# Configure PostgreSQL to listen on all interfaces
sed -i "s/#listen_addresses = 'localhost'/listen_addresses = '*'/" /var/lib/pgsql/data/postgresql.conf

# Allow connections from VPC CIDR (10.0.0.0/16)
echo "host    all             all             10.0.0.0/16            md5" >> /var/lib/pgsql/data/pg_hba.conf

# Restart PostgreSQL to apply changes
systemctl restart postgresql

# Create database and user
sudo -u postgres psql <<EOF
-- Create database
CREATE DATABASE techcorp_db;

-- Create user with password
CREATE USER techcorp_user WITH PASSWORD 'userpassword';

-- Grant privileges
GRANT ALL PRIVILEGES ON DATABASE techcorp_db TO techcorp_user;

-- Display confirmation
\l
\du
EOF

# Configure SSH for password authentication
sed -i 's/PasswordAuthentication no/PasswordAuthentication yes/' /etc/ssh/sshd_config
systemctl restart sshd

# Create user with password for SSH access
useradd -m dbadmin
echo "dbadmin:dbpassword" | chpasswd

# Add dbadmin to wheel group for sudo access
usermod -aG wheel dbadmin