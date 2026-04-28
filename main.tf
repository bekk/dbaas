locals {
  instance_names = toset([
    "itworks"
  ])
}

module "postgres" {
  source     = "./modules/db"
  for_each   = local.instance_names
  name       = each.key
  depends_on = [module.addons]
}

output "postgres_creds" {
  value = {
    for name, instance in module.postgres : name => nonsensitive(instance.credentials)
  }
}
