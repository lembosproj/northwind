# Everything an environment needs to exist before anything can be deployed into it: a network, the identity to
# act in it, a cluster, and a way in from outside.
#
# Built once per environment and shared by every slot in it: a slot is a namespace on this cluster, not a
# landing zone of its own. So nothing here is named after a slot — the environment's name is the whole identity.

# The region is the one its provider is configured in, which the environment's entry for its account pins. Read here
# rather than given as an input too: two answers could disagree, and AWS refuses a subnet in another region's zone.
data "aws_region" "current" {}

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  slug    = replace(var.name, "/", "-")
  cluster = substr(local.slug, 0, 38)

  # Sized by stage, not by a size class. What a cluster needs is a property of what it hosts, and a stage
  # already says that — a developer never chooses "large" for an environment they do not own.
  sizing = {
    dev     = { instance_type = "t3.medium", desired = 2, min = 1, max = 4 }
    test    = { instance_type = "t3.medium", desired = 2, min = 1, max = 4 }
    staging = { instance_type = "m6i.large", desired = 3, min = 2, max = 8 }
    prod    = { instance_type = "m6i.xlarge", desired = 6, min = 3, max = 24 }
  }
  size = local.sizing[var.stage]

  # Production keeps its control-plane logs; below it they are noise nobody reads and storage somebody pays
  # for.
  log_types = var.stage == "prod" ? ["api", "audit", "authenticator"] : []

  # One NAT per zone in production so a zone failure does not take the others' egress with it; one shared
  # below it, because three idle NAT gateways is a bill without a reader.
  nat_count = var.stage == "prod" ? var.availability_zones : 1

  zones = slice(data.aws_availability_zones.available.names, 0, min(var.availability_zones, length(data.aws_availability_zones.available.names)))

  # Auto Mode runs the nodes and the load balancers itself; the controller way builds both here (see
  # var.load_balancing).
  auto_mode = var.load_balancing == "auto_mode"

  secret_ref = "${var.name}/kubeconfig"
  domain     = var.ingress_domain != "" ? var.ingress_domain : "${local.slug}.internal"

  # The two workloads that need to act on this account from inside the cluster, by the service account each
  # is bound to. Named here rather than inline so the roles and the policy documents cannot drift apart.
  # Under Auto Mode, EKS makes the load balancers, so no controller runs in the cluster to need a role.
  irsa_service_accounts = merge(
    local.auto_mode ? {} : {
      "aws-load-balancer-controller" = "system:serviceaccount:kube-system:aws-load-balancer-controller"
    },
    { "external-dns" = "system:serviceaccount:kube-system:external-dns" }
  )

  tags = merge(var.tags, {
    "lembos.dev/environment" = var.name
    "lembos.dev/stage"       = var.stage
  })
}

# ── Network ──

resource "aws_vpc" "this" {
  cidr_block           = var.cidr_block
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags                 = merge(local.tags, { Name = local.cluster })

  lifecycle {
    precondition {
      condition     = length(data.aws_availability_zones.available.names) >= var.availability_zones
      error_message = "${data.aws_region.current.region} has ${length(data.aws_availability_zones.available.names)} available zones, and availability_zones asks for ${var.availability_zones}."
    }
  }
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = merge(local.tags, { Name = local.cluster })
}

# Public subnets carry the load balancer and the NAT gateways; nothing else belongs in them. The tag is
# what lets the AWS load balancer controller discover them without being told.
resource "aws_subnet" "public" {
  count = var.availability_zones

  vpc_id                  = aws_vpc.this.id
  cidr_block              = cidrsubnet(aws_vpc.this.cidr_block, 4, count.index)
  availability_zone       = local.zones[count.index]
  map_public_ip_on_launch = true

  tags = merge(local.tags, {
    Name                                     = "${local.cluster}-public-${count.index}"
    "kubernetes.io/role/elb"                 = "1"
    "kubernetes.io/cluster/${local.cluster}" = "shared"
  })
}

