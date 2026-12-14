data "aws_availability_zones" "available" {
  state = "available"
}

# Every VPC in this account and region, read at plan time so the new VPC's
# own CIDR can be compared against them. Skipped when check_cidr_overlap = false.
data "aws_vpcs" "existing" {
  count = var.check_cidr_overlap ? 1 : 0
}

data "aws_vpc" "existing" {
  for_each = toset(var.check_cidr_overlap ? data.aws_vpcs.existing[0].ids : [])
  id       = each.value
}
