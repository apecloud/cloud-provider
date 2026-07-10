output "kubeconfig" {
  value       = volcenginecc_vke_kubeconfig.default.kubeconfig
  description = "kubeconfig for the vke cluster"
  sensitive   = true
}
