# Architecture — apps + shared platform

## Principle

**Each public app is an isolated repository.** Shared multi-tenant infrastructure (one Cloudflare zone, one Grafana Cloud Free stack) lives in **`7oas7er/platform`**. Apps depend on the platform; **apps must not depend on each other**.

```text
                    ┌─────────────────────────┐
                    │   7oas7er/platform      │
                    │  shared-edge (CF zone)  │
                    │  shared-obs (Grafana)   │
                    └───────────┬─────────────┘
                                │
     ┌──────────┬───────────────┼───────────────┬──────────┬────────────────┐
     ▼          ▼               ▼               ▼          ▼                ▼
┌──────────┐┌──────────┐┌──────────┐┌──────────┐┌─────────────┐┌──────────────┐
│block-drop││netrunner ││ dressme  ││homepage  ││fuboot-tours ││long-way-home │
│  (app)   ││  (app)   ││  (app)   ││  (app)   ││   (app)     ││   (app)      │
└──────────┘└──────────┘└──────────┘└──────────┘└─────────────┘└──────────────┘
```

## What lives where

| Concern | Owner |
|---------|--------|
| Zone rulesets (origin-verify, cache, redirects, rate-limit) + HTTPS/TLS (SSL Full strict, Always Use HTTPS, HSTS, min TLS 1.2, DNSSEC) + HTTP/3 and Smart Tiered Cache (SoT off; enable later recommended) + security toggles (leaked-credentials; optional Bot Fight Mode default off; Client-side security via API companion) + apex CNAME → www + zone email auth (SPF/DMARC) and optional Cloudflare Email Routing (inbound). Cloudflare plan: **Pro Website** | platform `shared-edge` |
| Shared Grafana Infinity DS + GitHub **plugin** | platform `shared-obs` |
| Shared CloudWatch DS (`cloudwatch-platform`; Grafana Assume Role) | platform `shared-obs` (ADR 0004) |
| Platform cost overview (EUR; non-AWS feed + live AWS Billing total + by service) | platform `shared-obs` |
| Adaptive Metrics DROP-only rules (opt-in; Auto-apply off) | platform `shared-obs` |
| Outbound mail identity (SES domain identity, DKIM, MAIL FROM + DNS) | platform `shared-mail` (ADR 0003) |
| App DNS (host CNAMEs) | each app `infra/terraform/cloudflare` |
| App AWS (S3, CloudFront, IAM deploy/plan, Lambda…) | each app `infra/terraform/aws` |
| App Grafana (folder, dashboard, synthetics, optional CW scrape, per-app GitHub DS) | each app `infra/terraform/grafana` |
| Site content + CI deploy | each app repo |

## Same AWS account, separate tags

Apps may share one AWS account. Always tag taggable resources with `Project=<slug>` (`blockdrop`, `netrunner`, `dressme`, `homepage`, `fuboot-tours`, `long-way-home`, `platform`, …) plus `Environment` so Cost Explorer / console filters stay sane.

## Cost guardrail

Low AWS spend is a design constraint. Monthly EUR target **€10** (gross usage; credits excluded), free-tier 80% flags, estimate-before-always-on rule, PR cost template, and agent stop-the-line behavior (flag designs that would very likely break €10/mo for Frank’s decision): **[cost-guardrail.md](cost-guardrail.md)** (ADR 0005). Prefer live data sources over scrapes; alarms only when actionable; static over Lambda.

## New app checklist (platform-aware)

1. Clone / copy an app template (e.g. Block Drop); keep `app-*` Cursor rules.
2. Fresh Terraform state bucket/keys; never reuse another app’s state keys.
3. App Cloudflare root = **DNS only**; add origin-verify secrets for new hosts in platform `shared-edge`.
4. App Grafana = dashboards/synthetics/optional CW scrape/GitHub DS only; do **not** recreate Infinity, the GitHub plugin, the shared CloudWatch DS (`cloudwatch-platform`), or the platform cost dashboard.
5. Document the app → platform dependency in the app’s ADR (mirror of platform ADR 0001).

Canonical decision records: [adr/0001-shared-edge-and-obs.md](adr/0001-shared-edge-and-obs.md), [adr/0002-platform-cost-dashboard.md](adr/0002-platform-cost-dashboard.md), [adr/0004-shared-cloudwatch-datasource.md](adr/0004-shared-cloudwatch-datasource.md), [adr/0005-aws-cost-guardrail.md](adr/0005-aws-cost-guardrail.md).
