
resource "aws_vpc" "day9_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name        = "day9-vpc"
    Environment = "learning"
    Project     = "day9-eks"
  }
}
