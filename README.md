# terraform-aws-eks-harness-cluster-orchestrator

terraform for all-in-one deployment of ccm cluster orchestrator on eks

## eks

`eks.tf`

provision an EKS cluster with a single dedicated node to run the orchestrator and delegate

create a harness delegate token, deploy a delegate using helm, and create a k8s and ccm k8s connector at the account level

## orchestrator

`orchestrator.tf`

deploy the orchestrator into the cluster using helm

configure the cluster for 100% spot usage
