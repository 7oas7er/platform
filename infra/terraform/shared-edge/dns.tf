# Zone-apex CNAME → Homepage www (complements redirects.tf HTTP 301).
# Live console DNS brought under shared-edge SoT (monthly I2 2026-12-15).
# Attributes match live GET exactly (comment null / tags empty — omit both).

resource "cloudflare_dns_record" "apex_to_www" {
  zone_id = local.zone_id
  name    = var.zone_name
  type    = "CNAME"
  ttl     = 1 # automatic (required for proxied)
  content = "www.${var.zone_name}"
  proxied = true
}
