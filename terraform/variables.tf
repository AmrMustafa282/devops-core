variable "cluster_name" {
  description = "Name of the local kind cluster."
  type        = string
  default     = "devops-core"
}

variable "node_image" {
  description = "kind node image (must match a kindest/node tag)."
  type        = string
  default     = "kindest/node:v1.34.8"
}

variable "namespace" {
  description = "Namespace created after the cluster is ready."
  type        = string
  default     = "dev"
}

variable "kubeconfig_path" {
  description = "Where the kind provider writes the cluster kubeconfig."
  type        = string
  default     = "~/.kube/devops-core-config"
}
