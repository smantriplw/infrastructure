# Longhorn

This directory records the cluster-specific values for the Longhorn Helm
chart. The values target chart version `1.13.1`, matching the version present
when this configuration was recorded.

The control-plane toleration is configured for both user-deployed and
system-managed Longhorn components. The default replica count is two, matching
the current two Longhorn nodes. Revisit this setting when the number of storage
nodes changes. Workloads that need their own policy can set
`numberOfReplicas` on their StorageClass, as `longhorn-rwx` does in
[`../vaultwarden.yml`](../vaultwarden.yml).

## Node prerequisites

Install and enable the required iSCSI and NFS client packages on every node
that Longhorn may use. On Debian/Ubuntu nodes:

```sh
sudo apt-get update
sudo apt-get install -y open-iscsi nfs-common
sudo systemctl enable --now iscsid
```

For other distributions, install the equivalent packages and ensure the iSCSI
daemon is running. These are host prerequisites and are not configured by the
Helm chart.

## Install on a new cluster

From the repository root, install the pinned chart with these values:

```sh
helm repo add longhorn https://charts.longhorn.io
helm repo update
helm upgrade --install longhorn longhorn/longhorn \
  --namespace longhorn-system \
  --create-namespace \
  --version 1.13.1 \
  --values k8s/longhorn/values.yaml
```

Verify the rollout and node readiness before deploying workloads:

```sh
kubectl get pods -n longhorn-system
kubectl get nodes.longhorn.io -n longhorn-system
```

## Existing clusters

Before running the install command against an existing Longhorn installation,
check its ownership with `helm list -n longhorn-system`. If Longhorn resources
exist but no Helm release is registered, the values file does not adopt, migrate,
or update that installation. Plan an explicit adoption or reinstall procedure
before applying Helm to an existing cluster.
