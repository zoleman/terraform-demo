resource "aws_vpc" "main" {
    cidr_block = var.vpc_cidr
    enable_dns_support   = true
    enable_dns_hostnames = true

    tags = {
        Name = var.vpc_name
    }
}

resource "aws_internet_gateway" "public-igw" {
    vpc_id = aws_vpc.main.id

    tags = {
        Name = "${var.vpc_name}-public-igw"
    }
}

resource "aws_subnet" "public" {
    count = length(var.availability_zones)
    vpc_id = aws_vpc.main.id
    cidr_block = cidrsubnet(var.vpc_cidr, 8, count.index + 1)
    availability_zone = var.availability_zones[count.index]
    map_public_ip_on_launch = true

    tags = {
        Name = "${var.vpc_name}-public-${count.index + 1}"
  }
}

resource "aws_subnet" "private" {
    count = 3

    vpc_id            = aws_vpc.main.id
    cidr_block        = cidrsubnet(var.vpc_cidr, 8, count.index + 100)
    availability_zone = var.availability_zones[count.index]

    tags = {
        Name = "${var.vpc_name}-private-${count.index + 1}"
    }
}

resource "aws_route_table" "public" {
    vpc_id = aws_vpc.main.id

    tags = {
        Name = "${var.vpc_name}-public-rt"
    }
}

resource "aws_route" "public_internet" {
    route_table_id = aws_route_table.public.id
    destination_cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.public-igw.id
}

resource "aws_route_table_association" "public" {
    count = length(aws_subnet.public)

    subnet_id      = aws_subnet.public[count.index].id
    route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "private" {
    count = length(var.availability_zones)

    vpc_id = aws_vpc.main.id

    tags = {
        Name = "${var.vpc_name}-private-rt-${count.index + 1}"
    }
}

resource "aws_route_table_association" "private" {
    count = length(aws_subnet.private)

    subnet_id      = aws_subnet.private[count.index].id
    route_table_id = aws_route_table.private[count.index].id
}

resource "aws_eip" "nat" {
    count = length(var.availability_zones)

    domain = "vpc"

    tags = {
        Name = "${var.vpc_name}-nat-eip-${count.index + 1}"
    }
}

resource "aws_nat_gateway" "nat-gateway" {
    count = length(var.availability_zones)

    allocation_id = aws_eip.nat[count.index].id
    subnet_id = aws_subnet.public[count.index].id

    tags = {
        Name = "${var.vpc_name}-nat-${count.index + 1}"
    }

    depends_on = [aws_internet_gateway.public-igw]
}

resource "aws_route" "private_nat" {
    count = length(var.availability_zones)

    route_table_id = aws_route_table.private[count.index].id
    destination_cidr_block = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat-gateway[count.index].id
}

resource "aws_subnet" "database" {
    count = length(var.availability_zones)

    vpc_id = aws_vpc.main.id
    cidr_block = cidrsubnet(var.vpc_cidr, 8, count.index + 200)
    availability_zone = var.availability_zones[count.index]

    tags = {
        Name = "${var.vpc_name}-db-${count.index + 1}"
    }
}

resource "aws_route_table" "database" {
    count = length(var.availability_zones)

    vpc_id = aws_vpc.main.id

    tags = {
        Name = "${var.vpc_name}-db-rt-${count.index + 1}"
    }
}

resource "aws_route_table_association" "database" {
  count = length(aws_subnet.database)

  subnet_id = aws_subnet.database[count.index].id
  route_table_id = aws_route_table.database[count.index].id
}

