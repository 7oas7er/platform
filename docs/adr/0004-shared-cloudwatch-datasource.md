# 0004 — Shared CloudWatch data source (on-demand queries)

- **Status:** accepted
- **Date:** 2026-12-10

## Context

App Grafana roots scrape CloudWatch into Grafana Cloud Prometheus via Cloud Provider jobs (`enable_cloudwatch_scrape`). Those jobs call `GetMetricData` on a fixed interval even when nobody opens a dashboard, and currently drive most of the AWS CloudWatch bill (~$0.32/day floor with no users).

ADR 0002 rejected a CloudWatch **data source** for platform billing after `grafana_assume_role` returned `get credentials: failed`, and kept Cloud Provider scrape for `AWS/Billing`. That failure used the **Cloud Provider** External ID (`prometheus_user_id`). Grafana Assume Role for a CloudWatch DS presents a **different** External ID — the Grafana Cloud **stack id** (`GET /api/datasources/uid/<uid>/resources/external-id`) — so the earlier attempt was an auth misconfiguration, not a platform limitation.

Apps need coarse, on-open CloudWatch panels (year windows, OriginLatency, Lambda/Bedrock where relevant). A shared DS fits ADR 0001 (platform owns shared Grafana objects; apps consume; never app→app).

## Decision

1. **Own one shared CloudWatch data source** in `7oas7er/platform` `shared-obs`:
   - UID `cloudwatch-platform`, name `AWS CloudWatch`
   - `authType = grafana_assume_role` (no long-lived access keys)
   - Default region `eu-north-1`; panels set `us-east-1` when querying CloudFront / Billing
   - `usePerDatasourceExternalId = false` so IAM trusts the stable stack-level External ID
2. **IAM role** `shared-platform-grafana-cloudwatch-role` in the workload account, tagged `Project=platform`, least-privilege CloudWatch metrics (`GetMetricData` / `GetMetricStatistics` / `ListMetrics`) plus CloudWatch Logs read for the DS log browser / Insights (`DescribeLogGroups`, `GetLogGroupFields`, `StartQuery`, `StopQuery`, `GetQueryResults`, `GetLogEvents`, `FilterLogEvents`). Trust Grafana Labs `008923505280` with `sts:ExternalId` = stack id (override via `grafana_cloudwatch_external_id` if needed).
3. **Keep** Cloud Provider scrape for platform billing (`platform-aws-billing`) and the per-app scrape toggle (`enable_cloudwatch_scrape`) until each app migrates panels and pauses its scrape.
4. Apps **must not** create a second account-wide CloudWatch DS; they reference UID `cloudwatch-platform` like `infinity-cloudflare`.

## Consequences

- Near-zero GetMetricData cost when dashboards are idle; cost scales with operator opens.
- App follow-up (separate PRs): regenerate dashboards to query CloudWatch DS instead of Prometheus `aws_*` scrape series; set `enable_cloudwatch_scrape = false` in each app’s gitignored grafana `terraform.tfvars` and apply that root.
- Org RCP must still allow Grafana Labs `008923505280` to `sts:AssumeRole` (same as existing scrapes).
- ADR 0002’s “do not use CloudWatch DS” guidance applies only to **billing automation** (keep scrape); live metric panels use this shared DS.

## See also

- [0001-shared-edge-and-obs.md](0001-shared-edge-and-obs.md)
- [0002-platform-cost-dashboard.md](0002-platform-cost-dashboard.md)
- [architecture.md](../architecture.md)
- [`infra/terraform/shared-obs/README.md`](../../infra/terraform/shared-obs/README.md)
