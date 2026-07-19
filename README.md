# 💙 Cisco ACI **VRF Leak Routes** Terraform Module

> Manage a Cisco ACI **inter-VRF leaked-subnet route** — class `leakInternalSubnet`, DN
> `uni/tn-{tenant}/ctx-{vrf}/leakroutes/leakintsubnet-[{ip}]` — as a typed, secure-by-default aggregation
> building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-aggregation-8957E5)
![Resources](https://img.shields.io/badge/resources-1-2E7D32)

## 🧩 Overview

This module manages a single ACI inter-VRF leaked-subnet route as one coherent, secure-by-default unit:

- 🌉 **The leaked-subnet route** (`aci_vrf_leak_epg_bd_subnet.this`) — re-advertises a bridge-domain/EPG
  subnet from its owning (source) VRF into one or more destination VRFs, addressed by the Distinguished Name
  `uni/tn-{tenant}/ctx-{vrf}/leakroutes/leakintsubnet-[{ip}]`.
- 🔀 **Destination VRFs** (`leaked_subnet.leak_to`) — the provider's own classic nested block (`nesting =
  set`), rendered with a `dynamic "leak_to"` block keyed by destination VRF DN so adding one destination
  never disturbs the others. Not a separate child resource — the live schema keeps it inside the keystone.
- 🔒 **Private by default** — the subnet is not advertised out an L3Out in the source VRF, and every
  destination inherits the source's own advertisement posture rather than forcing public visibility.
- 🏷️ **The ACI metadata tail (where the schema supports it)** — `annotation` (preserved as
  `orchestrator:terraform`), `name_alias`, and `description`.
- 🔑 **Scope, not credentials** — the source VRF DN is a required input and destination VRFs are consumed by
  DN; authentication and the APIC URL are the caller's provider concern and are never module variables.

> 💡 **Why it matters:** inter-VRF route leaking lets a shared-services subnet, a security-inspection
> segment, or a common DNS/NTP range stay reachable from another VRF without merging the two VRFs' address
> spaces or standing up a full L3Out hairpin. Modeling the leaked route as its own aggregation unit keeps
> that cross-VRF exception explicit, reviewable, and easy to remove without touching either VRF's own
> configuration.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  apic["Cisco APIC fabric (provider auth, out of band)"]:::ext
  srcvrf["terraform-aci-vrf (source VRF)"]:::sib
  dstvrf["terraform-aci-vrf (destination VRF, same or peer tenant)"]:::sib
  bd["terraform-aci-bridge-domain (owns the real subnet)"]:::sib
  lr["terraform-aci-vrf-leak-routes (this module)"]:::this
  li["aci_vrf_leak_epg_bd_subnet - class leakInternalSubnet - DN uni/tn-{t}/ctx-{v}/leakroutes/leakintsubnet-[ip]"]:::keystone

  apic -->|"provider configured by caller"| lr
  srcvrf -->|"vrf_dn"| lr
  lr -->|"manages"| li
  lr -.->|"leaked_subnet.leak_to[*].vrf_dn"| dstvrf
  bd -.->|"same subnet prefix, referenced by value only"| lr

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

This module hangs off the source VRF, not the tenant or a bridge domain directly — `terraform-aci-vrf` creates
the source VRF and this module takes its `id` as `vrf_dn`. The destination VRF(s) named in
`leaked_subnet.leak_to` are also `terraform-aci-vrf` instances (possibly in a peer tenant), consumed **by DN**,
never created here. The bridge domain that owns the real `aci_subnet` for the same prefix is a soft
reference only — this module republishes the prefix by value; it never creates or reads the BD's own subnet
object.

## 🧬 What this module builds

```mermaid
graph TD
  vd["vrf_dn (required parent, the source VRF)"]:::in
  ip["leaked_subnet.ip (required, immutable)"]:::in
  post["leaked_subnet.allow_l3out_advertisement"]:::in
  meta["leaked_subnet.annotation / name_alias / description"]:::in
  lt["leaked_subnet.leak_to (list, classic nested block)"]:::in
  this["aci_vrf_leak_epg_bd_subnet.this (keystone, leakInternalSubnet)"]:::this
  oid["output: id (DN uni/tn-{t}/ctx-{v}/leakroutes/leakintsubnet-[ip])"]:::out
  oip["output: ip"]:::out
  odst["output: leaked_to_vrf_dns"]:::out

  vd --> this
  ip --> this
  post --> this
  meta --> this
  lt -->|"dynamic leak_to block"| this
  this --> oid
  this --> oip
  lt --> odst

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_vrf_leak_epg_bd_subnet` | `this` | 1 (keystone) | The inter-VRF leaked-subnet route (`leakInternalSubnet`); `leak_to` destinations are a nested block within it, not a separate resource. |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | `vrf_dn` — the parent (source) VRF DN (required). |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`leaked_subnet.ip` is immutable.** It is encoded in the DN (`.../leakintsubnet-[{ip}]`); changing it
  forces replacement of the route.
- ℹ️ **The parent is `vrf_dn`, not a tenant DN.** `aci_vrf_leak_epg_bd_subnet` exposes no `tenant_dn` /
  `parent_dn` alternative in the live schema — `vrf_dn` is the only parent attribute.
- ℹ️ **Classic (SDKv2) resource with a nested-block relation, not a typed `relation_to_*`.** `leak_to` is a
  repeatable block (`nesting = set`) inside the keystone's own schema, not a separate `aci_*` resource — this
  module renders it with a `dynamic "leak_to"` block keyed by destination VRF DN.
- ⚠️ **Two distinct `allow_l3out_advertisement` fields.** The top-level field is a `"true"`/`"false"` string
  (surfaced here as `bool`); the `leak_to[*]` field is a **separate**, three-valued string confirmed live
  against the provider's own validator: `false` / `true` / `inherit`. They are not interchangeable and are
  not derived from one another.
- ⚠️ **Cloud APIC / Cloud Network Controller requires `leak_to[*].allow_l3out_advertisement = "true"`.** The
  provider documents this as a hard requirement for that platform — leaving the `"inherit"` default is only
  correct for on-premises APIC destinations.
- ⚠️ **`leak_to` destinations must be unique.** The provider models `leak_to` as a set keyed by its own
  content; a duplicate destination VRF DN collapses rather than producing two bindings. This module validates
  uniqueness at plan time so the mistake surfaces before apply.
- ℹ️ **No `owner_key` / `owner_tag` and no `annotations` / `tags` lists** in the live schema — only
  `annotation`, `name_alias`, and `description` are modeled here.
- ⚠️ **`validate_relation_dn`** (provider default `true`) fails apply if a `leak_to[*].vrf_dn` destination
  does not exist — fix the missing VRF rather than disabling validation.

## 🔑 Required APIC Roles & Privileges

- Role `tenant-admin` (or a custom role with **tenant-networking** write privilege) scoped to the source
  VRF's tenant security domain, to create/modify the leaked-subnet route.
- **Read** on every destination VRF named in `leak_to`, including in a peer tenant if a destination VRF
  lives outside the source tenant.

The module never sees a credential — authentication is a provider/caller concern supplied out of band.

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the
  provider configured and authenticated by the caller.
- In production, the provider should be configured with `insecure = false` and proper CA trust.
- The source VRF (`vrf_dn`) exists.
- Every destination VRF named in `leak_to` exists — inter-VRF (and, where used, inter-tenant) route leaking
  requires both VRFs to already be present — so the provider's DN validation passes.
- The target APIC / Cloud APIC release supports inter-VRF route leaking for the platform in use.

## 📁 Module Structure

```
terraform-aci-vrf-leak-routes/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # vrf_dn, leaked_subnet (incl. leak_to) — deeply typed, secure defaults
├── main.tf          # aci_vrf_leak_epg_bd_subnet.this (keystone) + dynamic "leak_to" block
├── outputs.tf        # id (the DN) first, then ip, leaked_to_vrf_dns
├── README.md         # this document
├── SCOPE.md          # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE           # MIT
└── .gitignore        # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "leak_shared_dns" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-leak-routes.git?ref=v1.0.0"

  vrf_dn = module.shared_services_vrf.id

  leaked_subnet = {
    ip = "10.100.0.0/24"
    leak_to = [
      { vrf_dn = module.app_vrf.id }
    ]
  }
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `vrf_dn` | `string` (DN) | `terraform-aci-vrf` (the source VRF) |
| `leaked_subnet` | `object({...})` | caller (subnet prefix + advertisement posture + metadata + `leak_to` destinations, each `vrf_dn` from `terraform-aci-vrf`) |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Leaked-subnet route DN (`uni/tn-{tenant}/ctx-{vrf}/leakroutes/leakintsubnet-[{ip}]`) — primary reference | audits / downstream reference |
| `ip` | Leaked subnet prefix | composition / audit |
| `leaked_to_vrf_dns` | List of destination VRF DNs this subnet is leaked to | audits / downstream reference |

## 📚 Example Library

<details><summary><strong>1 · Minimal — leak a subnet into one destination VRF</strong></summary>

```hcl
module "leak_shared_dns" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-leak-routes.git?ref=v1.0.0"

  vrf_dn = module.shared_services_vrf.id

  leaked_subnet = {
    ip = "10.100.0.0/24"
    leak_to = [
      { vrf_dn = module.app_vrf.id }
    ]
  }
}
```

> 💡 The minimal call creates the route with the secure defaults: `allow_l3out_advertisement = false` on the
> source side, and the destination inherits that posture (`"inherit"`). `annotation` is preserved as
> `orchestrator:terraform`.
</details>

<details><summary><strong>2 · Fan-out to multiple destination VRFs</strong></summary>

```hcl
module "leak_shared_dns" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-leak-routes.git?ref=v1.0.0"

  vrf_dn = module.shared_services_vrf.id

  leaked_subnet = {
    ip = "10.100.0.0/24"
    leak_to = [
      { vrf_dn = module.app_vrf.id },
      { vrf_dn = module.web_vrf.id },
      { vrf_dn = module.db_vrf.id },
    ]
  }
}
```

> 💡 Each `leak_to` entry is rendered from a `dynamic` block keyed by destination VRF DN, so adding a fourth
> consumer VRF never disturbs the first three.
</details>

<details><summary><strong>3 · Advertise the subnet out an L3Out in the source VRF</strong></summary>

```hcl
module "leak_and_advertise" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-leak-routes.git?ref=v1.0.0"

  vrf_dn = module.shared_services_vrf.id

  leaked_subnet = {
    ip                        = "10.100.0.0/24"
    allow_l3out_advertisement = true
    leak_to = [
      { vrf_dn = module.app_vrf.id }
    ]
  }
}
```

> ℹ️ `allow_l3out_advertisement = true` on `leaked_subnet` makes the subnet externally advertisable from the
> **source** VRF's own L3Out — a separate concern from whether each destination VRF advertises it further.
</details>

<details><summary><strong>4 · Cloud Network Controller destination — explicit "true" required</strong></summary>

```hcl
module "leak_to_cloud" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-leak-routes.git?ref=v1.0.0"

  vrf_dn = module.onprem_shared_vrf.id

  leaked_subnet = {
    ip = "10.100.0.0/24"
    leak_to = [
      {
        vrf_dn                    = module.cloud_vrf.id
        allow_l3out_advertisement = "true"
      }
    ]
  }
}
```

> ⚠️ The provider documents `leak_to[*].allow_l3out_advertisement = "true"` as a hard requirement for Cloud
> APIC / Cloud Network Controller destinations — the `"inherit"` default is only correct for on-premises
> APIC destinations.
</details>

<details><summary><strong>5 · Explicit "false" override for one destination in a fan-out</strong></summary>

```hcl
module "leak_mixed_posture" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-leak-routes.git?ref=v1.0.0"

  vrf_dn = module.shared_services_vrf.id

  leaked_subnet = {
    ip = "10.100.0.0/24"
    leak_to = [
      { vrf_dn = module.app_vrf.id, allow_l3out_advertisement = "inherit" },
      { vrf_dn = module.dmz_vrf.id, allow_l3out_advertisement = "false" },
    ]
  }
}
```

> 💡 `allow_l3out_advertisement` is set per destination — the DMZ VRF can be pinned to `"false"` even while
> other destinations inherit the source's posture.
</details>

<details><summary><strong>6 · Fully-annotated route (name alias and description)</strong></summary>

```hcl
module "leak_shared_dns" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-leak-routes.git?ref=v1.0.0"

  vrf_dn = module.shared_services_vrf.id

  leaked_subnet = {
    ip          = "10.100.0.0/24"
    name_alias  = "shared-dns-leak"
    description = "Leaks the shared DNS/NTP subnet into app-tier VRFs"
    leak_to = [
      { vrf_dn = module.app_vrf.id }
    ]
  }
}
```

</details>

<details><summary><strong>7 · Leak into a peer tenant's VRF</strong></summary>

```hcl
module "leak_cross_tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-leak-routes.git?ref=v1.0.0"

  vrf_dn = module.shared_services_vrf.id # tenant "shared-svcs"

  leaked_subnet = {
    ip = "10.100.0.0/24"
    leak_to = [
      { vrf_dn = "uni/tn-partner-prod/ctx-partner-vrf" } # a VRF in a different tenant
    ]
  }
}
```

> ℹ️ `leak_to[*].vrf_dn` accepts any VRF DN of the form `uni/tn-{tenant}/ctx-{name}` — the destination VRF
> does not have to live in the same tenant as the source.
</details>

<details><summary><strong>8 · Many leaked-subnet routes from one definition (caller-side for_each)</strong></summary>

```hcl
locals {
  leaked_subnets = {
    "shared-dns" = { ip = "10.100.0.0/24" }
    "shared-ntp" = { ip = "10.100.1.0/24" }
  }
}

module "leak_routes" {
  source   = "git::https://github.com/microsoftexpert/terraform-aci-vrf-leak-routes.git?ref=v1.0.0"
  for_each = local.leaked_subnets

  vrf_dn = module.shared_services_vrf.id

  leaked_subnet = merge(each.value, {
    leak_to = [{ vrf_dn = module.app_vrf.id }]
  })
}

output "leaked_route_dns" {
  value = { for k, m in module.leak_routes : k => m.id }
}
```

> 💡 Instantiate the module with `for_each` to manage a fleet of leaked-subnet routes from the same source
> VRF from a single, auditable map.
</details>

<details><summary><strong>9 · Leaking subnets from two different source VRFs</strong></summary>

```hcl
locals {
  source_leaks = {
    "shared" = { vrf_dn = module.shared_services_vrf.id, ip = "10.100.0.0/24" }
    "mgmt"   = { vrf_dn = module.mgmt_vrf.id, ip = "10.200.0.0/24" }
  }
}

module "leak_routes" {
  source   = "git::https://github.com/microsoftexpert/terraform-aci-vrf-leak-routes.git?ref=v1.0.0"
  for_each = local.source_leaks

  vrf_dn = each.value.vrf_dn
  leaked_subnet = {
    ip      = each.value.ip
    leak_to = [{ vrf_dn = module.app_vrf.id }]
  }
}
```

> ℹ️ A leaked-subnet route belongs to exactly one source VRF; leaking from two different VRFs into the same
> destination requires two module instances, each with its own `vrf_dn`.
</details>

<details><summary><strong>10 · Reading outputs for downstream wiring</strong></summary>

```hcl
module "leak_shared_dns" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-leak-routes.git?ref=v1.0.0"
  vrf_dn = module.shared_services_vrf.id
  leaked_subnet = {
    ip      = "10.100.0.0/24"
    leak_to = [{ vrf_dn = module.app_vrf.id }]
  }
}

output "leak_route_dn"      { value = module.leak_shared_dns.id }                # uni/tn-.../ctx-.../leakroutes/leakintsubnet-[10.100.0.0/24]
output "leak_route_prefix"  { value = module.leak_shared_dns.ip }
output "leak_route_targets" { value = module.leak_shared_dns.leaked_to_vrf_dns }
```

</details>

<details><summary><strong>11 · Wiring the source VRF DN explicitly</strong></summary>

```hcl
module "shared_services_vrf" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-vrf.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  vrf       = { name = "shared-svcs-vrf" }
}

module "leak_shared_dns" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-leak-routes.git?ref=v1.0.0"
  vrf_dn = module.shared_services_vrf.id # <-- the source VRF's DN becomes vrf_dn

  leaked_subnet = {
    ip      = "10.100.0.0/24"
    leak_to = [{ vrf_dn = module.app_vrf.id }]
  }
}
```

</details>

<details><summary><strong>12 · Least-privilege operating model (documentation variant)</strong></summary>

```hcl
# Configure the provider with a login scoped to tenant-networking management only —
# not a fabric-wide admin — for day-2 route-leak changes.
provider "aci" {
  # username    = "svc-tenant-admin"   # a tenant-admin role, write-scoped to
  #                                     # the source VRF's tenant security domain
  # private_key = var.apic_private_key  # signature auth avoids login-rate limits
  # cert_name   = "terraform-cert"
  # url         = "https://apic.example.com"
  # insecure    = false
}

module "leak_shared_dns" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-leak-routes.git?ref=v1.0.0"
  vrf_dn = module.shared_services_vrf.id
  leaked_subnet = {
    ip      = "10.100.0.0/24"
    leak_to = [{ vrf_dn = module.app_vrf.id }]
  }
}
```

> 🔒 Prefer signature-based (X.509) auth for automation to avoid APIC login-rate thresholds. Read access to
> the destination VRF's tenant is still required even under a write-scoped source-tenant login.
</details>

<details><summary><strong>13 · 🏗️ End-to-end composition — tenant → two VRFs → bridge domain → leaked-subnet route</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) The keystone tenant.
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod" }
}

