terraform {
    required_version = ">= 1.17.3"
    required_providers {
      proxmox = {
        source = "bpg/proxmox"
        version = "~> 0.125.1"
      }

      sops = {
        source = "carlpett/sops"
        version = "~> 1.4.1"
      }
    }
}

provider "proxmox" {
    endpoint = local.secrets.proxmox_endpoint
    api_token = local.secrets.proxmox_api_token
    insecure = true
}

data "sops_file" "secrets" {
  source_file = "${path.module}/../secrets/terraform.sops.yaml"
}

locals {
  secrets = yamldecode(data.sops_file.secrets.raw)
}