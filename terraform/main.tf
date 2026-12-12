provider "kind" {}

locals {
  kubeconfig_path = pathexpand(var.kubeconfig_path)
}

resource "kind_cluster" "this" {
  name            = var.cluster_name
  node_image      = var.node_image
  wait_for_ready  = true
  kubeconfig_path = local.kubeconfig_path
}

# The kind provider writes the kubeconfig during apply, so use kubectl (rather
# than the kubernetes provider, whose configuration would be unknown at plan
# time) to create the namespace idempotently.
resource "terraform_data" "dev_namespace" {
  triggers_replace = [
    kind_cluster.this.name,
    kind_cluster.this.kubeconfig_path,
    var.namespace,
  ]

  provisioner "local-exec" {
    command = "kubectl create namespace ${var.namespace} --dry-run=client -o yaml | kubectl apply -f -"
    environment = {
      KUBECONFIG = kind_cluster.this.kubeconfig_path
    }
  }

  depends_on = [kind_cluster.this]
}
