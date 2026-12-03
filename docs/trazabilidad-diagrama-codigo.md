# Trazabilidad: diagrama frente a código

Diagrama de referencia: `docs/arquitectura.png`. Código revisado: rama `fix/diagrama-codigo`, entorno `envs/dev`.

Veredictos: **Coincide** (el código despliega lo dibujado), **Interruptor** (coincide solo con la variable indicada encendida), **Difiere** (el código hace algo distinto y queda documentado).

| # | Elemento del diagrama | Valor dibujado | Archivo y recurso | Línea | Veredicto |
|---|---|---|---|---|---|
| 1 | VPC | 10.0.0.0/16, DNS activado | `modules/network/main.tf` · `aws_vpc.this` | 18-26 | Coincide |
| 2 | Internet Gateway | 1 por VPC | `modules/network/main.tf` · `aws_internet_gateway.this` | 28-31 | Coincide |
| 3 | Subredes públicas | 10.0.1.0/24 y 10.0.2.0/24 | `modules/network/main.tf` · `aws_subnet.public` | 35-47 | Coincide |
| 4 | Subredes app | 10.0.11.0/24 y 10.0.12.0/24 | `modules/network/main.tf` · `aws_subnet.app` | 49-60 | Coincide |
| 5 | Subredes DB | 10.0.21.0/24 y 10.0.22.0/24 | `modules/network/main.tf` · `aws_subnet.db` | 62-73 | Coincide |
| 6 | NAT Gateway | Una por AZ, con EIP | `modules/network/main.tf` · `aws_nat_gateway.this`, `aws_eip.nat` | 13, 77-95 | Interruptor: `single_nat_gateway = false` |
| 7 | Tablas de rutas | Pública → IGW, app → NAT de su AZ, DB sin salida | `modules/network/main.tf` · `aws_route_table.public`, `.app`, `.db` | 100-154 | Coincide (con 1 NAT, ambas rutas app usan la misma NAT) |
| 8 | SG-alb | Entrada desde CloudFront y VPC Link | `modules/security/main.tf` · `alb_cloudfront`, `ingress_sg.alb_vpclink_*` | 37-38, 77-85 | Difiere: abre 80 y 443, no solo 443 |
| 9 | SG-app | Entrada 80/8080 desde ALB; salida 1521 y 443 | `modules/security/main.tf` · `ingress_sg`, `egress_sg`, `app_https` | 39-40, 49-53, 88-95 | Coincide |
| 10 | SG-lambda | Sin entrada; salida 1521 y 443 a endpoints | `modules/security/main.tf` · `lambda_db`, `lambda_endpoints`, `lambda_https` | 52, 54, 99-106 | Difiere: añade salida 443 a 0.0.0.0/0 |
| 11 | SG-ep | Entrada 443 desde app y lambda | `modules/security/main.tf` · `endpoints_app`, `endpoints_lambda` | 43-44 | Coincide |
| 12 | SG-db | Entrada 1521 desde app y lambda, sin acceso público | `modules/security/main.tf` · `db_app`, `db_lambda`; `modules/database/main.tf` · `publicly_accessible = false` | 41-42 | Coincide |
| 13 | Interface Endpoints | ECR api+dkr, Logs, Secrets Manager, SSM, KMS, SQS, SNS, SES, en ambas AZ | `modules/security/main.tf` · `aws_vpc_endpoint.interface` | 16, 163-172 | Interruptor: `enable_interface_endpoints = true` |
| 14 | S3 Gateway Endpoint | Para respaldos RMAN | `modules/security/main.tf` · `aws_vpc_endpoint.s3` | 173-179 | Coincide |
| 15 | RDS Oracle | SE2, Multi-AZ, cifrada con KMS, endpoint único :1521 | `modules/database/main.tf` · `aws_db_instance.this` | — | Interruptor: `db_multi_az = true` |
| 16 | S3 RMAN | Respaldos con S3_INTEGRATION | `modules/database/main.tf` · `aws_s3_bucket.rman` | — | Coincide |
| 17 | SQS pedidos + DLQ | Cola con reintentos hacia DLQ | `modules/events/main.tf` · `orders`, `orders_dlq` | — | Coincide |
| 18 | Lambda notif-pedido → SES | Paso 7 del flujo | `modules/events/main.tf` · `aws_lambda_function.notif` | 56-81 | Pendiente de decisión: el código la deja fuera de la VPC |
| 19 | EventBridge → stock-monitor → SNS | Paso 8, cron diario | `modules/events/main.tf` · `stock_daily`, `aws_lambda_function.stock` | — | Coincide |
| 20 | ECR | Imágenes Docker, regional | `modules/compute/main.tf` · `aws_ecr_repository.api`, `.web` | — | Coincide |
| 21 | ALB y ECS Fargate | ALB en ambas AZ, /api/* → :8080, /* → :80; 2 contenedores | `modules/compute/main.tf` · `aws_lb.this`, `aws_lb_listener_rule.api`, `aws_ecs_task_definition.app` | — | Difiere: sin certificado, no hay listener 443 |
| 22 | Cognito, API Gateway, VPC Link | /api/* autenticado con JWT | `modules/edge/main.tf` · `aws_apigatewayv2_*` | — | Coincide |
| 23 | CloudFront + WAF en borde y ALB | Firewall en ambos niveles | `modules/edge/main.tf` · `aws_cloudfront_distribution.this`, `aws_wafv2_web_acl.cloudfront`, `.alb` | 408-443 | Coincide (origen "api" ahora envía `X-Origin-Verify`) |
| 24 | CloudWatch → SNS → Administrador | Logs y alarmas | `modules/monitoring/main.tf` · 7 alarmas + tablero | 25, 42, 85, 104, 121, 140, 157, 215 | Coincide |

## Diferencias documentadas

- **Fila 8:** el ALB acepta 80 y 443 desde CloudFront porque el origen `alb` de CloudFront habla HTTP. Sin certificado no existe listener 443.
- **Fila 10:** la salida 443 a 0.0.0.0/0 permite que stock-monitor llegue a Secrets Manager y SNS mientras los interface endpoints estén apagados.
- **Fila 21:** `envs/dev/main.tf` no pasa `certificate_arn` al módulo compute ni dominio al módulo edge. Por eso no hay listener 443 ni registro Route 53 (`count = 0`).
- **Filas 6, 13 y 15:** en dev los valores por defecto ahorran costo (`single_nat_gateway = true`, `enable_interface_endpoints = false`, `db_multi_az = false`).

## Cuántas alarmas hay

El código define **7** alarmas: `api_latency_p95`, `api_5xx_rate`, `ecs_cpu`, `rds_cpu`, `rds_free_storage`, `dlq_messages`, `stock_lambda_errors`. El tablero tiene 6 widgets.
