# Submission

Fork URL: <!-- paste the URL of your fork here -->

## Files to commit

- [ ] `terraform/` with your `.tf` files (no state, no `.terraform/`)

## Questions

Answer in your own words. Where a question asks for output, paste it in a code block.

### Q1. Paste the plan that hardened the bucket (public access block, versioning, encryption, lifecycle rule, TLS-only policy). Why did it say `update in-place` and not `replace`? What would `replace` have done to the files?

**Your answer:**

``` text

# aws_s3_bucket_lifecycle_configuration.exports will be created
  + resource "aws_s3_bucket_lifecycle_configuration" "exports" {
      + bucket                                 = "clippy-exports-bipusa-686699774218"
      + expected_bucket_owner                  = (known after apply)
      + id                                     = (known after apply)
      + region                                 = "us-east-1"
      + transition_default_minimum_object_size = "all_storage_classes_128K"

      + rule {
          + id     = "expire-exports"
          + status = "Enabled"
            # (1 unchanged attribute hidden)

          + expiration {
              + days                         = 30
              + expired_object_delete_marker = false
            }

          + filter {
              + prefix = "exports/"
            }

          + noncurrent_version_expiration {
              + noncurrent_days = 30
            }
        }
    }

  # aws_s3_bucket_policy.https_only will be created
  + resource "aws_s3_bucket_policy" "https_only" {
      + bucket = "clippy-exports-bipusa-686699774218"
      + id     = (known after apply)
      + policy = jsonencode(
            {
              + Statement = [
                  + {
                      + Action    = "s3:*"
                      + Condition = {
                          + Bool = {
                              + "aws:SecureTransport" = "false"
                            }
                        }
                      + Effect    = "Deny"
                      + Principal = "*"
                      + Resource  = [
                          + "arn:aws:s3:::clippy-exports-bipusa-686699774218",
                          + "arn:aws:s3:::clippy-exports-bipusa-686699774218/*",
                        ]
                      + Sid       = "DenyInsecureTransport"
                    },
                ]
              + Version   = "2012-10-17"
            }
        )
      + region = "us-east-1"
    }

  # aws_s3_bucket_public_access_block.exports will be created
  + resource "aws_s3_bucket_public_access_block" "exports" {
      + block_public_acls       = true
      + block_public_policy     = true
      + bucket                  = "clippy-exports-bipusa-686699774218"
      + id                      = (known after apply)
      + ignore_public_acls      = true
      + region                  = "us-east-1"
      + restrict_public_buckets = true
    }

  # aws_s3_bucket_server_side_encryption_configuration.exports will be created
  + resource "aws_s3_bucket_server_side_encryption_configuration" "exports" {
      + bucket = "clippy-exports-bipusa-686699774218"
      + id     = (known after apply)
      + region = "us-east-1"

      + rule {
          + blocked_encryption_types = (known after apply)
          + bucket_key_enabled       = (known after apply)

          + apply_server_side_encryption_by_default {
              + kms_master_key_id = (known after apply)
              + sse_algorithm     = "AES256"
            }
        }
    }

  # aws_s3_bucket_versioning.exports will be created
  + resource "aws_s3_bucket_versioning" "exports" {
      + bucket = "clippy-exports-bipusa-686699774218"
      + id     = (known after apply)
      + region = "us-east-1"

      + versioning_configuration {
          + mfa_delete = (known after apply)
          + status     = "Enabled"
        }
    }

Plan: 5 to add, 0 to change, 0 to destroy.

```
Terraform opted for update-in-place and not replace because we are applying the required configurations to the existing S3 bucket without replacing it. This way it preserves the existing bucket history and files. But replacement would have destoryed the existing bucket and create a new one resulting in the loss of data.



### Q2. Paste the `terraform plan` that detected drift after `./drift.sh` changed the bucket, and the apply that fixed it. Who changed what, and how would you find out in a real company?

**Your answer:**

``` text

Terraform used the selected providers to generate the following execution plan. Resource actions are indicated with
the following symbols:
  + create
  ~ update in-place

Terraform will perform the following actions:

  # aws_s3_bucket_lifecycle_configuration.exports will be created
  + resource "aws_s3_bucket_lifecycle_configuration" "exports" {
      + bucket                                 = "clippy-exports-bipusa-686699774218"
      + expected_bucket_owner                  = (known after apply)
      + id                                     = (known after apply)
      + region                                 = "us-east-1"
      + transition_default_minimum_object_size = "all_storage_classes_128K"

      + rule {
          + id     = "expire-exports"
          + status = "Enabled"
            # (1 unchanged attribute hidden)

          + expiration {
              + days                         = 30
              + expired_object_delete_marker = false
            }

          + filter {
              + prefix = "exports/"
            }

          + noncurrent_version_expiration {
              + noncurrent_days = 30
            }
        }
    }

  # aws_s3_bucket_versioning.exports will be updated in-place
  ~ resource "aws_s3_bucket_versioning" "exports" {
        id                    = "clippy-exports-bipusa-686699774218"
        # (3 unchanged attributes hidden)

      ~ versioning_configuration {
          ~ status     = "Suspended" -> "Enabled"
            # (1 unchanged attribute hidden)
        }
    }

Plan: 1 to add, 1 to change, 0 to destroy.

```

```text
Apply complete! Resources: 1 added, 1 changed, 0 destroyed.
```

For this lab, ./drift.sh script was provided that simulated the manual modification of S3 bucket outside Terrafrom. However, Terraform detected the infrastructure drift because the AWS configuration did not match the desired configuration of main.tf.

In real company, there is an AWS service called CloudTrail that could help identify or keep track of who made the changes and when they were made. Or one could restrict IAM permissions that require infrastructure change to go through Terraform and an approved CI/CD pipeline.


### Q3. Paste the output of `./verify.sh`. It must end with **ALL CHECKS PASSED**.

**Your answer:**

``` text
thapa@LAPTOP-3B7GEKI2:~/devops-lab-terraform-import-harden$ ./verify.sh
Your handle (from your IAM user name): bipusa
== Your code ==
PASS  terraform fmt -check is clean
PASS  no state file, .terraform/ or tfvars committed
PASS  no AWS keys in the repository
== The bucket in AWS ==
PASS  the bucket clippy-exports-bipusa-686699774218 still exists
PASS  customer file exports/2026-01.csv is untouched
PASS  customer file exports/2026-02.csv is untouched
PASS  customer file exports/2026-03.csv is untouched
PASS  all four public access block options are on
PASS  versioning is Enabled
PASS  default encryption is on (AES256 or aws:kms)
PASS  lifecycle: objects under exports/ expire after 30 days
PASS  lifecycle: noncurrent versions expire after 30 days
PASS  bucket policy denies requests that are not HTTPS (aws:SecureTransport = false)
PASS  the bucket is tagged Project=clippy and lab=terraform-import-harden
== Terraform state ==
PASS  the state tracks the bucket and its settings (6 or more resources)
PASS  terraform plan finds nothing to change (the code is the truth, no drift)
PASS  terraform output bucket_name prints the name

ALL CHECKS PASSED (17/17)
```

### Q4. **Tear down.** Paste the output of `./verify-teardown.sh`. It must end with **TEARDOWN VERIFIED**.

**Your answer:**

``` text
thapa@LAPTOP-3B7GEKI2:~/devops-lab-terraform-import-harden$ ./verify-teardown.sh
Checking account 686699774218, your handle bipusa
PASS  no S3 bucket named clippy-exports-bipusa-*
PASS  no terraform state file left in terraform/

TEARDOWN VERIFIED (2/2) in account 686699774218

```