# 2) The source VRF, holding the shared-services subnet.
module "shared_services_vrf" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-vrf.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  vrf       = { name = "shared-svcs-vrf" }
}

# 3) The destination VRF that needs reachability to the shared subnet.
module "app_vrf" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-vrf.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  vrf       = { name = "app-vrf" }
}

# 4) The bridge domain (and its real subnet) that lives in the source VRF.
module "shared_bd" {
  source        = "git::https://github.com/microsoftexpert/terraform-aci-bridge-domain.git?ref=v1.0.0"
  tenant_dn     = module.tenant.id
  bridge_domain = { name = "shared-svcs-bd", relation_to_vrf = { vrf_name = "shared-svcs-vrf" } }
  subnets       = { "10.100.0.1/24" = { ip = "10.100.0.1/24" } }
}

# 5) Leak that same subnet from the source VRF into the app VRF.
module "leak_shared_dns" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-leak-routes.git?ref=v1.0.0"
  vrf_dn = module.shared_services_vrf.id

  leaked_subnet = {
    ip          = "10.100.0.0/24"
    name_alias  = "shared-dns-leak"
    description = "Leaks the shared DNS/NTP subnet into the app VRF"
    leak_to = [
      { vrf_dn = module.app_vrf.id }
    ]
  }
}