# Private subnets carry the nodes and everything they run. Offset past the public block so the two never
# overlap however many zones are asked for.
resource "aws_subnet" "private" {
  count = var.availability_zones

  vpc_id            = aws_vpc.this.id
  cidr_block        = cidrsubnet(aws_vpc.this.cidr_block, 4, count.index + 8)
  availability_zone = local.zones[count.index]

  tags = merge(local.tags, {
    Name                                     = "${local.cluster}-private-${count.index}"
    "kubernetes.io/role/internal-elb"        = "1"
    "kubernetes.io/cluster/${local.cluster}" = "shared"
  })
}

resource "aws_eip" "nat" {
  count  = local.nat_count
  domain = "vpc"
  tags   = merge(local.tags, { Name = "${local.cluster}-nat-${count.index}" })
}

resource "aws_nat_gateway" "this" {
  count = local.nat_count

  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.public[count.index].id
  tags          = merge(local.tags, { Name = "${local.cluster}-${count.index}" })

  depends_on = [aws_internet_gateway.this]
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = merge(local.tags, { Name = "${local.cluster}-public" })
}

resource "aws_route_table_association" "public" {
  count = var.availability_zones

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# One table per private subnet, because each may egress through a different NAT. Below production they all
# resolve to the same one, which is the arrangement nat_count describes.
resource "aws_route_table" "private" {
  count = var.availability_zones

  vpc_id = aws_vpc.this.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this[count.index % local.nat_count].id
  }

  tags = merge(local.tags, { Name = "${local.cluster}-private-${count.index}" })
}

resource "aws_route_table_association" "private" {
  count = var.availability_zones

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[count.index].id
}

# ── Security groups ──

# The only thing reachable from the internet. Everything else is reachable from this or from the cluster.
resource "aws_security_group" "alb" {
  name        = "${local.cluster}-alb"
  description = "Ingress from the internet to the load balancer."
  vpc_id      = aws_vpc.this.id

  ingress {
    description = "HTTPS from anywhere."
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTP, which the listener redirects."
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.tags, { Name = "${local.cluster}-alb" })
}

