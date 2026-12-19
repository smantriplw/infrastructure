variable "dns_servers" {
  type = list(string)
  default = [ "8.8.8.8", "8.8.4.4" ]
  sensitive = true
}

variable "proxmox_node" {
  type = string
  default = "pve"
}

# file qcow2
variable "image_file_id" {
    type = string
}

variable "datastore_id" {
  type = string
  default = "local-lvm"
}

variable "interface_network_name" {
    type = string
    default = "vmbr0" # we can customize it later, based on previous proxmox config we use "vmbr0" as default, but we have another interface to use.
}

variable "servers" {
    type = map(object({
        vm_id = number
        ip = string
        cores = number
        memory = number
        disk_gb = number
    }))
}