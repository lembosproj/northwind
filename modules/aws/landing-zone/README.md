# aws/landing-zone

The substrate an environment sits on: a network, the identity to act in it, a cluster, and a way in from
outside. An **Environment** blueprint, named by an `EnvironmentVersion` as its foundation.

Built once per environment and shared by every slot in it — each slot is a namespace on this cluster, built by
the blueprint's slot level. Nothing here is named after a slot, so the cluster, the VPC and the kubeconfig secret
are named after the environment alone (`northwind/prod` builds `northwind-prod`).

## What it builds

| | |
| --- | --- |
| Network | VPC, public and private subnets across 2–4 zones, internet gateway, NAT (one per zone in production, one shared below it), route tables |
| Security | Security groups for the load balancer and the nodes, with the nodes reachable only from the load balancer and from each other |
| Identity | Cluster and node roles, an OIDC provider, and IRSA roles for external-dns and, the controller way, the load balancer controller |
| Cluster | EKS control plane, with a managed node group sized by stage, or in Auto Mode, where EKS runs the nodes |
| Ingress | A private hosted zone, and either an application load balancer with a wildcard record for the controller to fill, or the `alb` IngressClass Auto Mode answers to |

## Two ways to load-balance

`load_balancing` says what gives a component's Ingress its load balancer.

- **`controller`**, the default, as in 1.0: a managed node group, and one application load balancer with a default
  target group and a wildcard record, for the AWS Load Balancer Controller to fill. The module does not install the
  controller.
- **`auto_mode`**: EKS Auto Mode runs the nodes, the volumes and the load balancers, so there is no node group and no
  controller. The cluster and node roles get the policies Auto Mode needs. The module makes the `alb` IngressClass
  (controller `eks.amazonaws.com/alb`), and each Ingress gets its own load balancer. Auto Mode makes it internal
  unless the Ingress asks for `alb.ingress.kubernetes.io/scheme: internet-facing`. With no one load balancer, there
  is no wildcard record: whatever publishes a host, such as external-dns, names its load balancer.

The IngressClass is a Kubernetes object, so the module reaches the cluster it makes through a `kubernetes` provider it
configures itself, as the namespace module does. Moving from 1.0 keeps the node group and the load balancer where they
are: they became counted resources, and `moved` blocks say so.

## Why it reads its region from its provider

An account spans regions, so the region is the environment version's answer. It is one region per environment:
a VPC and an EKS cluster are both regional and every slot shares them, so an estate in two regions is two
environments.

The environment gives that answer once, as the region its entry for the account pins, which the provider is
configured in. The module reads it from the provider (`aws_region`) and takes its zones from the region's available
ones (`aws_availability_zones`), rather than taking the region as an input too. An earlier version did, and the two
could disagree: with no region pinned, the provider fell back to `us-east-1`, and AWS refused subnets in
`eu-west-1a` there. It is published as the `region` output, which is where each slot's Kubernetes target reads it.

## Against the emulator

Every control-plane call here succeeds against Floci, and the EKS cluster is real — it runs k3s in a
container with an IAM authentication webhook, so `aws eks get-token` and `kubectl` both work.

What is metadata only: NAT gateways route nothing, and the controller way's load balancer has no data plane. Under
Auto Mode, Floci gives an `alb` Ingress a load balancer on its port 80, which picks the cluster by the request's host,
so a component the platform deploys answers there. The difference is confined to the emulator: no variable here
mentions it, because the provider and the endpoints are the root module's business, which is what lets this run
unchanged against a real account.