output "leak_route_dn" { value = module.leak_shared_dns.id }
```

> 🏗️ One tenant and two VRFs in; the shared-services subnet becomes reachable from the app VRF without
> merging the two VRFs or standing up a dedicated L3Out hairpin between them. The bridge domain's own subnet
> (`module.shared_bd`) and the leaked-subnet prefix are kept in sync by the caller — this module republishes
> the prefix by value, it does not read the BD's subnet object.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `vrf_dn` | `string` | ✅ | — | DN of the parent (source) VRF. |
| `leaked_subnet` | `object({...})` | ✅ | — | The leaked-subnet route: `ip` (required, immutable) plus advertisement posture, metadata, and `leak_to` destinations. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "vrf_dn" {
  type = string
  # validation: must match uni/tn-{tenant}/ctx-{name}
}

variable "leaked_subnet" {
  type = object({
    ip                        = string                                     # REQUIRED, immutable (force-new), CIDR notation
    allow_l3out_advertisement = optional(bool, false)                      # advertise out an L3Out in the source VRF
    annotation                = optional(string, "orchestrator:terraform")
    name_alias                = optional(string, null)
    description               = optional(string, null)
    leak_to = optional(list(object({                                      # classic nested block (nesting = set)
      vrf_dn                    = string                                  # REQUIRED, destination VRF DN
      allow_l3out_advertisement = optional(string, "inherit")             # false | true | inherit
    })), [])
  })
  # validation: ip is CIDR; leak_to[*].vrf_dn matches VRF DN shape and is unique;
  #             leak_to[*].allow_l3out_advertisement is one of false | true | inherit
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Leaked-subnet route Distinguished Name (`uni/tn-{tenant}/ctx-{vrf}/leakroutes/leakintsubnet-[{ip}]`) | Primary reference for audits. |
| `ip` | Leaked subnet prefix | For composition / audit. |
| `leaked_to_vrf_dns` | List of destination VRF DNs this subnet is leaked to | Downstream reference / audit. |

## 🧠 Architecture Notes

- **One keystone, no separate child collection.** `aci_vrf_leak_epg_bd_subnet.this` is the single resource;
  destination VRFs are rendered from the provider's own `leak_to` nested block via a `dynamic` block, not a
  distinct `aci_*` resource — the live schema does not expose one, so this module does not invent one.
- **The relationship object *is* the keystone.** Unlike composite modules where children are meaningless on
  their own, here the keystone itself is the cross-VRF relationship — there is nothing else to attach.
- **Two distinct advertisement fields.** `leaked_subnet.allow_l3out_advertisement` (bool → `"true"`/`"false"`)
  governs the source VRF's own L3Out visibility; `leak_to[*].allow_l3out_advertisement` (three-valued string)
  governs each destination independently. The module keeps these separate rather than collapsing them into
  one setting.
- **Set semantics on `leak_to`.** Because the provider treats `leak_to` as a set, this module keys the
  `dynamic` block by destination VRF DN and validates uniqueness at plan time, so a caller mistake surfaces
  before apply rather than silently dropping a duplicate.
- **Secure by omission.** The minimal call leaves the subnet unadvertised out an L3Out and lets every
  destination inherit the source's posture — nothing permissive is created by default.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `leaked_subnet.allow_l3out_advertisement` | `false` — not advertised out an L3Out in the source VRF | Set `true` to make the subnet externally advertisable from the source. |
| `leak_to[*].allow_l3out_advertisement` | `"inherit"` — each destination follows the source's posture | Set `"true"` or `"false"` explicitly per destination (`"true"` is required for Cloud Network Controller). |
| `annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker; do not blank it. |
| `leak_to` | `[]` — no destination created unless declared | Populate the list explicitly; a route with no destination leaks nowhere. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — this module carries no secret material. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a
  sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply
  happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves the `leaked_subnet` object type, runs every
  `validation` block (CIDR shape, `leak_to[*].vrf_dn` DN shape and uniqueness, the three-valued enum), and
  confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): DN validation of
  every `leak_to[*].vrf_dn` destination (server-side `validate_relation_dn`), APIC-side route-leaking
  reachability checks, and the computed DN returned as `id`.

