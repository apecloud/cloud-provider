## Get started
- use `terraform output -raw kubeconfig | base64 -d` to get kubeconfig

## Issues
- coredns addon can't be removed, use `terraform state rm volcenginecc_vke_addon.coredns` to remove from state
 