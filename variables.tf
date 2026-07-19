variable "vrf_dn" {
  type        = string
  description = <<-EOT
    Distinguished Name (DN) of the parent VRF — the source Virtual Routing and
    Forwarding context this leaked-subnet route is created under (e.g.
    module.vrf.id, DN format uni/tn-{tenant}/ctx-{name}). Wired to the
    keystone's vrf_dn — the resource's only parent attribute (there is no
    tenant_dn alternative to prefer; the live schema exposes vrf_dn alone).
    Required — a leaked-subnet route cannot exist outside a VRF.
  EOT

  validation {
    condition     = can(regex("^uni/tn-[^/]+/ctx-[^/]+$", var.vrf_dn))
    error_message = "vrf_dn must be a VRF DN of the form uni/tn-{tenant}/ctx-{name}."
  }
}

variable "leaked_subnet" {
  description = <<-EOT
    The inter-VRF leaked-subnet route to manage (resource
    aci_vrf_leak_epg_bd_subnet, class leakInternalSubnet, DN
    uni/tn-{tenant}/ctx-{vrf}/leakroutes/leakintsubnet-[{ip}]).

    This object leaks a bridge-domain or EPG subnet's route out of its owning
    VRF (var.vrf_dn) into one or more destination VRFs named in `leak_to`, so
    endpoints in those other VRFs can reach the subnet without a shared L3Out
    or a full VRF merge. The minimal call (`ip` plus at least one `leak_to`
    entry) produces the secure default: the subnet is not advertised out an
    L3Out in the source VRF (`allow_l3out_advertisement = false`), and each
    destination VRF inherits the source's advertisement posture
    (`leak_to[*].allow_l3out_advertisement = "inherit"`) rather than forcing
    public visibility.

    object({
      ip                        = string                                     # REQUIRED. The BD/EPG subnet being leaked, in CIDR notation, e.g. "10.0.1.0/24". Immutable — encoded in the DN.
      allow_l3out_advertisement = optional(bool, false)                      # Advertise this subnet out an L3Out in the source VRF. Off (private) by default.
      annotation                = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias                = optional(string, null)                    # Display alias shown in the APIC GUI.
      description               = optional(string, null)                    # Free-form description.
      leak_to = optional(list(object({                                      # Destination VRF(s) this subnet is leaked to (classic nested block, nesting = set).
        vrf_dn                    = string                                  # REQUIRED. DN of the destination VRF, e.g. module.other_vrf.id (uni/tn-{tenant}/ctx-{name}).
        allow_l3out_advertisement = optional(string, "inherit")             # false | true | inherit. "true" is required for Cloud APIC / Cloud Network Controller destinations.
      })), [])
    })
  EOT

  type = object({
    ip                        = string
    allow_l3out_advertisement = optional(bool, false)
    annotation                = optional(string, "orchestrator:terraform")
    name_alias                = optional(string, null)
    description               = optional(string, null)
    leak_to = optional(list(object({
      vrf_dn                    = string
      allow_l3out_advertisement = optional(string, "inherit")
    })), [])
  })

  validation {
    condition     = can(regex("^[0-9A-Fa-f:.]+/[0-9]{1,3}$", var.leaked_subnet.ip))
    error_message = "leaked_subnet.ip must be a subnet in CIDR notation, e.g. \"10.0.1.0/24\" or \"2001:db8::/32\"."
  }
  validation {
    condition = alltrue([
      for l in var.leaked_subnet.leak_to : can(regex("^uni/tn-[^/]+/ctx-[^/]+$", l.vrf_dn))
    ])
    error_message = "Every leaked_subnet.leak_to[*].vrf_dn must be a VRF DN of the form uni/tn-{tenant}/ctx-{name}."
  }
  validation {
    condition = alltrue([
      for l in var.leaked_subnet.leak_to : contains(["false", "true", "inherit"], l.allow_l3out_advertisement)
    ])
    error_message = "Every leaked_subnet.leak_to[*].allow_l3out_advertisement must be one of: false, true, inherit."
  }
  validation {
    condition     = length(var.leaked_subnet.leak_to) == length(distinct([for l in var.leaked_subnet.leak_to : l.vrf_dn]))
    error_message = "Every leaked_subnet.leak_to[*].vrf_dn must be unique — the provider's leak_to block is a set keyed by destination VRF DN."
  }
}
