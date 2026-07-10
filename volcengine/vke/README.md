## Get started
- use `terraform output -raw kubeconfig | base64 -d` to get kubeconfig

## Issues
- coredns addon can't be removed, use `terraform state rm volcengine_vke_addon.coredns` to remove from state
- 2026-07-09 今天在创建的时候碰到了下面的报错
    ```
    volcengine_vke_node_pool.default: Creating...
    ╷
    │ Error: error on creating nodePoolService  "", NotFound.instanceType: The specified InstanceType ecs.g4i.2xlarge is not found.
    │ 	status code: 404, request id: 20260709150345061BA34DFDD8FB8A15A3
    │ 
    │   with volcengine_vke_node_pool.default,
    │   on main.tf line 81, in resource "volcengine_vke_node_pool" "default":
    │   81: resource "volcengine_vke_node_pool" "default" {
    │ 
    ╵
    [ble: exit 1]
    ```
    最后手动创建的 nodepool
- 现在有个新的 provider volcenginecc, 貌似取代了原来的 volcengine
