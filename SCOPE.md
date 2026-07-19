# SCOPE.md — terraform-aci-vrf-leak-routes

## Design intent

This is an **aggregation** module: its single resource, the inter-VRF leaked-subnet route
(`aci_vrf_leak_epg_bd_subnet`, class `leakInternalSubnet`, DN
`uni/tn-{tenant}/ctx-{vrf}/leakroutes/leakintsubnet-[{ip}]`), is itself a relationship object rather than a
hierarchical container. It re-advertises one bridge-domain/EPG subnet from its owning (source) VRF into one
or more destination VRFs named in its own `leak_to` block, so endpoints in those other VRFs can reach the
subnet without a shared L3Out or a full VRF merge. There is nothing meaningful to build under this object —
the destination-VRF bindings are part of its own schema (`leak_to`, a classic nested block), not a separate
child resource — so this module has exactly one resource and no `for_each` child collection.

## In scope

- `aci_vrf_leak_epg_bd_subnet.this` — the leaked-subnet route (single keystone), including its visibility
  posture (`allow_l3out_advertisement`), the metadata tail (`annotation`, `name_alias`, `description`), and
  the destination VRFs rendered as `leak_to` classic nested blocks (dynamic, keyed by destination VRF DN).

## Out of scope / consumed by DN

- The parent (source) VRF (`vrf_dn`) — owned by `terraform-aci-vrf`, consumed as this route's `vrf_dn`.
- Every destination VRF named in `leaked_subnet.leak_to[*].vrf_dn` — owned by `terraform-aci-vrf` (possibly in a
  different tenant) and consumed **by DN**, never created here.
- The bridge domain or EPG that owns the subnet being leaked — owned by `terraform-aci-bridge-domain` /
  `terraform-aci-application-epg`; this module does not create or reference that subnet's own `aci_subnet`
  object, it only republishes the same prefix into other VRFs.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `vrf_dn` | string (DN) | terraform-aci-vrf (the source VRF) |
| `leaked_subnet` | object({...}) | caller (subnet prefix + advertisement posture + metadata + `leak_to` destinations, each `vrf_dn` from terraform-aci-vrf) |

## 🔑 Required APIC Roles & Privileges

- Role `tenant-admin` (or a custom role with **tenant-networking** write privilege) scoped to the source
  VRF's tenant security domain, to create/modify the leaked-subnet route.
- **Read** on every destination VRF named in `leak_to`, including in a peer tenant if the destination VRF
  lives outside the source tenant.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) with the provider configured and authenticated by the caller (never in this
  module); in production, `insecure = false` with proper CA trust.
- The source VRF (`vrf_dn`) exists.
- Every destination VRF named in `leak_to` exists so the provider's DN validation passes — inter-VRF route
  leaking requires both VRFs to already be present, whether in the same tenant or a peer tenant.
- Fabric-side inter-VRF (and, where used, inter-tenant) route leaking is a supported configuration on the
  target APIC/Cloud APIC release compatible with the `~> 2.20` provider.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Leaked-subnet route DN (`uni/tn-{tenant}/ctx-{vrf}/leakroutes/leakintsubnet-[{ip}]`) | audits / downstream reference |
| `ip` | Leaked subnet prefix | composition / audit |
| `leaked_to_vrf_dns` | List of destination VRF DNs this subnet is leaked to | audits / downstream reference |

## Provider gotchas

- `leaked_subnet.ip` is immutable (force-new) — it is encoded in the DN, so changing the leaked prefix
  replaces the route.
- The parent is wired through `vrf_dn` — the only parent attribute `aci_vrf_leak_epg_bd_subnet` exposes in
  the live provider schema; there is no `tenant_dn` alternative to prefer.
- `aci_vrf_leak_epg_bd_subnet` is a classic (SDKv2) resource: `leak_to` is a repeatable nested block
  (`nesting = set`), not a typed `relation_to_*` attribute — this module renders it with a `dynamic "leak_to"`
  block keyed by destination VRF DN rather than a separate child resource.
- `allow_l3out_advertisement` (top-level) is a `"true"`/`"false"` string in the provider; the module surfaces
  it as a `bool` and renders it. `leak_to[*].allow_l3out_advertisement` is a **separate**, three-valued
  string (`false` / `true` / `inherit`) confirmed against the live provider schema — it is not the same
  field and is not coerced from a bool.
- For Cloud APIC / Cloud Network Controller destinations, `leak_to[*].allow_l3out_advertisement` must be set
  to `"true"` rather than left at the `"inherit"` default — the provider documents this as a hard requirement
  for that platform, not merely a recommendation.
- Every `leak_to` entry must target a distinct destination VRF DN — the provider models `leak_to` as a set,
  so a duplicate destination collapses silently rather than producing two bindings; this module validates
  uniqueness at plan time.
- This resource carries no `owner_key` / `owner_tag` and no `annotations` / `tags` lists in the live schema —
  only `annotation`, `name_alias`, and `description` are modeled here.
- `validate_relation_dn` (provider default `true`) fails apply if a `leak_to[*].vrf_dn` destination does not
  exist — fix the missing VRF rather than disabling validation.

## Design decisions

- Per this module suite's aggregation convention, the single resource is the relationship object itself
  (`aci_vrf_leak_epg_bd_subnet.this`); its destination-VRF bindings are the provider's own `leak_to` nested
  block rather than a separate `for_each` child resource, since the live schema does not expose one.
- Per this suite's secure-by-default convention, the minimal call leaves the leaked subnet unadvertised out
  an L3Out in the source VRF (`allow_l3out_advertisement = false`) and lets every destination inherit that
  posture (`leak_to[*].allow_l3out_advertisement = "inherit"`) rather than forcing public visibility.
- Per this suite's type-is-the-contract convention, the subnet prefix is validated as CIDR, every `leak_to`
  destination DN is validated against the VRF DN shape, the enum is validated against values confirmed live
  against the provider schema, and destination DNs are validated unique at plan time.
- Per this suite's identity convention, the route `id` (its DN) is emitted first, followed by the leaked
  prefix and the list of destination VRF DNs, for downstream reference and audit.
