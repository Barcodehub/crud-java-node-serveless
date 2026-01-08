# 🚀 Guía Rápida de Comandos - Pragma Users API

## 📋 Verificación de Stacks Desplegados

### Ver estado de ambos stacks
```powershell
# CloudFormation
aws cloudformation describe-stacks --stack-name pragma-users-cloudformation --region us-east-2 --query "Stacks[0].StackStatus"

# Serverless Framework (internamente usa CloudFormation)
aws cloudformation describe-stacks --stack-name pragma-users-serverless-dev --region us-east-2 --query "Stacks[0].StackStatus"
```

### Listar todos los recursos
```powershell
# CloudFormation
aws cloudformation list-stack-resources --stack-name pragma-users-cloudformation --region us-east-2

# Serverless
aws cloudformation list-stack-resources --stack-name pragma-users-serverless-dev --region us-east-2
```

---

## 🧪 Probar los Endpoints

### API de CloudFormation
```bash
# URL Base
BASE_URL="https://7a10hy4un9.execute-api.us-east-2.amazonaws.com"

# 1. Crear usuario
curl -X POST $BASE_URL/users \
  -H "Content-Type: application/json" \
  -d '{"name":"Ana Garcia","email":"ana@test.com"}'

# Respuesta: {"id":"uuid-generado","message":"User created and queued"}

# 2. Obtener usuario (usa el ID de la respuesta anterior)
curl $BASE_URL/users/uuid-generado

# 3. Actualizar usuario
curl -X PUT $BASE_URL/users/uuid-generado \
  -H "Content-Type: application/json" \
  -d '{"name":"Ana Updated","email":"ana.new@test.com"}'

# 4. Eliminar usuario
curl -X DELETE $BASE_URL/users/uuid-generado
```

### API de Serverless Framework
```bash
# URL Base
BASE_URL="https://j2tfrqvvjd.execute-api.us-east-2.amazonaws.com"

# Los mismos comandos pero con la URL de Serverless
```

---

## 📊 Monitoreo en Tiempo Real

### Ver logs de Lambda
```powershell
# CloudFormation - Crear Usuario (Java)
aws logs tail /aws/lambda/pragma-users-cloudformation-createUser --region us-east-2 --follow

# Serverless - Crear Usuario (Java)
aws logs tail /aws/lambda/pragma-users-serverless-dev-createUser --region us-east-2 --follow

# CloudFormation - Worker (Node.js)
aws logs tail /aws/lambda/pragma-users-cloudformation-sendEmailWorker --region us-east-2 --follow
```

### Ver mensajes en SQS
```powershell
# CloudFormation
aws sqs get-queue-attributes \
  --queue-url https://sqs.us-east-2.amazonaws.com/545809281156/pragma-users-cloudformation-queue \
  --attribute-names ApproximateNumberOfMessages \
  --region us-east-2

# Serverless
aws sqs get-queue-attributes \
  --queue-url https://sqs.us-east-2.amazonaws.com/545809281156/pragma-users-serverless-dev-queue \
  --attribute-names ApproximateNumberOfMessages \
  --region us-east-2
```

---

## 🗄️ Operaciones en DynamoDB

### Listar usuarios
```powershell
# CloudFormation
aws dynamodb scan \
  --table-name pragma-users-cloudformation-users-table \
  --region us-east-2

# Serverless
aws dynamodb scan \
  --table-name pragma-users-serverless-table \
  --region us-east-2
```

### Obtener un usuario específico
```powershell
# CloudFormation
aws dynamodb get-item \
  --table-name pragma-users-cloudformation-users-table \
  --key '{"id":{"S":"uuid-del-usuario"}}' \
  --region us-east-2

# Serverless
aws dynamodb get-item \
  --table-name pragma-users-serverless-table \
  --key '{"id":{"S":"uuid-del-usuario"}}' \
  --region us-east-2
```

---

## 🔄 Redespliegue

### CloudFormation
```powershell
cd cloudformation
powershell -ExecutionPolicy Bypass -File .\deploy.ps1
```

### Serverless Framework
```powershell
npx serverless deploy
```

---

## 🗑️ Eliminar Recursos

### CloudFormation
```powershell
# Eliminar stack (elimina TODOS los recursos)
aws cloudformation delete-stack --stack-name pragma-users-cloudformation --region us-east-2

# Esperar a que termine
aws cloudformation wait stack-delete-complete --stack-name pragma-users-cloudformation --region us-east-2

# Eliminar bucket S3 de código (se crea fuera del stack)
aws s3 rb s3://pragma-users-cloudformation-lambda-code-545809281156 --force --region us-east-2
```

### Serverless Framework
```powershell
npx serverless remove
```

---

## 📧 Confirmar Suscripción SNS

Después del primer despliegue, debes confirmar la suscripción SNS:

1. Revisa tu email: `brayan.barco@pragma.com.co`
2. Busca un email de "AWS Notifications"
3. Click en "Confirm subscription"
4. Ahora recibirás notificaciones cuando se creen usuarios

---

## 🔍 Troubleshooting

### Ver eventos del stack
```powershell
aws cloudformation describe-stack-events \
  --stack-name pragma-users-cloudformation \
  --region us-east-2 \
  --max-items 20 \
  --query 'StackEvents[*].[Timestamp,ResourceStatus,ResourceType,ResourceStatusReason]' \
  --output table
```

