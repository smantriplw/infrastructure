# K3s configuration

This directory holds the repository's Kubernetes/K3s resource definitions and
cluster-specific configuration. Proxmox provisioning remains in the Terraform
module.

Longhorn's chart values, node prerequisites, and installation guidance are in
[`longhorn/`](./longhorn/). Longhorn is installed separately with Helm; do not
apply chart values using `kubectl apply`.

Sensitive values belong in the encrypted secret configuration, not in
unencrypted Kubernetes manifests. The secret-handling workflow is documented in
[`../secrets/README.md`](../secrets/README.md).

## Before applying changes

1. Install `kubectl` and confirm that it is configured for the intended
   cluster.
2. Review the manifests and confirm that all referenced APIs, controllers,
   storage classes, and gateways exist in that cluster.
3. Check the namespace and resource scope. Workloads may declare their own
   namespaces in their manifests.
4. Preview the changes before applying them.

```sh
kubectl config current-context
kubectl diff -n default -f k8s/
```

## Apply and verify

Apply the configuration from the repository root:

```sh
kubectl apply -n default -f k8s/
```

Inspect the resources and events in the target namespace:

```sh
kubectl get all -n default
kubectl get pvc -n default
kubectl get httproute -n default
kubectl get events -n default --sort-by=.lastTimestamp
```

Use the relevant controller or pod logs when a resource is not becoming ready.
For storage-backed workloads, confirm that claims are bound and mounted before
considering the integration healthy.

## Vaultwarden

Vaultwarden runs two application replicas with a rolling update strategy. Its
shared `/data` claim uses Longhorn RWX, while PostgreSQL uses a single
`proxmox-hdd` claim. This protects application rollouts, but PostgreSQL remains
a single point of failure. Vaultwarden multi-instance behavior is also not
guaranteed by upstream, so validate client sync and websocket behavior before
relying on this as a highly available service.
The application replicas prefer separate Kubernetes nodes, but may share one
when another node is unavailable.

On a new cluster, apply the manifest first to create the `internal` namespace,
then apply the encrypted secrets. The workloads retry after their secrets are
available:

```sh
kubectl apply -f k8s/vaultwarden.yml
sops decrypt secrets/vaultwarden.secret.yaml | kubectl apply -n internal -f -
sops decrypt secrets/vaultwarden-postgres.secret.yaml | kubectl apply -n internal -f -
kubectl rollout status statefulset/vaultwarden-postgres -n internal
kubectl rollout status deployment/vaultwarden-sman3palu -n internal
```

The previous SQLite claim is retained separately. Remove it only after
confirming the PostgreSQL deployment and Vaultwarden data are healthy.

## Validate Longhorn RWX

The temporary test in [`tests/longhorn-rwx-test.yaml`](./tests/longhorn-rwx-test.yaml)
creates a two-replica Longhorn volume and mounts it from Pods on both K3s nodes.
Confirm that both Longhorn nodes are ready and have the NFS client installed
before running it.

From the repository root, apply the test and verify the reader sees the writer's
file:

```sh
kubectl apply -f k8s/tests/longhorn-rwx-test.yaml
kubectl wait --for=jsonpath='{.status.phase}'=Bound pvc/shared-data \
  -n longhorn-rwx-check --timeout=5m
kubectl wait --for=condition=Ready pod/rwx-writer pod/rwx-reader \
  -n longhorn-rwx-check --timeout=5m
kubectl logs -n longhorn-rwx-check rwx-reader
```

The expected log output is `rwx-ok`. Remove the test resources afterward. The
namespace deletion removes the test PVC and its volume because the test storage
class uses the `Delete` reclaim policy:

```sh
kubectl delete namespace longhorn-rwx-check
kubectl delete storageclass longhorn-rwx-test
```

## Remove resources

This command removes every resource defined in the directory. Review the
impact and persistent-volume reclaim policy before running it:

```sh
kubectl delete -n default -f k8s/
```

## Troubleshooting

| Symptom | Checks |
| --- | --- |
| Resources are rejected | Confirm the active context, namespace, API versions, and required CRDs. |
| Workloads do not become ready | Inspect pod events, container status, and logs; verify referenced images and dependencies. |
| Routes are not accepted | Check the Gateway API installation, gateway/listener configuration, and DNS/network reachability. |
| Persistent claims remain pending | Check the storage class, CSI controller/node components, and backend storage health. |
