data "aws_iam_policy_document" "aws_config_assume_role" {
  statement {
    sid     = "AllowAWSConfigAssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["config.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "aws_config_recorder_role" {
  name               = "${var.project_name}-config-role"
  assume_role_policy = data.aws_iam_policy_document.aws_config_assume_role.json
}

data "aws_iam_policy_document" "aws_config_recorder_policy" {
  statement {
    sid    = "AllowConfigBucketDelivery"
    effect = "Allow"
    actions = [
      "s3:PutObject",
      "s3:GetBucketAcl"
    ]
    resources = [
      "arn:aws:s3:::${var.config_bucket_name}",
      "arn:aws:s3:::${var.config_bucket_name}/*"
    ]
  }

  statement {
    sid    = "AllowConfigIAMInspection"
    effect = "Allow"
    actions = [
      "iam:GetPolicy",
      "iam:GetPolicyVersion",
      "iam:GetRole",
      "iam:ListAttachedRolePolicies",
      "iam:ListRolePolicies",
      "iam:ListUsers"
    ]
    resources = [
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/*",
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:policy/*",
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:user/*"
    ]
  }
}

resource "aws_iam_role_policy" "aws_config_recorder_inline" {
  name   = "${var.project_name}-config-inline"
  role   = aws_iam_role.aws_config_recorder_role.id
  policy = data.aws_iam_policy_document.aws_config_recorder_policy.json
}

data "aws_iam_policy_document" "ssm_remediation_assume_role" {
  statement {
    sid     = "AllowSSMAutomationAssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ssm.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ssm_config_remediation" {
  name               = "${var.project_name}-ssm-remediation-role"
  assume_role_policy = data.aws_iam_policy_document.ssm_remediation_assume_role.json
}

data "aws_iam_policy_document" "ssm_remediation_policy" {
  statement {
    sid    = "AllowDisableExpiredAccessKeys"
    effect = "Allow"
    actions = [
      "iam:ListAccessKeys",
      "iam:UpdateAccessKey"
    ]
    resources = [
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:user/*"
    ]
  }
}

resource "aws_iam_role_policy" "ssm_remediation_inline" {
  name   = "${var.project_name}-ssm-remediation-inline"
  role   = aws_iam_role.ssm_config_remediation.id
  policy = data.aws_iam_policy_document.ssm_remediation_policy.json
}

resource "aws_config_configuration_recorder" "main" {
  name     = "${var.project_name}-recorder"
  role_arn = aws_iam_role.aws_config_recorder_role.arn

  recording_group {
    all_supported                 = false
    include_global_resource_types = false
    resource_types = [
      "AWS::IAM::Role",
      "AWS::IAM::Policy",
      "AWS::IAM::User",
      "AWS::S3::Bucket"
    ]
  }
}

resource "aws_config_delivery_channel" "main" {
  name           = "${var.project_name}-delivery-channel"
  s3_bucket_name = var.config_bucket_name
  depends_on     = [aws_config_configuration_recorder.main]
}

resource "aws_config_config_rule" "iam_access_key_age" {
  name = "${var.project_name}-iam-access-key-age"

  source {
    owner             = "AWS"
    source_identifier = "ACCESS_KEYS_ROTATED"
  }

  input_parameters = jsonencode({
    maxAccessKeyAge = tostring(var.max_access_key_age_days)
  })

  depends_on = [aws_config_delivery_channel.main]
}

resource "aws_config_remediation_configuration" "iam_access_key_remediation" {
  config_rule_name = aws_config_config_rule.iam_access_key_age.name
  resource_type    = "AWS::IAM::User"
  target_type      = "SSM_DOCUMENT"
  target_id        = aws_ssm_document.disable_iam_user_access_keys.name
  automatic        = var.enable_auto_remediation

  parameter {
    name         = "AutomationAssumeRole"
    static_value = aws_iam_role.ssm_config_remediation.arn
  }

  parameter {
    name           = "UserName"
    resource_value = "RESOURCE_ID"
  }

  depends_on = [aws_ssm_document.disable_iam_user_access_keys]
}

resource "aws_ssm_document" "disable_iam_user_access_keys" {
  name            = "${var.project_name}-DisableAccessKey"
  document_type   = "Automation"
  document_format = "YAML"

  content = yamlencode({
    schemaVersion = "0.3"
    description   = "Disables active IAM access keys for a specified IAM user"
    assumeRole    = "{{ AutomationAssumeRole }}"
    parameters = {
      UserName = {
        type        = "String"
        description = "IAM user name to inspect and disable keys for"
      }
      AutomationAssumeRole = {
        type        = "String"
        description = "IAM role ARN assumed by SSM Automation"
      }
    }
    mainSteps = [
      {
        name   = "ListAccessKeys"
        action = "aws:executeAwsApi"
        inputs = {
          Service  = "iam"
          Api      = "ListAccessKeys"
          UserName = "{{ UserName }}"
        }
        outputs = [
          {
            Name     = "AccessKeyMetadata"
            Selector = "$.AccessKeyMetadata"
            Type     = "StringList"
          }
        ]
      }
    ]
  })
}