## 💬 Example Output

```text
$ terraform output
id                = "uni/tn-core-prod/ctx-shared-svcs-vrf/leakroutes/leakintsubnet-[10.100.0.0/24]"
ip                = "10.100.0.0/24"
leaked_to_vrf_dns = [
  "uni/tn-core-prod/ctx-app-vrf",
]
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `vrf_dn must be a VRF DN of the form uni/tn-{tenant}/ctx-{name}` | Passed a tenant DN instead of the VRF DN | Pass `module.vrf.id`, not `module.tenant.id`. |
| `leaked_subnet.ip must be a subnet in CIDR notation` | `ip` missing a `/{mask}` suffix | Provide a CIDR, e.g. `"10.100.0.0/24"`. |
| `Every leaked_subnet.leak_to[*].vrf_dn must be a VRF DN of the form ...` | A `leak_to` entry has a malformed or non-VRF DN | Use a VRF DN of the form `uni/tn-{tenant}/ctx-{name}`. |
| `Every leaked_subnet.leak_to[*].vrf_dn must be unique` | Two `leak_to` entries target the same destination VRF | Remove the duplicate — the provider's `leak_to` is a set and would otherwise collapse it silently. |
| `Every leaked_subnet.leak_to[*].allow_l3out_advertisement must be one of: false, true, inherit` | Unsupported value | Use `"false"`, `"true"`, or `"inherit"`. |
| Changing `leaked_subnet.ip` wants to destroy/recreate the route | `ip` is immutable (force-new) | Treat a prefix change as a migration; expect the route to be replaced. |
| Apply fails validating a `leak_to[*].vrf_dn` | The destination VRF does not exist | Create the destination VRF first (or in the same apply); do not disable `validate_relation_dn`. |
| Destination VRF cannot reach the leaked subnet after apply | Cloud Network Controller destination left at `"inherit"` | Set that destination's `allow_l3out_advertisement = "true"` explicitly, as the provider requires for that platform. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_vrf_leak_epg_bd_subnet`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/vrf_leak_epg_bd_subnet)
- Cisco ACI provider — [provider configuration & authentication](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs)
- Cisco APIC object model — class `leakInternalSubnet` (inter-VRF leaked-subnet route).
- Sibling modules: `terraform-aci-vrf`, `terraform-aci-bridge-domain`, `terraform-aci-tenant`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
