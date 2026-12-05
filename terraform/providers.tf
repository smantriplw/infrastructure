terraform {
    required_version = ">= 1.17.3"
    required_providers {
      proxmox = {
        source = "bpg/proxmox"
        version = "~> 0.125.1"
      }
    }
}

provider "proxmox" {
    endpoint = var.proxmox_endpoint
    api_token = var.proxmox_api_token
    insecure = true
}