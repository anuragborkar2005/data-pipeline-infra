# Note: `terraform test` requires Terraform >= 1.6.
# For Terraform 1.5, use `terraform validate` + `conftest test plan.json --policy policy/`.

run "validate_data_lake_zones" {
  command = plan

  module {
    source = "./modules/data-lake"
  }

  variables {
    name_prefix   = "test-dev-dp"
    kms_key_arn   = "arn:aws:kms:us-east-1:123456789012:key/00000000-0000-0000-0000-000000000000"
    force_destroy = true
    tags = {
      Environment = "dev"
    }
  }

  assert {
    condition     = length(output.bucket_ids) == 3
    error_message = "Expected raw, curated, and analytics buckets."
  }
}
