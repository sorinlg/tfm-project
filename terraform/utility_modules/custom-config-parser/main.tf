#######################################################
# tf-manage metadata
#######################################################
data "external" "root_dir" {
  program = ["/bin/sh", "-c", "jq -n --arg root_dir_path \"$(git rev-parse --show-toplevel)\" '{\"value\": $root_dir_path}'"]
}

data "external" "app_version" {
  program = ["/bin/sh", "-c", "jq -n --arg version \"$(git branch --show-current)#$(git rev-parse --short HEAD)\" '{\"value\": $version}'"]
}

module "config_deepmerge" {
  source  = "cloudposse/config/yaml//modules/deepmerge"
  version = "0.5.0"
  # insert the 1 required variable here

  maps = [
    # last item wins
    local.tfm_metadata_raw.global,
    local.tfm_metadata_raw.project,
    local.tfm_metadata_raw.env,
    local.tfm_metadata_raw.module,
  ]
}

locals {
  # get the root directory of the git repository
  root_dir = data.external.root_dir.result.value

  # get the application version
  app_version = data.external.app_version.result.value

  # get the path to the configuration folder from .tfm.yaml
  tfm_config_yaml = yamldecode(file("${local.root_dir}/.tfm.yaml"))
  config_path     = local.tfm_config_yaml.env_rel_path

  tfm_config_paths = {
    global  = "${local.root_dir}/${local.config_path}/global.yaml"
    project = "${local.root_dir}/${local.config_path}/${var.tfm_product}/project.yaml"
    env     = "${local.root_dir}/${local.config_path}/${var.tfm_product}/${var.tfm_env}/environment.yaml"
    module  = "${local.root_dir}/${local.config_path}/${var.tfm_product}/${var.tfm_env}/${var.tfm_module}/module.yaml"
  }

  # build the configuration metadata
  tfm_metadata_raw = {
    global  = try(yamldecode(try(file(local.tfm_config_paths.global))), {})
    project = try(yamldecode(try(file(local.tfm_config_paths.project))), {})
    env     = try(yamldecode(try(file(local.tfm_config_paths.env))), {})
    module  = try(yamldecode(try(file(local.tfm_config_paths.module))), {})
  }

  tfm_metadata_parsed = module.config_deepmerge.merged
}

output "app_version" {
  value = local.app_version
}

output "root_dir" {
  value = local.root_dir
}

output "config_path" {
  value = local.config_path
}

output "tfm_config" {
  value = local.tfm_metadata_parsed
}

output "tfm_config_raw" {
  value = local.tfm_metadata_raw
}
