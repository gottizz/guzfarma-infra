locals {
  common_tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

module "network" {
  source = "../../modules/network"

  project            = var.project
  environment        = var.environment
  single_nat_gateway = var.single_nat_gateway
}

module "security" {
  source = "../../modules/security"

  project                    = var.project
  environment                = var.environment
  vpc_id                     = module.network.vpc_id
  app_subnet_ids             = module.network.app_subnet_ids
  endpoint_route_table_ids   = concat(module.network.app_route_table_ids, module.network.db_route_table_ids)
  enable_interface_endpoints = var.enable_interface_endpoints
}

module "database" {
  source = "../../modules/database"

  project             = var.project
  environment         = var.environment
  db_subnet_ids       = module.network.db_subnet_ids
  sg_db_id            = module.security.sg_db_id
  kms_key_arn         = module.security.kms_key_arn
  multi_az            = var.db_multi_az
  deletion_protection = var.db_deletion_protection

  backup_retention_days = 7
}

module "events" {
  source = "../../modules/events"

  project            = var.project
  environment        = var.environment
  app_subnet_ids     = module.network.app_subnet_ids
  sg_lambda_id       = module.security.sg_lambda_id
  kms_key_arn        = module.security.kms_key_arn
  db_address         = module.database.db_address
  db_port            = module.database.db_port
  db_secret_arn      = module.database.db_secret_arn
  lambdas_source_dir = "${path.root}/../../lambdas"
  ses_sender_email   = var.ses_sender_email
  admin_email        = var.admin_email
  existing_role_arn  = var.lab_role_arn

  reserve_lambda_concurrency = var.reserve_lambda_concurrency
}

module "compute" {
  source = "../../modules/compute"

  project              = var.project
  environment          = var.environment
  vpc_id               = module.network.vpc_id
  app_subnet_ids       = module.network.app_subnet_ids
  sg_alb_id            = module.security.sg_alb_id
  sg_app_id            = module.security.sg_app_id
  kms_key_arn          = module.security.kms_key_arn
  ssm_parameter_prefix = module.security.ssm_parameter_prefix
  payment_secret_arn   = module.security.payment_secret_arn
  db_address           = module.database.db_address
  db_port              = module.database.db_port
  db_secret_arn        = module.database.db_secret_arn
  orders_queue_url     = module.events.orders_queue_url
  orders_queue_arn     = module.events.orders_queue_arn
  existing_role_arn    = var.lab_role_arn

  api_image       = var.api_image
  frontend_image  = var.frontend_image
  min_tasks       = var.min_tasks
  peak_min_tasks  = var.peak_min_tasks
  certificate_arn = var.certificate_arn
}

module "edge" {
  source = "../../modules/edge"

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
  }

  project          = var.project
  environment      = var.environment
  alb_dns_name     = module.compute.alb_dns_name
  alb_arn          = module.compute.alb_arn
  alb_listener_arn = module.compute.alb_listener_arn
  app_subnet_ids   = module.network.app_subnet_ids
  sg_vpclink_id    = module.security.sg_vpclink_id
  vpc_id           = module.network.vpc_id
  sg_alb_id        = module.security.sg_alb_id
}

module "monitoring" {
  source = "../../modules/monitoring"

  project           = var.project
  environment       = var.environment
  alerts_topic_arn  = module.events.alerts_topic_arn
  alb_arn_suffix    = module.compute.alb_arn_suffix
  tg_api_arn_suffix = module.compute.tg_api_arn_suffix
  ecs_cluster_name  = module.compute.ecs_cluster_name
  ecs_service_name  = module.compute.ecs_service_name
  db_instance_id    = module.database.db_instance_id
  dlq_name          = module.events.dlq_name
  stock_lambda_name = module.events.stock_lambda_name

  waf_cloudfront_metric_name = module.edge.waf_cloudfront_metric_name
  waf_alb_metric_name        = module.edge.waf_alb_metric_name
}
