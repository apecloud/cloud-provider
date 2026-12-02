provider "volcenginecc" {
  access_key = var.access_key
  secret_key = var.secret_key
  region     = var.region
}

# create vpc
resource "volcenginecc_vpc_vpc" "default" {
  vpc_name   = "${var.cluster_name}-vpc"
  cidr_block = "172.16.0.0/16"
  tags = [
    {
      key   = "owner"
      value = var.owner
    }
  ]
}

# create subnet
resource "volcenginecc_vpc_subnet" "default" {
  subnet_name = "${var.cluster_name}-subnet"
  cidr_block  = "172.16.0.0/24"
  // volcengine seems to have removed the volcenginecc_zones datasource, hack it for now
  zone_id = "${var.region}-a"
  vpc_id  = volcenginecc_vpc_vpc.default.id
}

# create security group
resource "volcenginecc_vpc_security_group" "default" {
  security_group_name = "${var.cluster_name}-security-group"
  vpc_id              = volcenginecc_vpc_vpc.default.id
}

# create vke cluster
resource "volcenginecc_vke_cluster" "default" {
  name                      = var.cluster_name
  description               = "created by terraform"
  project_name              = "default"
  delete_protection_enabled = false
  irsa_config = {
    enabled = false
  }
  cluster_config = {
    subnet_ids                       = [volcenginecc_vpc_subnet.default.id]
    api_server_public_access_enabled = true
    api_server_public_access_config = {
      public_access_network_config = {
        # 3: Pay-as-you-go by actual traffic
        billing_type = 3
        bandwidth    = 100
      }
    }
    resource_public_access_default_enabled = true
  }
  pods_config = {
    pod_network_mode = "VpcCniShared"
    vpc_cni_config = {
      subnet_ids = [volcenginecc_vpc_subnet.default.id]
    }
  }
  services_config = {
    service_cidrsv_4 = ["172.30.0.0/18"]
  }
  logging_config = {
    log_setups = [
      {
        log_type = "KubeApiServer"
        enabled  = true
        log_ttl  = 60
      }
    ]
  }
  tags = [
    {
      key   = "owner"
      value = var.owner
    }
  ]
}

# query the image_id which match the specified image_name
# data "volcenginecc_images" "default" {
#   name_regex = "veLinux 2.0"
# }

# create vke node pool
resource "volcenginecc_vke_node_pool" "default" {
  cluster_id = volcenginecc_vke_cluster.default.id
  name       = "${var.cluster_name}-node-pool"
  management = {
    enabled = false
  }
  auto_scaling = {
    enabled          = true
    min_replicas     = 0
    max_replicas     = 5
    desired_replicas = 3
  }
  node_config = {
    instance_type_ids = [
      "ecs.g4il.2xlarge",
      "ecs.g4i.2xlarge",
      "ecs.g3al.2xlarge",
      "ecs.g3il.2xlarge"
    ]
    subnet_ids = [volcenginecc_vpc_subnet.default.id]
    # volcengine seems to have removed the volcenginecc_images datasource
    # so directly get from documents (https://docs.volcengine.com/docs/vke/overview-of-operating-system-images?lang=zh)
    # the image is veLinux 2.0 64 bit
    # image_id = "image-yd6lmt386vgqef1r7xpu" # beijing
    image_id = "image-yd63gowkpwgfwsu1z73h" # guangzhou
    # image_id = "image-yd7m6t27j4m05k8nxjhb" # shanghai
    system_volume = {
      type = "ESSD_PL0"
      size = 200
    }
    # data_volumes {
    #   type        = "ESSD_PL0"
    #   size        = 200
    #   mount_point = "/tf1"
    # }
    security = {
      login = {
        password = base64encode(var.node_root_password)
      }
      security_group_ids = [volcenginecc_vpc_security_group.default.id]
    }
    additional_container_storage_enabled = false
    instance_charge_type                 = "PostPaid"
    name_prefix                          = var.cluster_name
    project_name                         = "default"
    tags = [
      {
        key   = "owner"
        value = var.owner
      }
    ]
  }
  kubernetes_config = {
    cordon = false
  }
  tags = [
    {
      key   = "owner"
      value = var.owner
    }
  ]
}

resource "volcenginecc_vke_addon" "coredns" {
  depends_on = [volcenginecc_vke_node_pool.default]
  cluster_id = volcenginecc_vke_cluster.default.id
  name       = "core-dns"
  # below is default config
  # config = jsonencode(
  #   {
  #     Resources = {
  #       Limits = {
  #         Memory = "4Gi"
  #       }
  #       Requests = {
  #         Cpu    = "2"
  #         Memory = "4Gi"
  #       }
  #     }
  #   }
  # )
}

resource "volcenginecc_vke_addon" "csi-ebs" {
  depends_on = [volcenginecc_vke_node_pool.default]
  cluster_id = volcenginecc_vke_cluster.default.id
  name       = "csi-ebs"
  # below is default config
  # config = jsonencode(
  #   {
  #     CsiAttacher = {
  #       Resources = {
  #         Limits = {
  #           Cpu    = "0.3"
  #           Memory = "900Mi"
  #         }
  #         Requests = {
  #           Cpu    = "0.01"
  #           Memory = "20Mi"
  #         }
  #       }
  #     }
  #     CsiEbsDriver = {
  #       Resources = {
  #         Limits = {
  #           Cpu    = "0.7"
  #           Memory = "1Gi"
  #         }
  #         Requests = {
  #           Cpu    = "0.01"
  #           Memory = "20Mi"
  #         }
  #       }
  #     }
  #     CsiProvisioner = {
  #       Resources = {
  #         Limits = {
  #           Cpu    = "0.3"
  #           Memory = "900Mi"
  #         }
  #         Requests = {
  #           Cpu    = "0.01"
  #           Memory = "20Mi"
  #         }
  #       }
  #     }
  #     CsiResizer = {
  #       Resources = {
  #         Limits = {
  #           Cpu    = "0.3"
  #           Memory = "800Mi"
  #         }
  #         Requests = {
  #           Cpu    = "0.01"
  #           Memory = "20Mi"
  #         }
  #       }
  #     }
  #     CsiSnapshotter = {
  #       Resources = {
  #         Limits = {
  #           Cpu    = "0.3"
  #           Memory = "300Mi"
  #         }
  #         Requests = {
  #           Cpu    = "0.01"
  #           Memory = "20Mi"
  #         }
  #       }
  #     }
  #     EnableWaitAPIServerClusterIPReady = false
  #     LivenessProbe = {
  #       Resources = {
  #         Limits = {
  #           Cpu    = "0.1"
  #           Memory = "100Mi"
  #         }
  #         Requests = {
  #           Cpu    = "0.01"
  #           Memory = "20Mi"
  #         }
  #       }
  #     }
  #     NodeAllocatedVolumesMetricEnabled = false
  #     NodeHealthPort                    = 9808
  #     NodeMetricsEndpointPort           = 11815
  #   }
  # )
}

resource "volcenginecc_vke_kubeconfig" "default" {
  cluster_id     = volcenginecc_vke_cluster.default.id
  type           = "Public"
  valid_duration = 43800 # 5 years
}

locals {
  kubeconfig = yamldecode(base64decode(volcenginecc_vke_kubeconfig.default.kubeconfig))
}
