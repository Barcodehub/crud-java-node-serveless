# 📦 CloudFormation - Pragma Users API

## 🎯 Descripción

Esta es la versión **CloudFormation pura** (sin Serverless Framework) del proyecto Pragma Users API. Implementa exactamente la misma arquitectura pero usando únicamente templates de CloudFormation.

---

## 📊 Comparación: Serverless Framework vs CloudFormation

| Aspecto | Serverless Framework | CloudFormation |
|---------|---------------------|----------------|
| **Líneas de código** | ~200 líneas (serverless.yml) | ~700 líneas (template.yaml) |
| **Simplicidad** | ✅ Más simple y conciso | ⚠️ Más verboso |
| **Control** | ⚠️ Abstracción automática | ✅ Control total |
| **Debugging** | ⚠️ Más difícil ver qué crea | ✅ Todo explícito |
| **Despliegue** | `serverless deploy` | `aws cloudformation deploy` |
| **Recursos creados** | Automático (roles, permisos) | ✅ Manual (tú defines todo) |
| **Dependencias** | Node.js + npm | ❌ Solo AWS CLI |
| **Vendor Lock-in** | Serverless Framework | ✅ 100% AWS nativo |

---

## 🏗️ Arquitectura CloudFormation

### Recursos Definidos en template.yaml

```
template.yaml (700 líneas)
├── Parameters (3)
│   ├── Environment
│   ├── NotificationEmail
│   └── LambdaCodeBucket
│
├── Resources (35)
│   ├── DynamoDB
│   │   └── UsersTable
│   │
│   ├── SQS
│   │   ├── UserCreationQueue
│   │   └── UserCreationQueuePolicy
│   │
│   ├── SNS
│   │   ├── UserNotificationTopic
│   │   └── UserNotificationTopicPolicy
│   │
│   ├── IAM Roles (5)
│   │   ├── GetUserLambdaRole
│   │   ├── CreateUserLambdaRole
│   │   ├── UpdateUserLambdaRole
│   │   ├── DeleteUserLambdaRole
│   │   └── SendEmailWorkerLambdaRole
│   │
│   ├── Lambda Functions (5)
│   │   ├── GetUserFunction
│   │   ├── CreateUserFunction
│   │   ├── UpdateUserFunction
│   │   ├── DeleteUserFunction
│   │   └── SendEmailWorkerFunction
│   │
│   ├── API Gateway HTTP API
│   │   ├── HttpApi
│   │   └── HttpApiStage
│   │
│   └── Integraciones API Gateway (4)
│       ├── GetUserIntegration + Route + Permission
│       ├── CreateUserIntegration + Route + Permission
│       ├── UpdateUserIntegration + Route + Permission
│       └── DeleteUserIntegration + Route + Permission
│
└── Outputs (10)
    ├── ApiUrl
    ├── UsersTableName
    ├── UserCreationQueueUrl
    ├── UserNotificationTopicArn
    └── ARNs de las 5 Lambdas
```

---

## 🚀 Despliegue

### Prerrequisitos

✅ **AWS CLI** configurado
```bash
aws configure
aws sts get-caller-identity
```

✅ **Java 11+** y Gradle
```bash
java -version
```

✅ **Node.js 18+**
```bash
node --version
```

---

### Opción 1: Script Automático (Recomendado)

#### Windows (PowerShell - RECOMENDADO)
```powershell
cd cloudformation
powershell -ExecutionPolicy Bypass -File .\deploy.ps1
```

**O con el script .bat:**
```powershell
cd cloudformation
.\deploy.bat
```

#### Linux/Mac
```bash
cd cloudformation
chmod +x deploy.sh
./deploy.sh
```

**El script hará:**
1. ✅ Compilar código Java
2. ✅ Crear bucket S3 para código Lambda
3. ✅ Subir JAR de Java a S3
4. ✅ Empaquetar y subir código Node.js a S3
5. ✅ Subir template CloudFormation a S3 (evita problemas de encoding)
6. ✅ Desplegar stack completo

**Tiempo estimado**: 5-7 minutos

**⚠️ NOTA para Windows**: Si tienes problemas de encoding con el script `.bat`, usa el script de PowerShell `.ps1` que maneja mejor la codificación UTF-8.

---

### Opción 2: Despliegue Manual

#### Paso 1: Compilar código Java
```bash
cd java-app
./gradlew clean shadowJar
cd ..
```

#### Paso 2: Crear bucket S3
```bash
export ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
export BUCKET_NAME="pragma-users-cloudformation-lambda-code-${ACCOUNT_ID}"
aws s3 mb s3://${BUCKET_NAME} --region us-east-2
```

