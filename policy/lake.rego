package main

import rego.v1

deny contains msg if {
  some rc in input.resource_changes
  rc.type == "aws_s3_bucket"
  rc.change.actions != ["delete"]
  not rc.change.after.tags_all.Environment
  msg := sprintf("%s is missing an Environment tag", [rc.address])
}

deny contains msg if {
  some rc in input.resource_changes
  rc.type == "aws_s3_bucket_public_access_block"
  rc.change.actions != ["delete"]
  rc.change.after.block_public_policy == false
  msg := sprintf("%s must block public policies", [rc.address])
}

deny contains msg if {
  some rc in input.resource_changes
  rc.type == "aws_s3_bucket_public_access_block"
  rc.change.actions != ["delete"]
  rc.change.after.restrict_public_buckets == false
  msg := sprintf("%s must restrict public buckets", [rc.address])
}
