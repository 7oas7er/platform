# Adopt live Cloudflare objects that already match config (no behaviour change).
# First local plan/apply after merge is import-only for these addresses; CI is
# validate-only (-backend=false) and does not execute imports.

import {
  to = cloudflare_zone_setting.http3
  id = "701810fff825f90c0eea671970a0cc9e/http3"
}

import {
  to = cloudflare_tiered_cache.smart
  id = "701810fff825f90c0eea671970a0cc9e"
}

import {
  to = cloudflare_dns_record.apex_to_www
  id = "701810fff825f90c0eea671970a0cc9e/750bfb1a34fd78d77375b63abb582da6"
}
