# AWS + observability cost guardrail

Single source of truth for **spend targets**, **free-tier limits that matter**, and **agent/PR rules** across platform and app repos. Currency is **EUR** (same as the platform cost dashboard — ADR 0002).

## Monthly spend target

```text
TARGET_EUR_PER_MONTH = 10
```

The line above is the only editable target. Treat **€10 / month total AWS usage across all projects** as the ceiling for design and PR estimates. Comparison is **gross usage** (`RECORD_TYPE=Usage`): **credits are excluded** — do not subtract credits or treat a net-zero invoice as under target.

Frank may approve spending above €10/month when benefits are clear. Any design or situation that would **very likely break €10/month** must be pointed out to him with the decision it needs (cheaper option + whether to proceed anyway). Do not silently implement that path.

Flag when forecast or MTD usage is **trending over** this target, or when any free-tier counter below is at **≥ 80%** of its limit.

## Free-tier limits that matter

Flag at **80%** of any row. Limits are AWS Free Tier / Grafana Cloud Free defaults as of this doc; re-verify in console when auditing.

| Resource | Soft limit (flag @ 80%) | Why it bites here |
|----------|-------------------------|-------------------|
| CloudWatch **alarms** | **10** free alarms account-wide (`CW:AlarmMonitorUsage`) | Per-env alarm packs burned ~8.8 / 10; overage is billed |
| CloudWatch **GetMetricData** | Paid after free API allowance; Grafana scrapes dominate | 9 scrape jobs @ 900s ≈ **$10–18 / mo** historically; live panels do not need continuous scrape |
| Lambda | Free Tier request + GB-s; prefer static / no always-on | Always-on or chatty Lambdas add spend and alarms |
| Bedrock | No useful Free Tier for production models | DressMe token use is the main **variable** spike |
| Grafana Cloud Free | ~10k metric series, 50 GB logs / traces, short retention, few users, synthetic execution cap | Prefer Infinity + shared plugin; do not add a second APM SaaS |

Also watch: S3 request volume, Cost Explorer API calls, SES if leaving sandbox. Ignore noise that stays near €0 unless trending up.

## Hard rule — estimate before always-on cost

**Polling, scraping, alarms, and any new always-on resource need a monthly cost estimate first** (EUR + free-tier impact). Do not add or densify scrapes, alarms, NAT, always-on compute, or Bedrock call paths without that estimate and a cheaper alternative considered.

## Preferred cheap patterns

1. **Live data sources over scrapes** — query CloudWatch / Infinity / Billing on demand (or shared live DS) instead of per-app continuous Cloud Provider scrapes when panels do not need Prom history.
2. **Alarms only where actionable** — page on user-visible failure, not vanity metrics; share account-wide budget carefully (10 free).
3. **Static over Lambda** — prefer S3/CloudFront static sites; add Lambda only when the product needs it.
4. Keep scrape interval at **900s** when a scrape must stay (Cloud Provider rejects 3600s); never “fix” dark panels by returning to 300s.
5. Prefer one shared scrape / shared DS over N overlapping per-app jobs that rediscover the same distributions.

## PR cost-estimate template

Paste into the PR body (or a short comment) whenever the change can affect AWS or Grafana Free spend:

```markdown
### Cost estimate
- **Estimated monthly cost (EUR):** …
- **Free-tier impact:** (alarms used / 10, GMD/scrape change, Lambda, Bedrock, Grafana series/synthetics) …
- **Cheaper alternative considered:** … (or “n/a — no spend impact”)
```

Doc-only / no-infra PRs may mark the block `n/a`.

## Agent rule

If a request (including an explicit ask for the costly option) **could push spend past `TARGET_EUR_PER_MONTH` or ≥ 80% of a free-tier limit**, **raise the concern and propose a cheaper option before implementing**. Do not silently implement the expensive path. Point at this file and the editable target line. When a design would **very likely break €10/month**, tell Frank and present the decision (cheaper option vs approve higher spend) before implementing.

## Standing checks

- Periodic maintenance: compare Cost Explorer + platform **Costs (EUR)** dashboard, alarm count vs 10, GetMetricData, Bedrock vs this doc; report only when above 80% or trending over target.
- New apps / template gaps: bake the estimate rule and cheap patterns into first Grafana/AWS design (live DS over scrapes; alarm budget).

## See also

- [ADR 0005 — AWS cost guardrail](adr/0005-aws-cost-guardrail.md)
- [ADR 0002 — Platform cost dashboard (EUR)](adr/0002-platform-cost-dashboard.md)
- [architecture.md](architecture.md)
- Grafana: platform `shared-obs` **Platform — Costs (EUR)**
