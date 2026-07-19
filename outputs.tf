output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the leaked-subnet route —
    uni/tn-{tenant}/ctx-{vrf}/leakroutes/leakintsubnet-[{ip}]. This is the
    primary reference for audits; no downstream module in this suite consumes
    it as a parent DN.
  EOT
  value       = aci_vrf_leak_epg_bd_subnet.this.id
}

output "ip" {
  description = "The leaked subnet prefix (leakInternalSubnet.ip)."
  value       = aci_vrf_leak_epg_bd_subnet.this.ip
}

output "leaked_to_vrf_dns" {
  description = "List of destination VRF DNs this subnet is leaked to (leaked_subnet.leak_to[*].vrf_dn)."
  value       = [for l in var.leaked_subnet.leak_to : l.vrf_dn]
}
