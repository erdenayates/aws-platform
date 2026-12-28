# Lets GitHub Actions get short-lived credentials, so no access keys are stored.
locals {
  github_enabled = var.github_subject_prefix != null

  github_roles = local.github_enabled ? {
    plan = {
      # Pull request plans, and the scheduled drift check on main.
      subjects = [
        "${var.github_subject_prefix}:pull_request",
        "${var.github_subject_prefix}:ref:refs/heads/main",
      ]
      policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
    }
    apply = {
      subjects = ["${var.github_subject_prefix}:environment:${var.github_environment}"]
      # No IAM write access. Widen deliberately when a project needs it.
      policy_arn = "arn:aws:iam::aws:policy/PowerUserAccess"
    }
  } : {}
}

resource "aws_iam_openid_connect_provider" "github" {
  count = local.github_enabled ? 1 : 0

  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

resource "aws_iam_role" "github" {
  for_each = local.github_roles

  name = "github-actions-${each.key}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = aws_iam_openid_connect_provider.github[0].arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          "token.actions.githubusercontent.com:sub" = each.value.subjects
        }
      }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "github" {
  for_each = local.github_roles

  role       = aws_iam_role.github[each.key].name
  policy_arn = each.value.policy_arn
}

# ReadOnlyAccess cannot write, but a plan still has to take the state lock.
resource "aws_iam_role_policy" "plan_lock" {
  count = local.github_enabled ? 1 : 0

  name = "terraform-state-lock"
  role = aws_iam_role.github["plan"].name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:PutObject", "s3:DeleteObject"]
      Resource = "${aws_s3_bucket.state.arn}/*.tflock"
    }]
  })
}