#### Paso 3: Subir código a S3
```bash
# JAR de Java
aws s3 cp java-app/build/libs/users-api-1.0-SNAPSHOT.jar \
    s3://${BUCKET_NAME}/java/users-api-1.0-SNAPSHOT.jar

# Código Node.js
cd node-app
zip -r lambda.zip index.js node_modules
aws s3 cp lambda.zip s3://${BUCKET_NAME}/node/lambda.zip
cd ..
```

#### Paso 4: Desplegar stack
```bash
aws cloudformation deploy \
    --template-file cloudformation/template.yaml \
    --stack-name pragma-users-cloudformation \
    --parameter-overrides \
        Environment=dev \
        NotificationEmail=tu-email@pragma.com.co \
        LambdaCodeBucket=${BUCKET_NAME} \
        JavaLambdaS3Key=java/users-api-1.0-SNAPSHOT.jar \
        NodeLambdaS3Key=node/lambda.zip \
    --capabilities CAPABILITY_NAMED_IAM \
    --region us-east-2
```

---

## 📡 Obtener URL del API

```bash
aws cloudformation describe-stacks \
    --stack-name pragma-users-cloudformation \
    --region us-east-2 \
    --query 'Stacks[0].Outputs[?OutputKey==`ApiUrl`].OutputValue' \
    --output text
```

**Resultado**:
```
https://abc123xyz.execute-api.us-east-2.amazonaws.com
```

---

## 🧪 Pruebas

### Probar con cURL

```bash
# Obtener la URL del API
API_URL=$(aws cloudformation describe-stacks \
    --stack-name pragma-users-cloudformation \
    --region us-east-2 \
    --query 'Stacks[0].Outputs[?OutputKey==`ApiUrl`].OutputValue' \
    --output text)

# Crear usuario
curl -X POST ${API_URL}/users \
  -H "Content-Type: application/json" \
  -d '{"name":"Test User","email":"test@pragma.com.co"}'

# Obtener usuario
curl ${API_URL}/users/{USER_ID}

# Actualizar usuario
curl -X PUT ${API_URL}/users/{USER_ID} \
  -H "Content-Type: application/json" \
  -d '{"name":"Test Updated","email":"updated@pragma.com.co"}'

# Eliminar usuario
curl -X DELETE ${API_URL}/users/{USER_ID}
```

### Probar con Postman

1. Importa la colección: `../Pragma-Users-API.postman_collection.json`
2. Actualiza la variable `base_url` con la URL del API
3. Ejecuta las pruebas

---

## 🔍 Monitoreo

### Ver estado del stack
```bash
aws cloudformation describe-stacks \
    --stack-name pragma-users-cloudformation \
    --region us-east-2
```

### Ver recursos creados
```bash
aws cloudformation describe-stack-resources \
    --stack-name pragma-users-cloudformation \
    --region us-east-2
```

### Ver logs de una Lambda
```bash
aws logs tail /aws/lambda/pragma-users-cloudformation-createUser \
    --follow --region us-east-2
```

### Ver eventos del stack (útil para debugging)
```bash
aws cloudformation describe-stack-events \
    --stack-name pragma-users-cloudformation \
    --region us-east-2 \
    --max-items 20
```

---

## 🛠️ Comandos Útiles

### Actualizar el stack después de cambios
```bash
cd cloudformation
./deploy.bat  # o ./deploy.sh en Linux/Mac
```

### Ver outputs del stack
```bash
aws cloudformation describe-stacks \
    --stack-name pragma-users-cloudformation \
    --region us-east-2 \
    --query 'Stacks[0].Outputs' \
    --output table
```

### Validar template antes de desplegar
```bash
aws cloudformation validate-template \
    --template-body file://cloudformation/template.yaml \
    --region us-east-2
```

### Eliminar el stack completo
```bash
aws cloudformation delete-stack \
    --stack-name pragma-users-cloudformation \
    --region us-east-2
```

**⚠️ ADVERTENCIA**: Esto eliminará TODOS los recursos (DynamoDB, Lambdas, SQS, SNS, etc.)

---

## 📋 Diferencias Clave con Serverless Framework

### 1. Roles IAM (Explícitos vs Automáticos)

**Serverless Framework** (automático):
```yaml
functions:
  getUser:
    iamRoleStatements:
      - Effect: Allow
        Action: dynamodb:GetItem
        Resource: !GetAtt UsersTable.Arn
```

**CloudFormation** (manual):
```yaml
GetUserLambdaRole:
  Type: AWS::IAM::Role
  Properties:
    AssumeRolePolicyDocument:
      Version: '2012-10-17'
      Statement:
        - Effect: Allow
          Principal:
            Service: lambda.amazonaws.com
          Action: sts:AssumeRole
    Policies:
      - PolicyName: DynamoDBReadPolicy
        PolicyDocument:
          Version: '2012-10-17'
          Statement:
            - Effect: Allow
              Action: dynamodb:GetItem
              Resource: !GetAtt UsersTable.Arn
```