### Ver errores de Lambda
```powershell
# Últimos 10 errores
aws logs filter-log-events \
  --log-group-name /aws/lambda/pragma-users-cloudformation-createUser \
  --filter-pattern "ERROR" \
  --region us-east-2 \
  --max-items 10
```

### Verificar permisos IAM
```powershell
# Ver rol de una Lambda
aws iam get-role --role-name pragma-users-cloudformation-createUser-role --region us-east-2

# Ver políticas adjuntas
aws iam list-attached-role-policies --role-name pragma-users-cloudformation-createUser-role
```

---

## 🎯 Testing Completo del Flujo Event-Driven

### Flujo: POST → DynamoDB → SQS → Worker → SNS → Email

```powershell
# 1. Crear usuario (desencadena todo el flujo)
curl -X POST https://7a10hy4un9.execute-api.us-east-2.amazonaws.com/users \
  -H "Content-Type: application/json" \
  -d '{"name":"Test Flow","email":"test@example.com"}'

# 2. Verificar que se guardó en DynamoDB
aws dynamodb scan --table-name pragma-users-cloudformation-users-table --region us-east-2

# 3. Ver mensaje en SQS (debe aparecer y desaparecer rápidamente)
aws sqs get-queue-attributes \
  --queue-url https://sqs.us-east-2.amazonaws.com/545809281156/pragma-users-cloudformation-queue \
  --attribute-names All \
  --region us-east-2

# 4. Ver logs del Worker procesando
aws logs tail /aws/lambda/pragma-users-cloudformation-sendEmailWorker --region us-east-2 --since 1m

# 5. Revisar tu email: deberías recibir "Bienvenido a Pragma Users"
```

---

## 📊 Métricas y Costos

### Ver invocaciones de Lambda
```powershell
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Invocations \
  --dimensions Name=FunctionName,Value=pragma-users-cloudformation-createUser \
  --start-time 2026-01-07T00:00:00Z \
  --end-time 2026-01-07T23:59:59Z \
  --period 3600 \
  --statistics Sum \
  --region us-east-2
```

### Estimar costos
```powershell
# Ver uso de DynamoDB
aws dynamodb describe-table \
  --table-name pragma-users-cloudformation-users-table \
  --query 'Table.TableSizeBytes' \
  --region us-east-2

# Ver requests de API Gateway
aws cloudwatch get-metric-statistics \
  --namespace AWS/ApiGateway \
  --metric-name Count \
  --dimensions Name=ApiName,Value=pragma-users-cloudformation-api \
  --start-time 2026-01-07T00:00:00Z \
  --end-time 2026-01-07T23:59:59Z \
  --period 86400 \
  --statistics Sum \
  --region us-east-2
```

**Costo estimado mensual** (uso moderado):
- Lambda: $0.20 (primeros 1M requests gratis)
- DynamoDB: $0.00 (free tier hasta 25 GB)
- API Gateway: $1.00 (primeros 1M requests a $1.00/millón)
- SQS: $0.00 (free tier 1M requests)
- SNS: $0.00 (free tier 1,000 emails)
- **Total: ~$1.20/mes** con free tier

---

## 🔐 Seguridad - Verificación

### Verificar políticas de SQS
```powershell
aws sqs get-queue-attributes \
  --queue-url https://sqs.us-east-2.amazonaws.com/545809281156/pragma-users-cloudformation-queue \
  --attribute-names Policy \
  --region us-east-2
```

### Verificar políticas de SNS
```powershell
aws sns get-topic-attributes \
  --topic-arn arn:aws:sns:us-east-2:545809281156:pragma-users-cloudformation-topic \
  --region us-east-2
```

---

## 💡 Tips Útiles

### Aliases para PowerShell
Agrega esto a tu `$PROFILE`:

```powershell
# Aliases para el proyecto
function cf-status { aws cloudformation describe-stacks --stack-name pragma-users-cloudformation --region us-east-2 --query "Stacks[0].StackStatus" }
function cf-logs { param($func) aws logs tail "/aws/lambda/pragma-users-cloudformation-$func" --region us-east-2 --follow }
function cf-test { curl -X POST https://7a10hy4un9.execute-api.us-east-2.amazonaws.com/users -H "Content-Type: application/json" -d '{"name":"Test","email":"test@example.com"}' }
```

Uso:
```powershell
cf-status        # Ver estado del stack
cf-logs createUser  # Ver logs de createUser
cf-test          # Crear un usuario de prueba
```

---

## 📚 Referencias

- [Documentación AWS Lambda](https://docs.aws.amazon.com/lambda/)
- [Documentación DynamoDB](https://docs.aws.amazon.com/dynamodb/)
- [Documentación SQS](https://docs.aws.amazon.com/sqs/)
- [Documentación SNS](https://docs.aws.amazon.com/sns/)
- [Serverless Framework](https://www.serverless.com/framework/docs/)
- [CloudFormation](https://docs.aws.amazon.com/cloudformation/)

---

**Fecha**: Enero 2026  
**Autor**: Brayan Barco  
**Proyecto**: Pragma Users API - Serverless Event-Driven

