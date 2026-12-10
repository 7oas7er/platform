# Shared Infinity → Cloudflare GraphQL. Apps reference uid infinity-cloudflare only.
resource "grafana_data_source" "cloudflare_infinity" {
  provider = grafana.stack

  type = "yesoreyeram-infinity-datasource"
  name = "Cloudflare GraphQL"
  uid  = "infinity-cloudflare"

  json_data_encoded = jsonencode({
    auth_method = "bearerToken"
    allowedHosts = [
      "https://api.cloudflare.com",
      "https://api.cloudflare.com/client/v4/graphql",
    ]
  })

  secure_json_data_encoded = jsonencode({
    bearerToken = var.cloudflare_analytics_token
  })
}

# Inline + FX URL for platform cost dashboard — not for app traffic.
resource "grafana_data_source" "platform_infinity" {
  provider = grafana.stack

  type = "yesoreyeram-infinity-datasource"
  name = "Platform costs"
  uid  = "infinity-platform"

  json_data_encoded = jsonencode({
    auth_method = "none"
    allowedHosts = [
      # Canonical FX host (api.frankfurter.app 301s here; Infinity blocks redirect
      # unless the destination is allowlisted).
      "https://api.frankfurter.dev",
      "https://api.frankfurter.app",
      "https://api.github.com",
      "https://api.cloudflare.com",
    ]
  })
}

# AWS billing stays on Cloud Provider scrape → Prometheus (cloudwatch.tf).
# Live CloudWatch queries for app dashboards: shared DS uid cloudwatch-platform
# (cloudwatch_datasource.tf, ADR 0004).
