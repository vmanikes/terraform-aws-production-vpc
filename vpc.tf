locals {
  # Name tags are applied last so a Name in var.tags can't override them.
  tags = { for k, v in var.tags : k => v if k != "Name" }

  # CIDR overlap check: two ranges overlap when each one starts before the
  # other ends. IPs are converted to integers to compare them.
  cidr_ranges = {
    for c in distinct(concat(
      [var.cidr_block],
      flatten([for v in data.aws_vpc.existing : concat([v.cidr_block], v.cidr_block_associations[*].cidr_block)])
      )) : c => {
      start = sum([for i, o in split(".", cidrhost(c, 0)) : tonumber(o) * pow(256, 3 - i)])
      size  = pow(2, 32 - tonumber(split("/", c)[1]))
    }
  }

  own_range = local.cidr_ranges[var.cidr_block]

  # Map of other VPC ID => its CIDRs that overlap var.cidr_block
  overlapping_vpcs = {
    for id, v in data.aws_vpc.existing : id => [
      for c in distinct(concat([v.cidr_block], v.cidr_block_associations[*].cidr_block)) : c
      if local.cidr_ranges[c].start < local.own_range.start + local.own_range.size &&
      local.own_range.start < local.cidr_ranges[c].start + local.cidr_ranges[c].size
    ]
  }
}

resource "aws_vpc" "eks_vpc" {
  cidr_block           = var.cidr_block
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.tags, { Name = var.name })

  lifecycle {
    # A postcondition (not a precondition) so self.id can exclude this VPC
    # from the comparison on later runs. On first create the VPC isn't in the
    # data source yet, so nothing needs excluding.
    postcondition {
      condition = alltrue([
        for id, cidrs in local.overlapping_vpcs : length(cidrs) == 0 || id == self.id
      ])
      error_message = <<-EOT
        cidr_block ${var.cidr_block} overlaps other VPCs in this account and region:
        ${join("\n", [for id, cidrs in local.overlapping_vpcs : "  - ${id}: ${join(", ", cidrs)}" if length(cidrs) > 0 && id != self.id])}

        Overlapping VPCs can't be peered and can't route to each other through a
        Transit Gateway, so pick a non-overlapping cidr_block if these networks
        will ever need to talk. If they never will, set check_cidr_overlap = false.
      EOT
    }
  }
}
