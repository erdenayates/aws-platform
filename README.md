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
free S3 gateway endpoint. It is deployed through Terragrunt (project 4).

```bash
(cd modules/vpc && terraform init && terraform test)
```

NAT gateways are off by default. Set `nat_mode` in an environment's `env.hcl`; they
bill by the hour, so set it back to `none` when done.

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
| `plan.yml` | Pull request | Format, validate, test, TFLint, Checkov, then plan every environment with the read-only role |
| `apply.yml` | Merge to `main` | Applies dev, staging and prod in turn, each after approval |

| Decision | Why | Trade-off |
|---|---|---|
| OIDC, no stored keys | Credentials are short-lived | Trust policy must be exact |
| Actions pinned to commit SHAs | A moved tag cannot change what runs | Updates are manual |
| `bootstrap/` applied by hand | The pipeline cannot change its own access | Easy to forget |
| Apply runs without a saved plan | The apply role is only usable inside `production` | The approver sees the pull request plan, not the final one |

## Project 4: Environments with Terragrunt

```
live/root.hcl            state and provider settings for every unit
live/_common/            one definition per unit type
live/<env>/env.hcl       what differs between environments
live/<env>/<unit>/       network, security-groups
modules/                 plain Terraform
```

```bash
terragrunt run --all --working-dir live -- plan        # everything
terragrunt run --all --working-dir live/dev -- apply   # one environment
```

| Decision | Why | Trade-off |
|---|---|---|
| One state per environment and unit | Small blast radius | Dependencies cross state files |
| `_common/` definitions | A unit is written once | One edit affects every environment |
| Mock outputs for plan only | Plans work before anything exists | Those plans are not exact |
| One AWS account | Simple and free | Environments are not isolated by account |
| All jobs use `production` | The apply role trusts only that environment | dev also needs approval |

Questions: Why split state per unit? What happens if `network` changes an
output that `security-groups` reads? How would you promote one module version
from dev to prod?

## Project 5: Application platform (dev only)

Internet → load balancer → ECS Fargate tasks in private subnets → PostgreSQL.

```bash
scripts/session.sh up     # creates NAT, database and application
scripts/session.sh down   # removes everything that bills by the hour
```

Run `down` after every session. The pipeline tests these modules but never
deploys them. A merge that applies `dev` during a session removes the NAT
gateway, so do not merge while the app is up.

| Decision | Why | Trade-off |
|---|---|---|
| ECS native blue/green | Instant rollback, no CodeDeploy | Double tasks while deploying |
| RDS-managed password | Never stored in code or state | Rotation needs tasks to restart |
| One NAT gateway | Private tasks can pull images cheaply | Single point of failure |
| HTTP only | No domain yet | Not acceptable for real traffic |

The container is a placeholder web server: it receives the database settings but
does not connect to the database.

Questions: What happens to in-flight requests during a deployment? How does the
task get the password? Why does Terraform ignore `desired_count`?

## Module versions

Each environment pins a git tag per module in `live/<env>/env.hcl`.

1. Merge the module change. Nothing deploys differently yet.
2. Tag the merge commit, for example `network-v1.1.0`, and push the tag.
3. Bump `dev` in a pull request, apply and check it.
4. Bump `staging`, then `prod`, in later pull requests.

Patch for fixes, minor for new optional inputs, major when callers must change
or resources are replaced. Never move a pushed tag.

To try an unreleased module in `dev`, point one unit at the working copy:

```bash
terragrunt run --working-dir live/dev/network --source "$PWD//modules/network" -- plan
```

Editing `modules/` no longer affects a deployment on its own. For the blue/green
exercise, set `image` in the `inputs` of `live/dev/app/terragrunt.hcl`.

## Project 6: Operations

- `modules/monitoring`: email alerts, cause alarms, SLO burn-rate alerts and a
  dashboard. The SLO is 99.5% of requests without a 5xx.
- `network` `flow_logs`: optional VPC flow logs to S3.
- `.github/workflows/drift.yml`: daily plan; opens an issue if code and AWS differ.
- `scripts/drill.sh` and `docs/runbooks/`: practise diagnosing failures.

During a session, run `export ALERT_EMAIL=you@example.com` before
`scripts/session.sh up`, then confirm the subscription email from AWS.

Questions: Why alert on burn rate instead of CPU? What do you do first during an
incident? Is every drift a problem?
