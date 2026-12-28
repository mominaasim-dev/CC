locals {
  env_config = {
    dev = {
      vpc_cidr         = "10.10.0.0/16"
      subnet_cidr      = "10.10.1.0/24"
      az               = "ap-southeast-1a"
      start_at         = "08:00"
      stop_at          = "18:00"
      expires_at       = "2026-12-31T23:59:59+05:00"
      auto_destroy     = false
      destroy_approved = false
    }
    test = {
      vpc_cidr         = "10.20.0.0/16"
      subnet_cidr      = "10.20.1.0/24"
      az               = "ap-southeast-1a"
      start_at         = "08:00"
      stop_at          = "18:00"
      expires_at       = "2026-12-31T23:59:59+05:00"
      auto_destroy     = true
      destroy_approved = false
    }
    demo = {
      vpc_cidr         = "10.30.0.0/16"
      subnet_cidr      = "10.30.1.0/24"
      az               = "ap-southeast-1a"
      start_at         = "09:00"
      stop_at          = "17:00"
      expires_at       = "2026-12-31T23:59:59+05:00"
      auto_destroy     = true
      destroy_approved = false
    }
  }

  env           = terraform.workspace
  cfg           = local.env_config[local.env]
  project       = "project4"
  owner         = "mominaasim-dev"
  timezone      = "Asia/Karachi"
  schedule      = "office-hours"
  instance_type = "t3.micro"
  ami_id        = "ami-00e5edbec5592db7b" # Ubuntu 22.04 us-east-1
}

module "network" {
  source      = "./modules/network"
  project     = local.project
  environment = local.env
  vpc_cidr    = local.cfg.vpc_cidr
  subnet_cidr = local.cfg.subnet_cidr
  az          = local.cfg.az
}

module "instances" {
  source           = "./modules/instances"
  project          = local.project
  environment      = local.env
  instance_type    = local.instance_type
  subnet_id        = module.network.subnet_id
  sg_id            = module.network.sg_id
  schedule         = local.schedule
  start_at         = local.cfg.start_at
  stop_at          = local.cfg.stop_at
  timezone         = local.timezone
  expires_at       = local.cfg.expires_at
  auto_destroy     = local.cfg.auto_destroy
  destroy_approved = local.cfg.destroy_approved
  owner            = local.owner
  ami_id           = local.ami_id
}