### 2. API Gateway (Implícito vs Explícito)

**Serverless Framework**:
```yaml
functions:
  getUser:
    events:
      - httpApi:
          path: /users/{id}
          method: GET
```

**CloudFormation** (necesitas 4 recursos):
```yaml
HttpApi:
  Type: AWS::ApiGatewayV2::Api
  
GetUserIntegration:
  Type: AWS::ApiGatewayV2::Integration
  
GetUserRoute:
  Type: AWS::ApiGatewayV2::Route
  
GetUserPermission:
  Type: AWS::Lambda::Permission
```

### 3. Código Lambda (Inline vs S3)

**Serverless Framework**: Empaqueta y sube automáticamente
```yaml
functions:
  getUser:
    handler: com.pragma.handler.UserHandler::getUser
    package:
      artifact: java-app/build/libs/users-api.jar
```

**CloudFormation**: Debes subir manualmente a S3
```yaml
GetUserFunction:
  Type: AWS::Lambda::Function
  Properties:
    Code:
      S3Bucket: !Ref LambdaCodeBucket
      S3Key: java/users-api.jar
```

---

## ✅ Validación de Seguridad

Todas las validaciones de seguridad se cumplen igual que en Serverless Framework:

| Validación | Estado | Recurso CloudFormation |
|------------|--------|------------------------|
| DynamoDB privada | ✅ | `UsersTable` + Roles IAM específicos |
| SQS solo recibe desde createUser | ✅ | `UserCreationQueuePolicy` |
| createUser envía mensaje a SQS | ✅ | `CreateUserFunction` + Role IAM |
| Lambda Worker dispara con SQS | ✅ | `SendEmailWorkerEventSourceMapping` |
| SQS accedido solo por 2 lambdas | ✅ | `UserCreationQueuePolicy` (2 statements) |
| SNS accedido solo desde Worker | ✅ | `UserNotificationTopicPolicy` |

---

## 🎯 Ventajas de CloudFormation Puro

✅ **Control Total**: Defines exactamente cada recurso  
✅ **Sin Dependencias**: Solo necesitas AWS CLI  
✅ **Debugging**: Ves exactamente qué se crea  
✅ **AWS Nativo**: 100% compatible con todas las features de AWS  
✅ **Auditoría**: Todo explícito en el template  
✅ **Reutilizable**: Puedes usar el template en cualquier cuenta AWS  

---

## ⚠️ Desventajas vs Serverless Framework

❌ **Verboso**: 700 líneas vs 200 líneas  
❌ **Más trabajo**: Tienes que definir todo manualmente  
❌ **Gestión de código**: Debes subir a S3 manualmente  
❌ **Menos plugins**: No hay ecosistema de plugins como Serverless  

---

## 📚 Recursos

- [AWS CloudFormation User Guide](https://docs.aws.amazon.com/cloudformation/)
- [CloudFormation Template Reference](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/template-reference.html)
- [AWS Lambda CloudFormation](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/aws-resource-lambda-function.html)
- [API Gateway V2 CloudFormation](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/aws-resource-apigatewayv2-api.html)

---

## 🔧 Troubleshooting

### Problema: Error de encoding en Windows

Si ves este error:
```
'charmap' codec can't decode byte 0x8d in position 14826: character maps to <undefined>
```

**Solución**: Usa el script de PowerShell en lugar del .bat:
```powershell
powershell -ExecutionPolicy Bypass -File .\deploy.ps1
```

Ver más soluciones en **[TROUBLESHOOTING.md](./TROUBLESHOOTING.md)**

### Error: "Bucket already exists"
El bucket S3 debe ser globalmente único. El script lo crea con tu Account ID para evitar colisiones.

### Error: "Template validation error"
Verifica la sintaxis YAML:
```bash
aws cloudformation validate-template --template-body file://template.yaml
```

### Error: "Insufficient permissions"
Asegúrate de tener permisos para:
- CloudFormation (crear stacks)
- Lambda (crear funciones)
- IAM (crear roles)
- DynamoDB, SQS, SNS, API Gateway

### Stack queda en "ROLLBACK_IN_PROGRESS"
Ve los eventos del stack para ver qué falló:
```bash
aws cloudformation describe-stack-events \
    --stack-name pragma-users-cloudformation \
    --region us-east-2
```

---

## 📊 Métricas del Template

| Métrica | Valor |
|---------|-------|
| **Total de líneas** | ~700 |
| **Parámetros** | 5 |
| **Recursos** | 35 |
| **Outputs** | 10 |
| **Roles IAM** | 5 |
| **Lambdas** | 5 |
| **Políticas de seguridad** | 2 |

---

**Autor**: Pragma  
**Versión**: 1.0  
**Fecha**: 2026-01-07

