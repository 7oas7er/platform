# Shared CloudWatch data source for on-demand dashboard queries (apps + platform).
# Auth is Grafana Assume Role — NOT the Cloud Provider scrape path used for billing.
# External ID is the Grafana Cloud stack id (GET …/resources/external-id), NOT
# prometheus_user_id (that External ID is for Cloud Provider scrape roles only).
# ADR 0002's earlier "get credentials: failed" was wrong External ID; ADR 0004.

data "aws_iam_policy_document" "grafana_cloudwatch_ds_assume_role" {
  count = var.enable_cloudwatch_datasource ? 1 : 0

  statement {
    sid     = "AllowGrafanaCloudAssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.grafana_labs_aws_account_id}:root"]
    }

    condition {
      test     = "StringEquals"
      variable = "sts:ExternalId"
      values   = [local.grafana_cloudwatch_ds_external_id]
    }
  }
}

data "aws_iam_policy_document" "grafana_cloudwatch_ds" {
  count = var.enable_cloudwatch_datasource ? 1 : 0

  statement {
    sid    = "AllowCloudWatchLiveQueries"
    effect = "Allow"
    actions = [
      "cloudwatch:GetMetricData",
      "cloudwatch:GetMetricStatistics",
      "cloudwatch:ListMetrics",
    ]
    resources = ["*"]
  }

  # Logs Insights / log group browser for the shared DS (Grafana docs).
  # DescribeLogGroups + StopQuery have no resource type → Resource "*".
  # Other Logs actions are scoped to all log groups/streams (shared multi-app DS).
  # No Insight Rules (cloudwatch:GetInsightRuleReport).
  statement {
    sid    = "AllowDescribeAndStopLogQueries"
    effect = "Allow"
    actions = [
      "logs:DescribeLogGroups",
      "logs:StopQuery",
    ]
    resources = ["*"]
  }

  statement {
    sid    = "AllowCloudWatchLogsQueries"
    effect = "Allow"
    actions = [
      "logs:GetLogGroupFields",
      "logs:StartQuery",
      "logs:GetQueryResults",
      "logs:GetLogEvents",
      "logs:FilterLogEvents",
    ]
    resources = [
      "arn:aws:logs:*:*:log-group:*",
      "arn:aws:logs:*:*:log-group:*:*",
    ]
  }
}

resource "aws_iam_role" "grafana_cloudwatch_ds" {
  count = var.enable_cloudwatch_datasource ? 1 : 0

  name               = local.grafana_cloudwatch_ds_role_name
  description        = "Grafana Cloud Assume Role for on-demand CloudWatch dashboard queries (shared)."
  assume_role_policy = data.aws_iam_policy_document.grafana_cloudwatch_ds_assume_role[0].json

  tags = {
    Name    = local.grafana_cloudwatch_ds_role_name
    Project = "platform"
  }
}

resource "aws_iam_role_policy" "grafana_cloudwatch_ds" {
  count = var.enable_cloudwatch_datasource ? 1 : 0

  name   = local.grafana_cloudwatch_ds_policy_name
  role   = aws_iam_role.grafana_cloudwatch_ds[0].id
  policy = data.aws_iam_policy_document.grafana_cloudwatch_ds[0].json
}

resource "time_sleep" "grafana_cloudwatch_ds_iam_propagation" {
  count = var.enable_cloudwatch_datasource ? 1 : 0

  depends_on = [
    aws_iam_role.grafana_cloudwatch_ds,
    aws_iam_role_policy.grafana_cloudwatch_ds,
  ]

  create_duration = "15s"
}

resource "grafana_data_source" "cloudwatch" {
  count    = var.enable_cloudwatch_datasource ? 1 : 0
  provider = grafana.stack

  depends_on = [time_sleep.grafana_cloudwatch_ds_iam_propagation]

  type = "cloudwatch"
  name = "AWS CloudWatch"
  uid  = local.grafana_cloudwatch_ds_uid

  json_data_encoded = jsonencode({
    authType      = "grafana_assume_role"
    assumeRoleArn = aws_iam_role.grafana_cloudwatch_ds[0].arn
    defaultRegion = var.aws_region
    # Stack-level External ID (stable). Per-DS IDs change on recreate and break IAM trust.
    usePerDatasourceExternalId = false
  })
}