resource "aws_security_group" "node" {
  name        = "${local.cluster}-node"
  description = "The cluster's nodes."
  vpc_id      = aws_vpc.this.id

  ingress {
    description = "Traffic between nodes."
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  ingress {
    description     = "Traffic the load balancer forwards."
    from_port       = 0
    to_port         = 65535
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.tags, { Name = "${local.cluster}-node" })
}

# ── Identity ──

data "aws_iam_policy_document" "cluster_assume" {
  statement {
    # Auto Mode tags what it makes with the cluster's session, so its role may tag the session too.
    actions = local.auto_mode ? ["sts:AssumeRole", "sts:TagSession"] : ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "cluster" {
  name               = "${local.cluster}-cluster"
  assume_role_policy = data.aws_iam_policy_document.cluster_assume.json
  tags               = local.tags
}

data "aws_iam_policy_document" "node_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "node" {
  name               = "${local.cluster}-node"
  assume_role_policy = data.aws_iam_policy_document.node_assume.json
  tags               = local.tags
}

# What Auto Mode does with the cluster's role and its nodes': run instances, attach volumes, make load balancers.
resource "aws_iam_role_policy_attachment" "cluster" {
  for_each = local.auto_mode ? toset([
    "AmazonEKSClusterPolicy",
    "AmazonEKSComputePolicy",
    "AmazonEKSBlockStoragePolicy",
    "AmazonEKSLoadBalancingPolicy",
    "AmazonEKSNetworkingPolicy",
  ]) : toset([])

  role       = aws_iam_role.cluster.name
  policy_arn = "arn:aws:iam::aws:policy/${each.value}"
}

resource "aws_iam_role_policy_attachment" "node" {
  for_each = local.auto_mode ? toset(["AmazonEKSWorkerNodeMinimalPolicy", "AmazonEC2ContainerRegistryPullOnly"]) : toset([])

  role       = aws_iam_role.node.name
  policy_arn = "arn:aws:iam::aws:policy/${each.value}"
}

# ── Cluster ──

resource "aws_eks_cluster" "this" {
  name     = local.cluster
  role_arn = aws_iam_role.cluster.arn
  version  = var.kubernetes_version

  enabled_cluster_log_types = local.log_types

  # Auto Mode's three capabilities go on together, as EKS requires, with no add-ons of the old kind and access by
  # entries only. Left out for the controller way, so a cluster built before load_balancing existed plans no change.
  bootstrap_self_managed_addons = local.auto_mode ? false : null

  dynamic "access_config" {
    for_each = local.auto_mode ? [1] : []

    content {
      authentication_mode                         = "API"
      bootstrap_cluster_creator_admin_permissions = true
    }
  }

  dynamic "compute_config" {
    for_each = local.auto_mode ? [1] : []

    content {
      enabled       = true
      node_pools    = ["general-purpose", "system"]
      node_role_arn = aws_iam_role.node.arn
    }
  }

  dynamic "kubernetes_network_config" {
    for_each = local.auto_mode ? [1] : []

    content {
      elastic_load_balancing {
        enabled = true
      }
    }
  }

  dynamic "storage_config" {
    for_each = local.auto_mode ? [1] : []

    content {
      block_storage {
        enabled = true
      }
    }
  }

  vpc_config {
    # Nodes live in the private subnets; the public ones exist for the load balancer. The controller way gives the
    # cluster both, so the controller can place internal and internet-facing load balancers itself. Auto Mode starts
    # its nodes in the cluster's subnets, so it gets the private ones only, and finds the public ones for an
    # internet-facing load balancer by their kubernetes.io/role/elb tag.
    subnet_ids         = local.auto_mode ? aws_subnet.private[*].id : concat(aws_subnet.private[*].id, aws_subnet.public[*].id)
    security_group_ids = [aws_security_group.node.id]

    # Reachable from outside only below production; production is entered through the platform's own path.
    endpoint_public_access  = var.stage != "prod"
    endpoint_private_access = true
  }

  tags = local.tags

  # The policies outlive the cluster, so EKS can still remove the instances, volumes and load balancers it made.
  depends_on = [aws_iam_role_policy_attachment.cluster]
}

# What makes a pod able to assume a role without a static credential. Created here rather than left to a
# later step, because every IRSA role in this environment trusts it and there is nothing to trust until it
# exists.
#
# Gated on the input rather than on the issuer itself. The issuer is an attribute of the cluster, so on a
# first plan it is unknown — and a count cannot be derived from an unknown — while on the plan after an
# emulated apply it is a known empty list, and `identity[0]` then fails the entire plan on an index. Only
# something answerable before the cluster exists can decide this, which is why it is a variable.
#
# No thumbprint: IAM reads the issuer's own when none is given. Reading it here made the runner reach the issuer as
# well, and an emulator's certificate does not name the issuer's host.
resource "aws_iam_openid_connect_provider" "this" {
  count = var.irsa_enabled ? 1 : 0

  url            = aws_eks_cluster.this.identity[0].oidc[0].issuer
  client_id_list = ["sts.amazonaws.com"]
  tags           = local.tags
}

# Auto Mode runs its own nodes.
resource "aws_eks_node_group" "this" {
  count = local.auto_mode ? 0 : 1

  cluster_name    = aws_eks_cluster.this.name
  node_group_name = "${local.cluster}-workers"
  node_role_arn   = aws_iam_role.node.arn
  subnet_ids      = aws_subnet.private[*].id
  instance_types  = [local.size.instance_type]

  scaling_config {
    desired_size = local.size.desired
    min_size     = local.size.min
    max_size     = local.size.max
  }

  tags = local.tags
}

# The two workloads that need to act on this account from inside the cluster. Scoped to their own service
# accounts by the subject condition, so a pod in another namespace cannot assume them.
data "aws_iam_policy_document" "irsa_assume" {
  # None of them without the provider to trust: a role whose federated principal does not exist is a role
  # nothing can assume, and creating it would leave the cluster looking equipped when it is not.
  for_each = var.irsa_enabled ? local.irsa_service_accounts : {}

  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.this[0].arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${replace(aws_iam_openid_connect_provider.this[0].url, "https://", "")}:sub"
      values   = [each.value]
    }
  }
}

resource "aws_iam_role" "irsa" {
  for_each = data.aws_iam_policy_document.irsa_assume

  name               = "${local.cluster}-${each.key}"
  assume_role_policy = each.value.json
  tags               = local.tags
}

