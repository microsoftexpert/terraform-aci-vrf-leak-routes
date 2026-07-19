# ── Keystone: the inter-VRF leaked-subnet route ─────────────────────────────────
# The leaked-subnet route (leakInternalSubnet) is a relationship object in its own
# right: it re-advertises a bridge-domain/EPG subnet from its owning (source) VRF
# into one or more destination VRFs, without an L3Out or a full VRF merge. Its id
# is the Distinguished Name uni/tn-{tenant}/ctx-{vrf}/leakroutes/leakintsubnet-[{ip}].
# `ip` is immutable — a change forces a new route (it is encoded in the DN). The
# parent VRF is referenced through vrf_dn — the only parent attribute this classic
# (SDKv2) resource exposes in the live schema; there is no tenant_dn alternative to
# prefer.
resource "aci_vrf_leak_epg_bd_subnet" "this" {
  vrf_dn = var.vrf_dn
  ip     = var.leaked_subnet.ip

  # allow_l3out_advertisement is a "true"/"false" string in the provider; surfaced
  # here as bool for ergonomics and rendered below.
  allow_l3out_advertisement = var.leaked_subnet.allow_l3out_advertisement ? "true" : "false"

  # Metadata tail (this resource does not expose owner_key/owner_tag or the
  # annotations/tags lists in the live schema).
  annotation  = var.leaked_subnet.annotation
  name_alias  = var.leaked_subnet.name_alias
  description = var.leaked_subnet.description

  # Destination VRFs (classic nested block, nesting = set) — one leak_to block per
  # entry, rendered with a dynamic block keyed by destination VRF DN so inserting
  # or removing a destination never disturbs the others. Unlike a separate child
  # resource, leak_to is part of the keystone's own schema, not an independent
  # aci_* resource.
  dynamic "leak_to" {
    for_each = { for l in var.leaked_subnet.leak_to : l.vrf_dn => l }

    content {
      vrf_dn                    = leak_to.value.vrf_dn
      allow_l3out_advertisement = leak_to.value.allow_l3out_advertisement
    }
  }
}
