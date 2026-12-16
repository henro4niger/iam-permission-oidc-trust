data "aws_iam_policy_document" "pipeline_permission_boundary" {
  statement {
    sid    = "AllowScopedS3ArtifactReadWrite"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:PutObject"
    ]
    resources = [
      "arn:aws:s3:::${var.artifact_bucket_name}/releases/*"
    ]
  }

  statement {
    sid    = "AllowScopedLogStreamsRead"
    effect = "Allow"
    actions = [
      "logs:DescribeLogGroups",
      "logs:DescribeLogStreams"
    ]
    resources = [
      "arn:aws:logs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:log-group:/aws/lambda/${var.project_name}:*"
    ]
  }
}

resource "aws_iam_policy" "pipeline_permission_boundary" {
  name        = "${var.project_name}-permission-boundary"
  description = "Permission boundary without wildcards or static access keys"
  policy      = data.aws_iam_policy_document.pipeline_permission_boundary.json
}

data "aws_iam_policy_document" "pipeline_role_policy" {
  statement {
    sid    = "AllowScopedArtifactObjects"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject"
    ]
    resources = [
      "arn:aws:s3:::${var.artifact_bucket_name}/releases/*"
    ]
  }
}

resource "aws_iam_policy" "pipeline_role_policy" {
  name        = "${var.project_name}-role-policy"
  description = "Least-privilege role policy without wildcards"
  policy      = data.aws_iam_policy_document.pipeline_role_policy.json
}

resource "aws_iam_role" "cicd_oidc_role" {
  name                 = "${var.project_name}-cicd-role"
  assume_role_policy   = data.aws_iam_policy_document.github_oidc_assume_role.json
  permissions_boundary = aws_iam_policy.pipeline_permission_boundary.arn
}

resource "aws_iam_role_policy_attachment" "cicd_oidc_role_attach" {
  role       = aws_iam_role.cicd_oidc_role.name
  policy_arn = aws_iam_policy.pipeline_role_policy.arn
}