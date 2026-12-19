# Terraform operations

This directory contains the Terraform root module for provisioning Proxmox
virtual machines. It uses SOPS to read provider credentials and guest
initialization settings from an encrypted YAML file.

## How the configuration works

Terraform follows this dependency flow:

1. `terraform.tfvars` supplies non-secret deployment inputs, including the VM
   image and the set of VMs to create.
2. The SOPS data source decrypts the configured encrypted secrets file.
3. Terraform decodes the YAML into `local.secrets`.
4. The Proxmox provider uses the endpoint and API token from those secrets.
5. The VM resource creates one instance for each entry in `servers`.
6. The `server_node_ips` output reports the resulting IPv4 addresses.

## Files in this directory

| File | Responsibility |
| --- | --- |
| `main.tf` | Defines VM resources, guest initialization, lifecycle behavior, and outputs. |
| `providers.tf` | Pins provider requirements, configures Proxmox, and loads SOPS settings. |
| `variables.tf` | Defines the non-secret Terraform input types and defaults. |
| `.terraform.lock.hcl` | Records the selected provider versions and checksums. |
| `terraform.tfvars` | Local deployment inputs; create and maintain this file for the target environment. |

## Prerequisites

- Terraform CLI `>= 1.17.3`.
- SOPS and GnuPG, with access to the private key for a configured PGP recipient.
- Network access to the intended Proxmox VE endpoint.
- A Proxmox API token authorized to manage the target VMs.
- An image uploaded to Proxmox and referenced by its storage volume ID.

The encrypted file's safe handling workflow is documented in
[`secrets/README.md`](../secrets/README.md).

## Input reference

Set the following values in `terraform.tfvars`:

| Input | Required | Default | Description |
| --- | --- | --- | --- |
| `image_file_id` | Yes | N/A | Proxmox storage volume ID for the VM disk image. |
| `servers` | Yes | N/A | Map of VM definitions, keyed by the VM name. |
| `datastore_id` | No | `local-lvm` | Datastore for VM disks and initialization data. |
| `interface_network_name` | No | `vmbr0` | Proxmox bridge attached to each VM. |

Each `servers` entry must provide:

| Field | Type | Description |
| --- | --- | --- |
| `vm_id` | Number | Unique Proxmox VM identifier. |
| `ip` | String | Static guest IPv4 address. The configuration appends `/24`. |
| `cores` | Number | Number of virtual CPU cores. |
| `memory` | Number | Dedicated memory in MiB. |
| `disk_gb` | Number | VM disk size in GiB. |

Example:

```hcl
image_file_id = "local:import/ubuntu.qcow2"
datastore_id  = "local-lvm"

servers = {
  "app-01" = {
    vm_id   = 20001
    ip      = "192.0.2.10" # Replace with an address from the target network.
    cores   = 2
    memory  = 4096
    disk_gb = 40
  }
}
```

## Deployment workflow

Run commands from the repository root:

### 1. Initialize providers

```sh
terraform -chdir=terraform init
```

Initialization installs the providers constrained in `providers.tf` and checks
their selections against `.terraform.lock.hcl`. Re-run it when provider
requirements change.

### 2. Validate configuration

```sh
terraform -chdir=terraform validate
```

This checks Terraform configuration structure and provider schemas. It does not
by itself prove that SOPS can decrypt the secrets file.

### 3. Verify SOPS access

```sh
sops decrypt secrets/terraform.sops.yaml >/dev/null
terraform -chdir=terraform plan \
  -target=data.sops_file.secrets \
  -refresh=false
```

The first command checks decryption without printing secret contents. The
targeted plan checks the Terraform data source; it is a diagnostic step, not a
replacement for the full plan.

### 4. Review and apply the plan

```sh
terraform -chdir=terraform plan
terraform -chdir=terraform apply
```

Review the proposed changes and confirm the selected Proxmox environment before
applying. Applying changes can create, update, or destroy infrastructure.

### 5. Read the output

```sh
terraform -chdir=terraform output server_node_ips
```

## VM behavior

For each server map entry, Terraform provisions a VM using the image, compute,
storage, network, and guest initialization settings defined by the module and
encrypted configuration. Guest IPv4 addresses use a `/24` prefix.

The lifecycle rule ignores changes to guest SSH keys after VM creation. Manage
later key changes through a suitable guest-management process.

## State and security

No remote backend is configured, so Terraform uses its default local state
backend. State and backup files may contain sensitive provider or data-source
values. Protect them, do not commit them, and plan a secure backend before
collaborative or production use.

The Proxmox provider currently sets `insecure = true`, which disables TLS
certificate verification. Prefer a trusted certificate and verified TLS
wherever possible.

## Troubleshooting

| Symptom | Action |
| --- | --- |
| `sops metadata not found` | The file is plaintext. Encrypt it with SOPS and ensure it matches the creation rule. |
| GPG reports `Unusable public key` | Check that every configured recipient is available and has an encryption-capable key or subkey. |
| Terraform reports a missing required variable | Set `image_file_id` and `servers` in `terraform.tfvars`. |
| Provider lock file is inconsistent | Run `terraform -chdir=terraform init` and review any lock-file changes. |