# ── Ingress ──
#
# The controller way: one load balancer for the environment, which the controller in the cluster fills. Under Auto
# Mode each Ingress of the `alb` class below gets one of its own, so none is built here.

resource "aws_lb" "this" {
  count = local.auto_mode ? 0 : 1

  name               = substr("${local.cluster}-alb", 0, 32)
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = aws_subnet.public[*].id

  tags = local.tags
}

# Empty until something registers itself. The controller in the cluster fills it from an Ingress; what this
# module owns is the load balancer being there and reachable at a known name.
resource "aws_lb_target_group" "default" {
  count = local.auto_mode ? 0 : 1

  name        = substr("${local.cluster}-default", 0, 32)
  port        = 80
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = aws_vpc.this.id

  health_check {
    path    = "/healthz"
    matcher = "200-399"
  }

  tags = local.tags
}

resource "aws_lb_listener" "http" {
  count = local.auto_mode ? 0 : 1

  load_balancer_arn = aws_lb.this[0].arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.default[0].arn
  }
}

# Private, because these names resolve inside the VPC. A public zone is a delegation somebody has to
# accept, which is a decision an environment blueprint should not be making on its own.
resource "aws_route53_zone" "this" {
  name = local.domain

  vpc {
    vpc_id = aws_vpc.this.id
  }

  tags = local.tags
}

# One record for everything the environment publishes. A component's ingress host is built from this, so a
# new component needs no DNS change of its own. Under Auto Mode there is no one load balancer to point at: each
# Ingress's own is named by whatever publishes its host, such as external-dns.
resource "aws_route53_record" "wildcard" {
  count = local.auto_mode ? 0 : 1

  zone_id = aws_route53_zone.this.zone_id
  name    = "*.${local.domain}"
  type    = "A"

  alias {
    name                   = aws_lb.this[0].dns_name
    zone_id                = aws_lb.this[0].zone_id
    evaluate_target_health = true
  }
}

# ── How something reaches the cluster ──

# The path is what leaves this module; the certificate and the token do not.
resource "aws_secretsmanager_secret" "kubeconfig" {
  name = local.secret_ref
  tags = local.tags
}

resource "aws_secretsmanager_secret_version" "kubeconfig" {
  secret_id = aws_secretsmanager_secret.kubeconfig.id

  secret_string = jsonencode({
    url                   = aws_eks_cluster.this.endpoint
    cluster               = aws_eks_cluster.this.name
    certificate_authority = try(aws_eks_cluster.this.certificate_authority[0].data, null)
  })
}

# ── Auto Mode's IngressClass ──

# Configured here rather than by the root, as the namespace module's is: the cluster it reaches is the one this module
# makes.
data "aws_eks_cluster_auth" "this" {
  name = aws_eks_cluster.this.name
}

provider "kubernetes" {
  host                   = aws_eks_cluster.this.endpoint
  cluster_ca_certificate = try(base64decode(aws_eks_cluster.this.certificate_authority[0].data), null)
  token                  = data.aws_eks_cluster_auth.this.token
}

# What a component's Ingress names (the `ingress_class` output) for Auto Mode to give it a load balancer. Auto Mode
# makes none itself.
resource "kubernetes_ingress_class_v1" "alb" {
  count = local.auto_mode ? 1 : 0

  metadata {
    name   = "alb"
    labels = { "app.kubernetes.io/managed-by" = "lembos" }
  }

  spec {
    controller = "eks.amazonaws.com/alb"
  }
}

# ── Addresses kept from before load_balancing ──

# These were single resources in 1.0. A count keeps them where they are, rather than replacing an environment's node
# group and load balancer.
moved {
  from = aws_eks_node_group.this
  to   = aws_eks_node_group.this[0]
}

moved {
  from = aws_lb.this
  to   = aws_lb.this[0]
}

moved {
  from = aws_lb_target_group.default
  to   = aws_lb_target_group.default[0]
}

moved {
  from = aws_lb_listener.http
  to   = aws_lb_listener.http[0]
}

moved {
  from = aws_route53_record.wildcard
  to   = aws_route53_record.wildcard[0]
}
