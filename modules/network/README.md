# Network Module (`modules/network`)

Provisions the foundational VPC network for the data platform across multiple Availability Zones.

## Architecture Role

Data processing engines (Lambda, Redshift Serverless, Glue, EMR) should run in **private subnets** with no public IP addresses. This module isolates compute in private subnets while keeping S3 traffic off the NAT Gateway via an **S3 Gateway VPC Endpoint**—saving significant data-transfer costs on large ETL jobs.

## What It Creates

- **VPC** (`aws_vpc.main`) with DNS support and hostnames enabled.
- **Private & Public Subnets** across `az_count` AZs (default `3`), calculated with `cidrsubnet()`.
- **Internet Gateway** (`aws_internet_gateway.igw`) for public subnets.
- **NAT Gateway(s)** (`aws_nat_gateway.nat` + `aws_eip.nat` with `domain = "vpc"` for AWS provider 6.0):
  - `single_nat_gateway = true` → 1 NAT Gateway (cost-saving for `dev`).
  - `single_nat_gateway = false` → 1 NAT Gateway per AZ (high availability for `prod`).
- **Route Tables & Associations** for public and private subnets.
- **S3 Gateway Endpoint** (`aws_vpc_endpoint.s3`) attached to all private route tables.

## Key Terraform Patterns Used

- `slice()` + `for` index map (`az_idx`) to dynamically pick AZs from `data.aws_availability_zones`.
- `cidrsubnet(aws_vpc.main.cidr_block, 8, ...)` to carve `/24` subnets out of a `/16` VPC without hard-coding IPs.
- `data.aws_region.current.region` (AWS provider 6.0 attribute replacing `.name`).

## Inputs

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `name_prefix` | `string` | — | Prefix applied to network resource names |
| `vpc_cidr` | `string` | `"10.20.0.0/16"` | CIDR block for the VPC |
| `az_count` | `number` | `3` | Number of Availability Zones to span |
| `single_nat_gateway` | `bool` | `true` | Use 1 NAT Gateway (`true`) or 1 per AZ (`false`) |
| `tags` | `map(string)` | `{}` | Tags applied to network resources |

## Outputs

| Name | Description |
| :--- | :--- |
| `vpc_id` | ID of the data platform VPC |
| `vpc_cidr` | CIDR block of the VPC |
| `private_subnet_ids` | List of private subnet IDs |
| `public_subnet_ids` | List of public subnet IDs |

## Usage

```hcl
module "network" {
  source             = "../../modules/network"
  name_prefix        = local.name_prefix
  single_nat_gateway = var.single_nat_gateway
  tags               = local.common_tags
}
```
