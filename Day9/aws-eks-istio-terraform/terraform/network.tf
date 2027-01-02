
# Get available availability zones
data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  cluster_name = "day9-eks"

  common_tags = {
    Environment = "learning"
    Project     = "day9-eks"
    ManagedBy   = "Terraform"
  }
}

# -------------------------
# PUBLIC SUBNETS
# -------------------------

resource "aws_subnet" "public" {
  count = 2

  vpc_id                  = aws_vpc.day9_vpc.id
  cidr_block              = "10.0.${count.index + 1}.0/24"
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = true

  tags = merge(local.common_tags, {
    Name                                          = "day9-public-${count.index + 1}"
    "kubernetes.io/role/elb"                      = "1"
    "kubernetes.io/cluster/${local.cluster_name}" = "shared"
  })
}

# -------------------------
# PRIVATE SUBNETS
# -------------------------

resource "aws_subnet" "private" {
  count = 2

  vpc_id            = aws_vpc.day9_vpc.id
  cidr_block        = "10.0.${count.index + 11}.0/24"
  availability_zone = data.aws_availability_zones.available.names[count.index]

  tags = merge(local.common_tags, {
    Name                                          = "day9-private-${count.index + 1}"
    "kubernetes.io/role/internal-elb"             = "1"
    "kubernetes.io/cluster/${local.cluster_name}" = "shared"
  })
}

# -------------------------
# INTERNET GATEWAY
# -------------------------

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.day9_vpc.id

  tags = merge(local.common_tags, {
    Name = "day9-igw"
  })
}

# -------------------------
# PUBLIC ROUTE TABLE
# -------------------------

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.day9_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = merge(local.common_tags, {
    Name = "day9-public-rt"
  })
}

# -------------------------
# PUBLIC ROUTE ASSOCIATIONS
# -------------------------

resource "aws_route_table_association" "public" {
  count = 2

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}
