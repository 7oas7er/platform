# shared-edge — zone rulesets for 7oas7er.com

Owns the only zone rulesets for origin-verify, cache, redirects, rate-limit, and zone
HTTPS/TLS settings (SSL Full strict, Always Use HTTPS, HSTS, min TLS 1.2, DNSSEC),
HTTP/3 and Smart Tiered Cache (SoT **off** — enable later recommended), security
toggles (leaked-credentials detection; optional Bot Fight Mode default off), the
**apex CNAME → www**, plus zone **email auth** (SPF / DMARC) and optional
**Cloudflare Email Routing** (inbound forward — not mailbox hosting).

Cloudflare zone plan is **Pro Website** (`plan.legacy_id=pro`). Rate-limit and
related knobs stay Free-compatible so rules remain portable.

App repos must manage **DNS only** for app hosts (Block Drop / Netrunner / DressMe /
Homepage / FUBoot Tours / long-way-home Cloudflare roots). Apex email TXT/MX and the
apex→www CNAME live here.

### Adding long-way-home hosts (local apply)

After merging this ruleset change, fill **local** `terraform.tfvars` (gitignored) from the
app’s AWS `origin_verify_secret` values — do **not** invent or commit secrets:

| Hostname | Variable | Must match |
|----------|----------|------------|
| `longwayhome-stg.7oas7er.com` | `longwayhome_stg_origin_verify_secret` | `7oas7er/long-way-home` `envs/stg` `origin_verify_secret` |
| `longwayhome.7oas7er.com` | `longwayhome_prod_origin_verify_secret` | `7oas7er/long-way-home` `envs/prod` `origin_verify_secret` |

If prod AWS is not applied yet, still set `longwayhome_prod_origin_verify_secret` to the
value you will use in `envs/prod` (generate once; reuse on prod apply). Plan should only
add the two transform rules + one cache rule (no ruleset replace/`-/+`). Then:

```bash
export AWS_PROFILE=7oas7er-terraform   # or 7oas7er if that is your local convention
export CLOUDFLARE_API_TOKEN=…
cd infra/terraform/shared-edge
terraform plan
terraform apply
```

App Cloudflare DNS and Access stay in `7oas7er/long-way-home` (DNS root + Zero Trust
dashboard docs) — not in this root.

## Apply (local)

```bash
export AWS_PROFILE=7oas7er-terraform
export CLOUDFLARE_API_TOKEN=…   # Transform Rules, Cache Rules, WAF, Redirects, Zone Settings, DNS, Bot Management, Page Shield; + Email Routing Addresses/Rules Write when enabling routing
cd infra/terraform/shared-edge
terraform init
terraform plan
terraform apply
```

`imports.tf` adopts live HTTP/3, Smart Tiered Cache, and the apex→www CNAME on the
first local plan/apply (import-only when config matches). For other settings already
set in the dashboard, import before the first apply:

```bash
ZONE=701810fff825f90c0eea671970a0cc9e
terraform import cloudflare_zone_setting.always_use_https "${ZONE}/always_use_https"
terraform import cloudflare_zone_setting.min_tls_version "${ZONE}/min_tls_version"
terraform import cloudflare_zone_setting.security_header "${ZONE}/security_header"
terraform import cloudflare_zone_dnssec.zone "${ZONE}"
```

HTTP/3 and Smart Tiered Cache are managed **off** to match live. Recommendation:
enable both later (better latency / cache hit rate) in a deliberate change — do not
flip them in a drive-by apply.

### After apply — DNSSEC DS at registrar

`terraform apply` turns on Cloudflare zone signing. Confirm the **DS** record is
published at the domain registrar (often automatic when Cloudflare is registrar).
Print the DS Cloudflare expects:

```bash
terraform output dnssec_ds
```

Incomplete DS = little benefit; a wrong cutover can break resolution. Confirm
nameservers are Cloudflare before enabling.

### After apply — Client-side security (Page Shield)

There is **no** official `cloudflare_page_shield` zone-enable resource yet
([provider issue #7006](https://github.com/cloudflare/terraform-provider-cloudflare/issues/7006)).
Enable continuous script monitoring once per zone (idempotent):

```bash
# from repo root, after CLOUDFLARE_API_TOKEN is set
./tools/enable-client-side-security
# or:
curl -sS -X PUT "https://api.cloudflare.com/client/v4/zones/${ZONE_ID:-701810fff825f90c0eea671970a0cc9e}/page_shield" \
  -H "Authorization: Bearer ${CLOUDFLARE_API_TOKEN}" \
  -H "Content-Type: application/json" \
  -d '{"enabled":true,"use_cloudflare_reporting_endpoint":true}'
```

### Bot Fight Mode

Defaults **off** (`enable_bot_fight_mode = false`; resource `count=0`). Live value was
unreadable on the 2026-12-15 I2 pass (API 403 — token lacks Bot Management Read);
SoT stays off until a widened token can confirm. Do not flip on without checking
Grafana synthetics, curl probes, and `/api/scores` — BFM is zone-wide and cannot be
skipped with WAF rules on lower plans.

### Email auth + optional Email Routing

Defaults: apex SPF `v=spf1 -all`, DMARC `p=none` (optional `dmarc_rua`), **no MX**,
routing **off**. No custom DKIM until a real outbound sender exists (inbound
routing alone does not need one).

**Enable routing (short path):**

1. Put `cloudflare_account_id`, `email_routing_destination` (real external inbox —
   placeholder only in `terraform.tfvars.example`), and `enable_email_routing = true`
   in **local** `terraform.tfvars` (never commit secrets / personal addresses you
   want private).
2. `terraform apply` — creates Email Routing DNS (MX + routing SPF), destination
   address, and catch-all / custom rules.
3. **Verify destination:** open Cloudflare’s verification email → Status Verified
   (`terraform output email_routing_destination_verified`).
4. Send a test to a `@7oas7er.com` address; confirm it arrives at the destination.

Token needs **Email Routing Addresses** + **Email Routing Rules** Write (plus
existing DNS / Zone Settings). After reports look clean, harden DMARC
`p=none` → `quarantine` → `reject` in `email.tf`.

See [docs/MIGRATION.md](../../../docs/MIGRATION.md) to import from Block Drop state.
