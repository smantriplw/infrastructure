terraform {
    required_providers {
      proxmox = {
        source = "bgp/proxmox"
        version = "~> 0.125.1"
      }
    }
}

provider "proxmox" {
    endpoint = var.proxmox_endpoint
    api_token = var.proxmox_api_token
    insecure = true
}