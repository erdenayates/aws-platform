# aws-platform

## Project 1: Terraform bootstrap

Creates the S3 bucket for Terraform state and, optionally, the GitHub Actions
OIDC provider with a read-only `plan` role and an `apply` role.

### First run (local state)

```bash
cd bootstrap
export AWS_PROFILE=dev
terraform init
terraform test
terraform plan -out=bootstrap.tfplan
terraform apply bootstrap.tfplan
```

### Move the state into the bucket

```bash
cat > backend.tf <<BACKEND
terraform {
  backend "s3" {
    bucket       = "$(terraform output -raw state_bucket)"
    key          = "bootstrap/terraform.tfstate"
    region       = "eu-north-1"
    encrypt      = true
    use_lockfile = true
  }
}
BACKEND
terraform init -migrate-state
terraform plan   # should report no changes
```

Then delete the leftover `terraform.tfstate*` files and commit `backend.tf`.

### Add GitHub Actions access

Create the GitHub repository, then get its subject prefix. For a private
repository, add an `Authorization` header or use `gh api`.

```bash
curl -s https://api.github.com/repos/OWNER/REPO |
  python3 -c 'import json,sys; r=json.load(sys.stdin); o=r["owner"]; print("repo:%s@%s/%s@%s" % (o["login"],o["id"],r["name"],r["id"]))'
```

Put it in `bootstrap/terraform.tfvars` (ignored by git), then plan and apply:

```hcl
github_subject_prefix = "repo:OWNER@123/REPO@456"
```

Repositories created before mid-2026 use `repo:OWNER/REPO`, without IDs.
In GitHub, create a `production` environment with a required reviewer and
limit it to the `main` branch. Reviewer rules on private repositories depend
on your GitHub plan.

## Decisions

| Decision | Why | Trade-off |
|---|---|---|
| S3 lockfile, no DynamoDB | DynamoDB locking is deprecated | Needs Terraform 1.10+ |
| SSE-S3 | No key cost or key policy | No separate control over decryption |
| Bootstrap starts on local state | The bucket cannot store state before it exists | One manual migration |
| Two OIDC roles | Pull requests cannot change infrastructure | More to maintain |
| `ReadOnlyAccess` for plan | Works as resources are added | It can read data, including state |
| `PowerUserAccess` for apply | No IAM write access | Still broad; narrow it later |

## Interview questions

1. How do you recover from a corrupted or deleted state file?
2. What happens if a CI job dies while holding the lock?
3. Why is a `sub` condition with a wildcard dangerous?
4. What does `prevent_destroy` not protect against?
5. How would you split state across environments and accounts?

## Project 2: Network

`modules/vpc` is a two-or-more zone VPC with public and private subnets and a
free S3 gateway endpoint. `network/` deploys it with its own state file.

```bash
(cd modules/vpc && terraform init && terraform test)
cd network
terraform init
terraform plan -out=network.tfplan
terraform apply network.tfplan
```

NAT gateways are off by default. Turn one on with `-var nat_mode=single`; they
bill by the hour, so run `terraform apply` with the default again when done.

| Decision | Why | Trade-off |
|---|---|---|
| Separate state from bootstrap | Smaller blast radius | Other stacks read values across states |
| `nat_mode` defaults to `none` | No hourly cost | Private subnets have no internet access |
| Subnets keyed by zone | Adding a zone does not replace others | The zone list is append-only |
| Empty default security group | Forces explicit rules | Every workload needs its own group |

Questions: When is one NAT gateway acceptable? How do security groups differ
from network ACLs? Why can't two VPCs with overlapping CIDRs be peered?

## Project 3: CI/CD

| Workflow | Trigger | What it does |
|---|---|---|
| `plan.yml` | Pull request | Format, validate, test, TFLint, Checkov, then plan `network/` with the read-only role |
| `apply.yml` | Merge to `main` | Waits for approval on `production`, then plans and applies `network/` |

| Decision | Why | Trade-off |
|---|---|---|
| OIDC, no stored keys | Credentials are short-lived | Trust policy must be exact |
| Actions pinned to commit SHAs | A moved tag cannot change what runs | Updates are manual |
| `bootstrap/` applied by hand | The pipeline cannot change its own access | Easy to forget |
| Apply re-plans after approval | The apply role is only usable inside `production` | The approver sees the pull request plan, not the final one |
