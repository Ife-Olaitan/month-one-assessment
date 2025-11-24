output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = aws_alb.main.dns_name
}

output "bastion_public_ip" {
  description = "Public IP of bastion host"
  value       = aws_instance.bastion.public_ip
}

output "web_server_private_ips" {
  description = "Private IPs of web servers"
  value       = aws_instance.web[*].private_ip
}

output "db_server_private_ip" {
  description = "Private IP of database server"
  value       = aws_instance.db.private_ip
}

output "ssh_to_bastion" {
  description = "Command to SSH into bastion host"
  value       = "ssh -i ~/Downloads/${var.key_name}.pem ec2-user@${aws_instance.bastion.public_ip}"
}

output "ssh_to_web_server_1" {
  description = "Command to SSH into web server 1 via bastion (jump host)"
  value       = "ssh -i ~/Downloads/${var.key_name}.pem -J ec2-user@${aws_instance.bastion.public_ip} ec2-user@${aws_instance.web[0].private_ip}"
}

output "ssh_to_web_server_2" {
  description = "Command to SSH into web server 2 via bastion (jump host)"
  value       = "ssh -i ~/Downloads/${var.key_name}.pem -J ec2-user@${aws_instance.bastion.public_ip} ec2-user@${aws_instance.web[1].private_ip}"
}

output "ssh_to_db_server" {
  description = "Command to SSH into database server via bastion (jump host)"
  value       = "ssh -i ~/Downloads/${var.key_name}.pem -J ec2-user@${aws_instance.bastion.public_ip} ec2-user@${aws_instance.db.private_ip}"
}
