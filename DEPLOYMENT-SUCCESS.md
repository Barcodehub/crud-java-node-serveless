# 🎉 DESPLIEGUE EXITOSO - Pragma Users Serverless API

## ✅ Estado del Despliegue
**Fecha**: 2026-01-06  
**Estado**: ✓ COMPLETADO  
**Región AWS**: us-east-2 (Ohio)  
**Stack CloudFormation**: pragma-users-serverless-dev  

---

## 🌐 API Gateway
**URL Base**: `https://zqpikeeqa3.execute-api.us-east-2.amazonaws.com`  
**Tipo**: HTTP API  
**ID**: zqpikeeqa3

---

## 📡 Endpoints Disponibles

### 1. Crear Usuario (Java Lambda)
```http
POST https://zqpikeeqa3.execute-api.us-east-2.amazonaws.com/users
Content-Type: application/json

{
  "name": "Juan Perez",
  "email": "juan.perez@example.com"
}
```
**Acciones**:
- ✓ Guarda usuario en DynamoDB
- ✓ Envía mensaje a SQS
- ✓ Dispara Lambda worker para enviar correo via SNS

---

### 2. Obtener Usuario (Java Lambda)
```http
GET https://zqpikeeqa3.execute-api.us-east-2.amazonaws.com/users/{id}
```
**Respuesta**:
```json
{
  "id": "819544cf-2d19-48ab-b718-289d329f0dcb",
  "name": "Juan Perez",
  "email": "juan.perez@pragma.com.co"
}
```

---

### 3. Actualizar Usuario (Node.js Lambda)
```http
PUT https://zqpikeeqa3.execute-api.us-east-2.amazonaws.com/users/{id}
Content-Type: application/json

{
  "name": "Juan Carlos",
  "email": "juanc@example.com"
}
```

---

### 4. Eliminar Usuario (Node.js Lambda)
```http
DELETE https://zqpikeeqa3.execute-api.us-east-2.amazonaws.com/users/{id}
```

---

## 🗄️ Recursos AWS Creados

### Lambda Functions (5)
1. **pragma-users-serverless-dev-getUser** (Java 11)
   - Handler: `com.pragma.handler.UserHandler::getUser`
   - Permisos: Lectura DynamoDB

2. **pragma-users-serverless-dev-createUser** (Java 11)
   - Handler: `com.pragma.handler.UserHandler::createUser`
   - Permisos: Escritura DynamoDB + Envío SQS

3. **pragma-users-serverless-dev-updateUser** (Node.js 18)
   - Handler: `node-app/index.updateUser`
   - Permisos: Actualización DynamoDB

4. **pragma-users-serverless-dev-deleteUser** (Node.js 18)
   - Handler: `node-app/index.deleteUser`
   - Permisos: Borrado DynamoDB

5. **pragma-users-serverless-dev-sendEmailWorker** (Node.js 18)
   - Handler: `node-app/index.sendEmailWorker`
   - Trigger: SQS
   - Permisos: Lectura SQS + Publicación SNS

### DynamoDB
- **Tabla**: `pragma-users-serverless-table`
- **Llave Primaria**: `id` (String)
- **Modo**: PAY_PER_REQUEST (On-Demand)
- **Seguridad**: Privada (solo acceso via IAM)

### SQS
- **Cola**: `pragma-users-serverless-queue`
- **Acceso**: Solo Lambda `createUser` (envío) y `sendEmailWorker` (lectura)

### SNS
- **Tópico**: `pragma-users-serverless-topic`
- **Suscripción**: brayan.barco@pragma.com.co (email)
- **Acceso**: Solo Lambda `sendEmailWorker` puede publicar

### S3
- **Bucket de Despliegue**: `pragma-users-serverless-d-serverlessdeploymentbuck-cy8hq4cklgzj`

---

## 🔒 Seguridad (Least Privilege)

Cada Lambda tiene **roles IAM específicos**:

| Lambda | DynamoDB | SQS | SNS |
|--------|----------|-----|-----|
| getUser | GetItem | - | - |
| createUser | PutItem | SendMessage | - |
| updateUser | UpdateItem | - | - |
| deleteUser | DeleteItem | - | - |
| sendEmailWorker | - | ReceiveMessage, DeleteMessage | Publish |

✓ **DynamoDB**: Privada, sin acceso público  
✓ **SQS**: Solo accesible desde 2 Lambdas específicas  
✓ **SNS**: Solo accesible desde 1 Lambda específica  

---

## 🧪 Resultados de las Pruebas

### Todas las pruebas pasaron exitosamente ✓

```
[TEST 1] Creando usuario con Java Lambda... ✓
[TEST 2] Obteniendo usuario con Java Lambda... ✓
[TEST 3] Actualizando usuario con Node.js Lambda... ✓
[TEST 4] Verificando actualización... ✓
[TEST 5] Eliminando usuario con Node.js Lambda... ✓
[TEST 6] Verificando eliminación (404 Not Found)... ✓
```

### Flujo de Eventos Verificado
```
POST /users (Java) → DynamoDB ✓ → SQS ✓ → sendEmailWorker ✓ → SNS ✓
```

