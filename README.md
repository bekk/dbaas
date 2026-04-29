# DBaaS (PostgreSQL)

Terraform PoC for running CloudNativePG databases on a private GKE cluster in
GCP, exposed through Istio Gateway API with TLS passthrough.

Made for a presentation in the practice group Platform Engineering at Bekk, Spring 2026.

> **Note:** This is a technical PoC and intentionally skips several production
> concerns, including NetworkPolicies, explicit firewall hardening, secret
> handling, and a complete configuration surface. It should not be used as-is in
> production.
>
> Terraform is used here to make the PoC easy to reproduce. It may not be the
> right end-user interface for a production DBaaS.

## What This Creates

This repository builds the PoC in layers:

- GCP infrastructure: project services, regional VPC networking, subnet and
  secondary pod/service ranges, Cloud Router, Cloud NAT, and a private GKE
  cluster with a spot-only N4 node pool.
- Cluster platform layer: Gateway API CRDs, Istio in ambient mode
  (`base`, `istiod`, `cni`, and `ztunnel`), an Istio-managed external Gateway
  for PostgreSQL traffic, cert-manager with an ACME `ClusterIssuer`,
  kube-prometheus-stack/Grafana, and the CloudNativePG operator.
- Database provisioning module: `modules/db` creates one managed PostgreSQL
  instance per module invocation, including the namespace, ambient label,
  serving certificate, CloudNativePG `Cluster`, `TLSRoute`, `PodMonitor`, and
  connection string outputs (not safe for production).

## Architecture

![DBaaS PoC architecture](docs/architecture.svg)

## Repository Layout

```text
infra.tf                  Root infrastructure wiring
main.tf                   Example DB instance and root DB output
outputs.tf                Shared root outputs
terraform.tf              Backend and provider configuration
variables.tf              Root variables

modules/k8s               GKE, VPC, subnet, NAT
modules/istio             Istio, Gateway API, Gateway, external IP
modules/addons            cert-manager, Prometheus/Grafana, CloudNativePG
modules/db                One managed CloudNativePG database instance

hack/get-cluster.sh       Configure kubeconfig context
hack/grafana.sh           Port-forward Grafana
```

## Prerequisites

- Terraform `>= 1.14.9`
- `gcloud` authenticated for the target GCP project
- `kubectl`
- For testing: `psql` with support for `sslnegotiation=direct` for TLSRoute/SNI access

Get cluster credentials:

```sh
./hack/get-cluster.sh
```

The script creates/renames the kubeconfig context to:

```text
bekk-pe-dbaas
```

## Database Module

The root module creates database instances with `for_each`:

```hcl
locals {
  instance_names = toset([
    "itworks"
  ])
}

module "postgres" {
  source     = "./modules/db"
  for_each   = local.instance_names
  name       = each.key
  depends_on = [module.addons]
}

output "postgres_creds" {
  value = {
    for name, instance in module.postgres : name => nonsensitive(instance.credentials)
  }
}
```

Because the module uses `for_each`, `module.postgres` is a map, not a list. Use
a `for` expression when propagating outputs from all database instances.

The DB module creates:

- Namespace `managed-db-<name>`
- Ambient namespace label: `istio.io/dataplane-mode=ambient`
- Let's Encrypt serving certificate for `<name>.<dns_name>`
- CloudNativePG `Cluster`
- Gateway API `TLSRoute`
- Prometheus `PodMonitor`
- A visible PoC output with libpq/psql and JDBC connection strings

## Connecting To PostgreSQL

Terraform outputs a map of connection strings keyed by instance name:

```sh
terraform output postgres_creds
```

Use it to connect using an up-to-date psql client like this:

```sh
psql "host=instance.hostname.com port=5432 dbname=app user=app password=... sslmode=require sslnegotiation=direct"
```

JDBC clients should use the same external hostname and direct TLS negotiation (supported from JDBC driver 42.7.4):

```text
jdbc:postgresql://instance.hostname.com:5432/app?user=app&password=...&sslmode=require&sslNegotiation=direct
```

`sslnegotiation=direct` is required because the Istio `TLSRoute` matches on SNI.
Plain `telnet` or default PostgreSQL SSL negotiation will not work because they
do not send a TLS ClientHello as the first bytes on the connection.

## Grafana

Grafana is internal-only. Port-forward it:

```sh
./hack/grafana.sh
```

Credentials:

```text
admin / bekk
```

Then open:

```text
http://localhost:8080
```

## Important Notes

- This is a PoC. Some outputs intentionally unwrap secrets with `nonsensitive()`.
- GKE managed observability is disabled to reduce cost.
- The node pool is spot-only, so workloads may be interrupted.
- `dynamic-rwo` is used for database PVCs so GKE can choose Hyperdisk on N4.
- Hyperdisk Balanced requires at least `4Gi`, so the DB module defaults to `4Gi`.
- Gateway API CRDs are pinned to `v1.4.0` because Istio `1.29.2` ignores
  `TLSRoute` from Gateway API `v1.4.1`.
- Released PVs should not be retained for this PoC; the Google-provided
  `dynamic-rwo` StorageClass uses reclaim policy `Delete`.
