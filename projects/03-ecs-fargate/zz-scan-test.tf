# TEMPORARY - security scan test only. This pull request is closed WITHOUT merging.
# A deliberately bad security group: SSH (port 22) open to the whole internet.
resource "aws_security_group" "scan_test" {
  name        = "scan-test-open-ssh"
  description = "Deliberately bad - SSH open to the internet"
  vpc_id      = module.vpc.vpc_id

  ingress {
    description = "SSH from anywhere - bad"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}