**Log del Worker**:
```
Procesando evento SQS para: juan.perez@pragma.com.co
Duration: 103.81 ms | Memory Used: 87 MB
```

---

## 📧 Notificaciones por Correo

**Destinatario**: brayan.barco@pragma.com.co  
**Estado**: Suscripción activa  
**Formato del mensaje**:
```
Asunto: Bienvenido a Pragma Users
Cuerpo: Hola Juan Perez, tu cuenta con ID 819544cf-... ha sido creada exitosamente.
```

**NOTA**: Revisa tu bandeja de entrada (o spam) para ver el correo de bienvenida.

---

## 🛠️ Comandos Útiles

### Ver logs de una Lambda específica
```bash
aws logs tail "/aws/lambda/pragma-users-serverless-dev-createUser" --follow --region us-east-2
```

### Escanear todos los usuarios en DynamoDB
```bash
aws dynamodb scan --table-name pragma-users-serverless-table --region us-east-2
```

### Ver mensajes en SQS
```bash
aws sqs receive-message --queue-url https://sqs.us-east-2.amazonaws.com/545809281156/pragma-users-serverless-queue --region us-east-2
```

### Ejecutar pruebas
```powershell
.\test-api.ps1
```

### Redesplegar después de cambios
```bash
.\deploy.bat
```

### Eliminar toda la infraestructura
```bash
npx serverless remove
```

---

## 📊 Arquitectura Final

```
┌─────────────────────────────────────────────────────────────────┐
│                        INTERNET / USUARIOS                       │
└───────────────────────────────┬─────────────────────────────────┘
                                │
                                ▼
                    ┌───────────────────────┐
                    │   API Gateway (HTTP)  │
                    │ zqpikeeqa3...aws.com  │
                    └─────────┬─────────────┘
                              │
            ┌─────────────────┼─────────────────┐
            ▼                 ▼                 ▼
    ┌──────────────┐  ┌──────────────┐  ┌──────────────┐
    │ getUser      │  │ updateUser   │  │ deleteUser   │
    │ (Java)       │  │ (Node.js)    │  │ (Node.js)    │
    └──────┬───────┘  └──────┬───────┘  └──────┬───────┘
           │                 │                 │
           │    ┌────────────┼────────────┐    │
           │    │            │            │    │
           ▼    ▼            ▼            ▼    ▼
      ┌────────────────────────────────────────────┐
      │          DynamoDB (PRIVADA)                 │
      │      pragma-users-serverless-table          │
      └────────────────────────────────────────────┘
                              ▲
                              │
                    ┌─────────┴─────────┐
                    │   createUser      │
                    │   (Java)          │
                    └─────────┬─────────┘
                              │
                              ▼
                    ┌─────────────────┐
                    │   SQS Queue     │
                    │  (PRIVADA)      │
                    └────────┬────────┘
                             │
                             ▼
                  ┌──────────────────────┐
                  │  sendEmailWorker     │
                  │  (Node.js)           │
                  └──────────┬───────────┘
                             │
                             ▼
                  ┌──────────────────────┐
                  │    SNS Topic         │
                  │   (PRIVADA)          │
                  └──────────┬───────────┘
                             │
                             ▼
                  ┌──────────────────────┐
                  │  Email Notification  │
                  │ brayan.barco@...     │
                  └──────────────────────┘
```

---

## ✅ Checklist de Requisitos Cumplidos

- [x] **Serverless Framework**: Infraestructura completa en `serverless.yml`
- [x] **4 Endpoints CRUD**: GET, POST, PUT, DELETE
- [x] **Tecnologías híbridas**: Java (GET/POST) + Node.js (PUT/DELETE)
- [x] **1 API Gateway**: Un único punto de entrada HTTP
- [x] **4 Lambdas CRUD** + 1 Lambda Worker
- [x] **DynamoDB Privada**: Solo acceso vía roles IAM
- [x] **SQS Privado**: Solo 2 Lambdas pueden acceder
- [x] **SNS Privado**: Solo 1 Lambda puede publicar
- [x] **Seguridad Granular**: Plugin `serverless-iam-roles-per-function`
- [x] **Flujo de Eventos**: POST → DynamoDB → SQS → Worker → SNS → Email
- [x] **Pruebas Exitosas**: Todos los endpoints validados

---

## 🎯 Costos Estimados (AWS Free Tier)

- **Lambda**: 1M solicitudes/mes GRATIS
- **DynamoDB**: 25 GB + 200M solicitudes/mes GRATIS
- **SQS**: 1M solicitudes/mes GRATIS
- **SNS**: 1,000 notificaciones email/mes GRATIS
- **API Gateway**: 1M solicitudes/mes GRATIS

**Costo mensual esperado con uso moderado**: $0.00 (dentro del Free Tier)

---

## 📚 Documentación Adicional

Ver `README.md` para instrucciones detalladas de instalación y uso.

---

**¡Despliegue completado exitosamente!** 🚀  
**Desarrollado por**: Pragma  
**Fecha**: 2026-01-06

