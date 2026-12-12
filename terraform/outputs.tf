output "cluster_name" {
  description = "kind cluster name."
  value       = kind_cluster.this.name
}

output "context_name" {
  description = "kubectl context for the cluster."
  value       = kind_cluster.this.context_name
}

output "kubeconfig_path" {
  description = "Path to the generated kubeconfig."
  value       = local.kubeconfig_path
}

output "namespace" {
  description = "Namespace created by Terraform."
  value       = var.namespace
}
