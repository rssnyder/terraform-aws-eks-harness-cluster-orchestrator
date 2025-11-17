module "cluster-orchestrator" {
  source = "git::https://github.com/harness-community/terraform-aws-harness-ccm-cluster-orchestrator.git?ref=main"

  cluster_name     = module.eks.cluster_name
  cluster_endpoint = module.eks.cluster_endpoint
  cluster_oidc_arn = module.eks.oidc_provider_arn
  # we tag these in the modules for vpc and eks
  cluster_subnet_ids = data.aws_subnets.ise-lab-private.ids
  # cluster_security_group_ids = module.eks.node_security_group_id

  ami_type           = var.ami-type
  kubernetes_version = var.eks-version

  ccm_k8s_connector_id = harness_platform_connector_kubernetes_cloud_cost.eks.id

  node_role_policies = ["arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"]
}

resource "harness_cluster_orchestrator" "orchestrator" {
  name             = module.eks.cluster_name
  cluster_endpoint = module.eks.cluster_endpoint
  k8s_connector_id = harness_platform_connector_kubernetes_cloud_cost.eks.id
}

resource "harness_cluster_orchestrator_config" "orchestrator" {
  orchestrator_id = harness_cluster_orchestrator.orchestrator.id
  distribution {
    ondemand_replica_percentage = 0.0
    selector                    = "ALL"
    strategy                    = "CostOptimized"
  }
  # binpacking {
  #   pod_eviction {
  #     threshold {
  #       cpu    = 60
  #       memory = 80
  #     }
  #   }
  #   disruption {
  #     criteria = "WhenEmpty"
  #     delay    = "10m"
  #     budget {
  #       reasons = ["Drifted", "Underutilized", "Empty"]
  #       nodes   = "20"
  #     }
  #     budget {
  #       reasons = ["Drifted", "Empty"]
  #       nodes   = "1"
  #       schedule {
  #         frequency = "@monthly"
  #         duration  = "10m"
  #       }
  #     }
  #   }
  # }
  # node_preferences {
  #   ttl                       = "Never"
  #   reverse_fallback_interval = "6h"
  # }
}

resource "helm_release" "orchestrator" {
  name             = "harness-ccm-cluster-orchestrator"
  repository       = "https://lightwing-downloads.s3.ap-southeast-1.amazonaws.com/cluster-orchestrator-helm-chart"
  chart            = "harness-ccm-cluster-orchestrator"
  namespace        = "kube-system"
  create_namespace = false

  values = [yamlencode({
    harness = {
      accountID      = data.harness_platform_current_account.current.id
      k8sConnectorID = harness_platform_connector_kubernetes_cloud_cost.eks.id
    }
    eksCluster = {
      name              = module.eks.cluster_name
      region            = data.aws_region.current.region
      controllerRoleARN = module.cluster-orchestrator.eks_cluster_controller_role_arn
      endpoint          = module.eks.cluster_endpoint
      defaultInstanceProfile = {
        name = module.cluster-orchestrator.eks_cluster_default_instance_profile
      }
      nodeRole = {
        arn = module.cluster-orchestrator.eks_cluster_node_role_arn
      }
    }
    clusterOrchestrator = {
      id = harness_cluster_orchestrator.orchestrator.id
      image = {
        tag = "alpha-0.5.2.1"
      }
      tolerations = [
        {
          key      = "compute"
          operator = "Equal"
          value    = "dedicated"
          effect   = "NoSchedule"
        }
      ]
      operator = {
        fargate = "no"
        binPacking = {
          delay = "1h"
        }
      }
    }
  })]

  set_sensitive {
    name  = "harness.ccm.secret.token"
    value = module.cluster-orchestrator.harness_ccm_token
    type  = "string"
  }
}