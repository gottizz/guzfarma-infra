# Trazabilidad: diagrama frente a código

Diagrama de referencia: `docs/arquitectura.png`. Código revisado: rama `fix/diagrama-codigo`, entorno `envs/dev`.

Veredictos: **Coincide** (el código despliega lo dibujado), **Interruptor** (coincide solo con la variable indicada encendida, ver "Modo demo" en el README), **Difiere** (el código hace algo distinto y queda documentado).

| # | Elemento del diagrama | Valor dibujado | Archivo y recurso | Línea | Veredicto |
|---|---|---|---|---|---|
| 1 | VPC | 10.0.0.0/16, DNS activado | `modules/network/main.tf` · `aws_vpc.this` | 18-26 | Coincide |
| 2 | Internet Gateway | 1 por VPC | `modules/network/main.tf` · `aws_internet_gateway.this` | 28-31 | Coincide |
| 3 | Subredes públicas | 10.0.1.0/24 y 10.0.2.0/24, solo NAT Gateway | `modules/network/main.tf` · `aws_subnet.public` | 35-47 | Coincide |
| 4 | Subredes app | 10.0.11.0/24 y 10.0.12.0/24 | `modules/network/main.tf` · `aws_subnet.app` | 49-60 | Coincide |
| 5 | Subredes DB | 10.0.21.0/24 y 10.0.22.0/24 | `modules/network/main.tf` · `aws_subnet.db` | 62-73 | Coincide |
| 6 | NAT Gateway | Una por AZ, con EIP | `modules/network/main.tf` · `aws_nat_gateway.this`, `aws_eip.nat` | 13, 77-95 | Interruptor: `single_nat_gateway = false` |
| 7 | Tablas de rutas | Pública → IGW, app → NAT de su AZ, DB sin salida | `modules/network/main.tf` · `aws_route_table.public`, `.app`, `.db` | 100-154 | Coincide |
| 8 | SG-alb | Entrada 80 desde CloudFront VPC Origin y desde el VPC Link | `modules/edge/main.tf` · `aws_vpc_security_group_ingress_rule.alb_from_cloudfront`; `modules/security/main.tf` · `ingress_sg.alb_vpclink_*` | 324-345; 35-36 | Coincide |
| 9 | SG-app | Entrada 80/8080 desde ALB; salida 1521 y 443 | `modules/security/main.tf` · `ingress_sg`, `egress_sg`, `app_https` | 39-40, 49-53, 88-95 | Coincide |
| 10 | SG-lambda | Sin entrada; salida 1521 y 443 a endpoints | `modules/security/main.tf` · `lambda_db`, `lambda_endpoints`, `lambda_https` | 52, 54, 99-106 | Difiere: añade salida 443 a 0.0.0.0/0 |
| 11 | SG-ep | Entrada 443 desde app y lambda | `modules/security/main.tf` · `endpoints_app`, `endpoints_lambda` | 43-44 | Coincide |
| 12 | SG-db | Entrada 1521 desde app y lambda, sin acceso público | `modules/security/main.tf` · `db_app`, `db_lambda`; `modules/database/main.tf` · `publicly_accessible = false` | 41-42; 107 | Coincide |
| 13 | Interface Endpoints | ECR api+dkr, Logs, Secrets Manager, SSM, KMS, SQS, SNS, SES, en ambas AZ | `modules/security/main.tf` · `aws_vpc_endpoint.interface` | 16, 163-172 | Interruptor: `enable_interface_endpoints = true` |
| 14 | S3 Gateway Endpoint | Para respaldos RMAN | `modules/security/main.tf` · `aws_vpc_endpoint.s3` | 173-179 | Coincide |
| 15 | RDS Oracle | SE2, Multi-AZ, cifrada con KMS, endpoint único :1521 | `modules/database/main.tf` · `aws_db_instance.this` | 85-123 (multi_az 101, cifrado 102-103, puerto 93) | Interruptor: `db_multi_az = true` |
| 16 | S3 RMAN | Respaldos con S3_INTEGRATION | `modules/database/main.tf` · `aws_s3_bucket.rman`, `aws_db_option_group.this`, `aws_db_instance_role_association.s3` | 133-137, 28-38, 125-129 | Coincide |
| 17 | SQS pedidos + DLQ | Cola con reintentos hacia DLQ | `modules/events/main.tf` · `aws_sqs_queue.orders`, `.orders_dlq` | 22-42 | Coincide |
| 18 | Lambda notif-pedido → SES | Paso 7, fuera de la VPC | `modules/events/main.tf` · `aws_lambda_function.notif`, `aws_lambda_event_source_mapping.orders` | 56-81, 83-92 | Coincide (sin `vpc_config`) |
| 19 | EventBridge → stock-monitor → SNS | Paso 8, cron diario, stock-monitor dentro de la VPC | `modules/events/main.tf` · `aws_cloudwatch_event_rule.stock_daily`, `aws_lambda_function.stock`, `aws_sns_topic.alerts` | 181-195, 145-179, 102-106 | Coincide |
| 20 | ECR | Imágenes Docker, regional | `modules/compute/main.tf` · `aws_ecr_repository.api`, `.web` | 24-56 | Coincide |
| 21 | ALB interno | En las subredes app de ambas AZ, sin IP pública, /api/* → :8080, /* → :80 | `modules/compute/main.tf` · `aws_lb.this` (`internal = true`, `subnets = var.app_subnet_ids`), `aws_lb_listener.http`, `aws_lb_listener.https`, `aws_lb_listener_rule.api` | 92-105, 148-168, 171-186, 189-205 | Difiere: sin certificado no hay listener 443 |
| 22 | ECS Fargate | 2 contenedores: nginx :80 + API :8080, en las dos subredes app | `modules/compute/main.tf` · `aws_ecs_task_definition.app`, `aws_ecs_service.app` | 409-430, 432-480 | Coincide |
| 23 | Cognito, API Gateway, VPC Link | /api/* autenticado con JWT | `modules/edge/main.tf` · `aws_apigatewayv2_*` | — | Coincide |
| 24 | CloudFront + WAF en borde y ALB | CloudFront llega al ALB por VPC Origin (privado); firewall en ambos niveles | `modules/edge/main.tf` · `aws_cloudfront_vpc_origin.alb`, `aws_cloudfront_distribution.this` (`vpc_origin_config`), `aws_wafv2_web_acl.cloudfront`, `.alb` | 306-322, 371-373 | Coincide (el origen "api" ahora envía `X-Origin-Verify`) |
| 25 | CloudWatch → SNS → Administrador | Logs y alarmas | `modules/monitoring/main.tf` · 7 alarmas + tablero | 25, 42, 85, 104, 121, 140, 157, 215 | Coincide |

## Diferencias documentadas

- **Fila 10:** la salida 443 a 0.0.0.0/0 permite que stock-monitor llegue a Secrets Manager y SNS mientras los interface endpoints estén apagados.
- **Fila 21:** el laboratorio no tiene dominio propio. `https_enabled` depende de `var.certificate_arn` (línea 82), que `envs/dev/main.tf` no pasa, así que el ALB escucha solo en el puerto 80 y no existe el listener 443. Tampoco se crea el registro Route 53.
- **Filas 6, 13 y 15:** en dev los valores por defecto ahorran costo (`single_nat_gateway = true`, `enable_interface_endpoints = false`, `db_multi_az = false`). Para la exposición se despliega con el modo demo descrito en el README.
- **Fila 18:** notif-pedido corre fuera de la VPC porque solo habla con SQS y SES. stock-monitor sí corre dentro de la VPC porque consulta Oracle.

## Cambio por la prueba real: ALB interno (10-dic-2026)

En el despliegue de prueba, `/api` con un token válido devolvía **503**: el VPC Link de un HTTP API
no llegaba al ALB porque era público (internet-facing). AWS documenta las integraciones privadas de
HTTP API con un balanceador interno. Se cambió así, código y diagrama a la vez:

- El ALB es **interno** y vive en las subredes app (antes en las públicas).
- CloudFront llega al ALB por un **VPC Origin** (red privada de AWS) en vez de por internet y el IGW.
  El SG del ALB acepta el puerto 80 desde el security group que AWS crea para el VPC Origin; ya no
  usa la prefix list de CloudFront.
- Las subredes públicas quedan solo para las NAT Gateway.

Resultado verificado: `/api/productos` con token por CloudFront llega al contenedor (404 de la
imagen de prueba, antes 503), y la llamada directa a execute-api la bloquea el WAF del ALB (403,
falta `X-Origin-Verify`). Evidencia en `guzfarma-evidencias/pruebas/07-api-tras-alb-interno.txt`.

## Cuántas alarmas hay

El código define **7** alarmas: `api_latency_p95`, `api_5xx_rate`, `ecs_cpu`, `rds_cpu`, `rds_free_storage`, `dlq_messages`, `stock_lambda_errors`. El tablero tiene 6 widgets.
