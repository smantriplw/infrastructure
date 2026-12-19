# SMAN 3 Palu Infrastructure

Infrastructure as code for the Proxmox VE and K3s environments supporting
SMAN 3 Palu. This repository brings together virtual machine provisioning,
encrypted infrastructure configuration, and Kubernetes cluster resources.

## Platform overview

| Platform | Role |
| --- | --- |
| Proxmox VE | Hosts virtual machines provisioned through Terraform. |
| K3s / Kubernetes | Hosts cluster resources and integration smoke tests. |
| SOPS | Protects infrastructure secret definitions using PGP encryption. |

## Project structure

```text
.
├── .gitignore
├── .sops.yaml
├── README.md
├── k8s/
│   ├── README.md
│   ├── test_proxmox_csi.yaml
│   └── whoami.yaml
├── secrets/
│   ├── README.md
│   └── terraform.sops.yaml
└── terraform/
    ├── readme.md
    ├── .terraform.lock.hcl
    ├── main.tf
    ├── providers.tf
    └── variables.tf
```

| Area | Responsibility |
| --- | --- |
| `.sops.yaml` | Defines SOPS file-matching and PGP recipient rules. |
| `terraform/` | Defines Proxmox provisioning and Terraform provider configuration. |
| `k8s/` | Holds resource definitions and configuration for K3s clusters. |
| `secrets/` | Holds encrypted secret definitions used by infrastructure automation. |

Generated Terraform state, local variable files, and the `.terraform/` working
directory are environment-specific artifacts and are not part of the shared
project structure.

## Documentation

Technical workflows and implementation details live in the guides for each area:

- [Terraform](./terraform/readme.md): module structure, inputs, execution flow,
  and operational notes.
- [K3s configuration](./k8s/README.md): cluster configuration, prerequisites,
  and operating guidance.
- [Secret management](./secrets/README.md): SOPS handling and recipient
  management.

## Operational notes

- Secret definitions are maintained in encrypted form. Secret contents are
  intentionally not listed in this overview.
- Terraform uses local state unless a remote backend is configured. State and
  backups may contain sensitive operational data and must be protected.
- The Proxmox provider currently disables TLS certificate verification.
  Review this setting and use a trusted certificate wherever possible.
- Kubernetes resources in this repository include smoke-test configuration;
  review cluster requirements and operational impact before deploying them.
- Keep environment-specific Terraform variable files and generated state out
  of version control.
