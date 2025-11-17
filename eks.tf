module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "= 21.8.0"

  name               = local.safe_name
  kubernetes_version = var.eks-version

  endpoint_public_access = true

  addons = {
    coredns = {}
    eks-pod-identity-agent = {
      before_compute = true
    }
    kube-proxy = {}
    vpc-cni = {
      before_compute = true
    }
  }

  vpc_id     = data.aws_vpc.ise-lab.id
  subnet_ids = data.aws_subnets.ise-lab-private.ids

  enable_irsa = true

  enable_cluster_creator_admin_permissions = true

  #   fargate_profiles = {
  #     orchestrator = {
  #       subnets = module.vpc.private_subnets
  #       selectors = [{
  #         namespace = "kube-system"
  #         labels    = {
  #           fargate = "true"
  #         }
  #       }]
  #     }
  #   }

  eks_managed_node_groups = {
    default = {
      name = substr(local.name, 0, 20)

      ami_type = var.ami-type

      instance_types = ["t4g.xlarge"]

      min_size     = 1
      max_size     = 1
      desired_size = 1

      taints = {
        compute = {
          key    = "compute"
          value  = "dedicated"
          effect = "NO_SCHEDULE"
        }
      }

      tags = {
        "Owner" = var.owner
      }
    }
  }

  # disable control plane logs as its costing ~$60/mo
  # enabled_log_types           = []
  # create_cloudwatch_log_group = false

  # for ccm cluster orchestrator
  node_security_group_tags = {
    "harness.io/${local.name}" = "owned"
  }
}

# module "ebs_csi_irsa_role" {
#   source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts"
#   version = "~> 6.0"

#   name                  = "${module.eks.cluster_name}_EKS_EBSCSI_Driver"
#   attach_ebs_csi_policy = true

#   oidc_providers = {
#     main = {
#       provider_arn               = module.eks.oidc_provider_arn
#       namespace_service_accounts = ["kube-system:ebs-csi-controller-sa"]
#     }
#   }
# }

resource "harness_platform_delegatetoken" "eks" {
  name       = "eks-${local.name}"
  account_id = data.harness_platform_current_account.current.id
}

module "delegate" {
  source  = "harness/harness-delegate/kubernetes"
  version = "0.2.3"

  account_id       = data.harness_platform_current_account.current.id
  delegate_token   = harness_platform_delegatetoken.eks.value
  delegate_name    = local.name
  deploy_mode      = "KUBERNETES"
  namespace        = "harness-delegate-ng"
  manager_endpoint = "https://app.harness.io/gratis"
  delegate_image   = "us-docker.pkg.dev/gar-prod-setup/harness-public/harness/delegate:25.10.86901"
  replicas         = 1
  upgrader_enabled = true
}

# harness connectors
resource "harness_platform_connector_kubernetes" "eks" {
  identifier = "eks_${local.safe_name}"
  name       = "eks-${local.name}"

  inherit_from_delegate {
    delegate_selectors = [local.name]
  }
}

resource "harness_platform_connector_kubernetes_cloud_cost" "eks" {
  identifier = "eks_${local.safe_name}_ccm"
  name       = "eks-${local.name}-ccm"

  features_enabled = ["VISIBILITY", "OPTIMIZATION"]
  connector_ref    = harness_platform_connector_kubernetes.eks.id
}
