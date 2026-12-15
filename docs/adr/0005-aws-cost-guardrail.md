# 0005 — AWS cost guardrail (docs + agent rules)

- **Status:** accepted
- **Date:** 2026-12-10

## Context

AWS spend overran expectations with no written ceiling or checklist. Recurring drivers were continuous Grafana CloudWatch **GetMetricData** scrapes (nine jobs at 900s ≈ $10–18/mo) and CloudWatch **alarms** consuming most of the **10** free alarms. Credits masked invoices; design still needed a number and a stop-the-line rule for agents and PRs. Frank confirmed a **€10 / month** gross-usage target (credits excluded from the comparison).

## Decision

1. **Canonical doc:** [`docs/cost-guardrail.md`](../cost-guardrail.md) is the single source of truth for the monthly EUR target, free-tier flags (80%), estimate-before-always-on rule, cheap patterns, PR cost template, and agent “raise concern before implementing” rule.
2. **Confirmed target:** `TARGET_EUR_PER_MONTH = 10` — **€10 / month** total AWS usage across all projects, measured as gross `RECORD_TYPE=Usage` (**credits excluded**). Frank may approve more when benefits are clear; agents must flag designs that would very likely break €10/month and present the decision.
3. **No Terraform in this ADR’s first landing** — process and docs only; infra trims (scrapes, alarms) stay separate changes.
4. Agents and skills (periodic maintenance, new-app / gap template) must consult the guardrail before adding polling, scrapes, alarms, or always-on resources.

## Consequences

- PRs that can affect spend should include the cost-estimate block from the guardrail doc.
- Agents must propose cheaper options before implementing paths that could breach the target or free-tier 80% flags — even when the request asks for the costly option — and surface the spend decision to Frank when the path would very likely break €10/month.
- Changing the numeric target is a one-line edit in `docs/cost-guardrail.md` (plus optional preference sync); no new ADR required unless the *policy* changes.

## See also

- [cost-guardrail.md](../cost-guardrail.md)
- [0002-platform-cost-dashboard.md](0002-platform-cost-dashboard.md)
- [architecture.md](../architecture.md)
