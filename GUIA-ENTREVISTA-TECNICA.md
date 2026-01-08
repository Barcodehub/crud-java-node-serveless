# 🎯 GUÍA PARA ENTREVISTA TÉCNICA - Pragma Users API

## 📋 Índice

1. [Introducción y Contexto del Proyecto](#introducción)
2. [Requisitos y Cómo se Cumplieron](#requisitos)
3. [Arquitectura Implementada](#arquitectura)
4. [Implementación con Serverless Framework](#serverless-framework)
5. [Implementación con CloudFormation Puro](#cloudformation)
6. [Desarrollo Backend (Java y Node.js)](#desarrollo-backend)
7. [Configuración de Seguridad](#seguridad)
8. [Flujo de Datos End-to-End](#flujo)
9. [Despliegue y Comandos](#despliegue)
10. [Preguntas Frecuentes en Entrevistas](#preguntas)

---

## 🎬 Introducción y Contexto del Proyecto

### Elevator Pitch (30 segundos)

> "Implementé una API de usuarios serverless con arquitectura event-driven en AWS. El proyecto tiene dos características únicas:
> 
> **Primera**, lo desplegué de dos formas: con Serverless Framework (para desarrollo ágil) y con CloudFormation puro (para control total). Ambos producen la misma infraestructura funcional.
> 
> **Segunda**, implementé un flujo event-driven completo: cuando se crea un usuario, se guarda en DynamoDB, se envía un mensaje a SQS, un Worker Lambda lo procesa y envía un email via SNS. Todo esto con seguridad enterprise aplicando Least Privilege: cada Lambda tiene solo los permisos exactos que necesita."

### Contexto Empresarial

**Problema a resolver**:
- Necesidad de una API CRUD de usuarios escalable
- Arquitectura desacoplada para notificaciones asíncronas
- Cero administración de servidores
- Costos optimizados (pay-per-use)

**Decisiones de diseño**:
- Serverless (Lambda) → No gestionar infraestructura
- Event-driven → Desacoplamiento y resiliencia
- DynamoDB → NoSQL escalable
- SQS/SNS → Comunicación asíncrona confiable

---

## ✅ Requisitos y Cómo se Cumplieron

### Fase 1: API CRUD Básica con Serverless Framework

#### Requisito 1: "Usar serverless framework"

**Cómo lo cumplí**:
```bash
npm install -g serverless
serverless create --template aws-nodejs
```

**Dónde está**: Archivo `serverless.yml` en la raíz del proyecto

**Explicación para entrevista**:
> "Usé Serverless Framework v3 porque abstrae la complejidad de CloudFormation. Con 200 líneas de YAML logré lo que en CloudFormation puro requiere 900 líneas. El framework maneja automáticamente:
> - Creación de roles IAM
> - Empaquetado de código
> - Versionamiento de Lambdas
> - Configuración de API Gateway"

---

#### Requisito 2: "Crear 1 endpoint de cada uno (GET, POST, PUT, DELETE)"

**Cómo lo cumplí**:

**Java (GET, POST)**:
```yaml
# serverless.yml
functions:
  getUser:
    handler: com.pragma.handler.UserHandler::getUser
    runtime: java11
    package:
      artifact: java-app/build/libs/users-api-1.0-SNAPSHOT.jar
    events:
      - httpApi:
          path: /users/{id}
          method: GET

  createUser:
    handler: com.pragma.handler.UserHandler::createUser
    runtime: java11
    package:
      artifact: java-app/build/libs/users-api-1.0-SNAPSHOT.jar
    events:
      - httpApi:
          path: /users
          method: POST
```

**Node.js (PUT, DELETE)**:
```yaml
  updateUser:
    handler: node-app/index.updateUser
    events:
      - httpApi:
          path: /users/{id}
          method: PUT

  deleteUser:
    handler: node-app/index.deleteUser
    events:
      - httpApi:
          path: /users/{id}
          method: DELETE
```

**Explicación para entrevista**:
> "Dividí los endpoints en dos tecnologías para demostrar versatilidad:
> - **Java (GET/POST)**: Para operaciones que requieren robustez y tipado fuerte
> - **Node.js (PUT/DELETE)**: Para operaciones que requieren rapidez de desarrollo
> 
> Usé `httpApi` en lugar de `http` porque HTTP API es más económico y rápido que REST API en API Gateway."

---

#### Requisito 3: "1 solo API Gateway para los 4 endpoints, 4 lambdas"

**Cómo lo cumplí**:
```yaml
provider:
  name: aws
  runtime: nodejs18.x
  httpApi:  # ← UN SOLO API Gateway HTTP para todos
    cors: true
```

**Verificación**:
```bash
aws apigateway get-rest-apis --region us-east-2
# Solo aparece 1 API Gateway
```

**Explicación para entrevista**:
> "Serverless Framework crea automáticamente UN solo API Gateway y conecta todos los endpoints a él. Puedes verificarlo en la consola AWS o con el comando `serverless info`. 
> 
> En mi caso:
> - **Serverless**: `https://j2tfrqvvjd.execute-api.us-east-2.amazonaws.com`
> - **CloudFormation**: `https://7a10hy4un9.execute-api.us-east-2.amazonaws.com`
> 
> Cada URL representa un único API Gateway con 4 rutas."

---

#### Requisito 4: "El API por ahora regresará usuarios en memoria (quemados)"

**Cómo lo cumplí inicialmente** (luego evoluciono a DynamoDB):

```javascript
// node-app/index.js (versión inicial)
let users = [
  { id: "1", name: "Juan Perez", email: "juan@test.com" },
  { id: "2", name: "Maria Lopez", email: "maria@test.com" }
];

exports.getUser = async (event) => {
  const id = event.pathParameters.id;
  const user = users.find(u => u.id === id);
  return {
    statusCode: user ? 200 : 404,
    body: JSON.stringify(user || { error: "Not found" })
  };
};
```

**Explicación para entrevista**:
> "Inicialmente usé un array en memoria para validar que la arquitectura funcionaba. Una vez verificado, migré a DynamoDB cambiando solo la capa de datos, sin tocar la lógica de negocio. Esto demuestra un diseño con separación de responsabilidades."

---

### Fase 2: Integración con DynamoDB

#### Requisito 1: "La base de datos será accesible por cualquier persona en cualquier parte del mundo"

**IMPORTANTE - Aclaración**:
> "Este requisito es contradictorio con el requisito 4 ('configurar la dynamo para que esté privada'). En la práctica implementé la versión SEGURA: DynamoDB privada, pero el **API Gateway es público**. Esto es estándar: el API es público, pero la base de datos es privada."

**Cómo lo explico en entrevista**:
> "El API Gateway es público (accesible desde cualquier parte del mundo), pero DynamoDB está privada. Los usuarios acceden al API, que valida, autentica (si se implementa) y luego las Lambdas acceden a DynamoDB con credenciales IAM. Esto es seguridad en capas (Defense in Depth)."

---

#### Requisito 2: "DynamoDB tendrá las columnas (id, nombre, email)"

**Cómo lo cumplí**:

```yaml
# serverless.yml
resources:
  Resources:
    UsersTable:
      Type: AWS::DynamoDB::Table
      Properties:
        TableName: ${self:service}-table
        BillingMode: PAY_PER_REQUEST
        AttributeDefinitions:
          - AttributeName: id
            AttributeType: S  # String
        KeySchema:
          - AttributeName: id
            KeyType: HASH  # Partition Key
```

**Estructura de items**:
```json
{
  "id": "uuid-generado",
  "name": "Juan Perez",
  "email": "juan@example.com"
}
```

**Explicación para entrevista**:
> "En DynamoDB solo defines atributos que forman parte de keys (partition key o sort key). Los atributos adicionales como 'name' y 'email' son schemaless: se definen al insertar items.
> 
> Usé `PAY_PER_REQUEST` (on-demand) en lugar de provisioned capacity porque:
> - No necesito predecir tráfico
> - Costo optimizado para uso bajo/medio
> - Escala automáticamente"

---

#### Requisito 3: "Incluir conexión con DynamoDB en cada servicio"

**Cómo lo cumplí en Java**:

```java
// java-app/src/main/java/com/pragma/handler/UserHandler.java
import com.amazonaws.services.dynamodbv2.AmazonDynamoDB;
import com.amazonaws.services.dynamodbv2.AmazonDynamoDBClientBuilder;
import com.amazonaws.services.dynamodbv2.document.DynamoDB;
import com.amazonaws.services.dynamodbv2.document.Table;

public class UserHandler {
    private final AmazonDynamoDB client = AmazonDynamoDBClientBuilder.standard().build();
    private final DynamoDB dynamoDB = new DynamoDB(client);
    private final String tableName = System.getenv("USERS_TABLE");
    
    public APIGatewayProxyResponseEvent getUser(...) {
        Table table = dynamoDB.getTable(tableName);
        Item item = table.getItem("id", id);
        // ...
    }
}
```

**Cómo lo cumplí en Node.js**:

```javascript
// node-app/index.js
const { DynamoDBClient } = require("@aws-sdk/client-dynamodb");
const { DynamoDBDocumentClient, UpdateCommand } = require("@aws-sdk/lib-dynamodb");

const client = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(client);
const TABLE_NAME = process.env.USERS_TABLE;

exports.updateUser = async (event) => {
  await docClient.send(new UpdateCommand({
    TableName: TABLE_NAME,
    Key: { id },
    UpdateExpression: "set #n = :n, email = :e",
    // ...
  }));
};
```

**Explicación para entrevista**:
> "Usé los SDKs oficiales de AWS:
> - **Java**: AWS SDK for Java v1 (com.amazonaws)
> - **Node.js**: AWS SDK for JavaScript v3 (@aws-sdk/client-*)
> 
> La configuración de credenciales es automática: Lambda usa el IAM Role asignado. No hay credenciales hardcodeadas en el código.
> 
> El nombre de la tabla viene de una variable de entorno (USERS_TABLE) configurada en serverless.yml, lo que hace el código portable entre ambientes (dev, prod)."

---

#### Requisito 4: "Configurar DynamoDB privada, solo accesible desde las 4 Lambdas"

**Cómo lo cumplí**:

```yaml
# serverless.yml
provider:
  iam:
    role:
      statements:
        # Permisos generales para todas las Lambdas
        - Effect: Allow
          Action:
            - dynamodb:GetItem
            - dynamodb:PutItem
            - dynamodb:UpdateItem
            - dynamodb:DeleteItem
          Resource: !GetAtt UsersTable.Arn
```

**CON EL PLUGIN (más seguro)**:

```yaml
plugins:
  - serverless-iam-roles-per-function

functions:
  getUser:
    iamRoleStatements:
      - Effect: Allow
        Action: dynamodb:GetItem  # Solo lectura
        Resource: !GetAtt UsersTable.Arn
  
  createUser:
    iamRoleStatements:
      - Effect: Allow
        Action: dynamodb:PutItem  # Solo escritura
        Resource: !GetAtt UsersTable.Arn
```

**Explicación para entrevista**:
> "DynamoDB por defecto es privada. No tiene IP pública ni endpoint público directo. El acceso se controla 100% por IAM.
> 
> Implementé seguridad en dos niveles:
> 
> **Nivel 1 - Básico**: Role compartido con permisos mínimos
> **Nivel 2 - Enterprise**: Role por Lambda con el plugin `serverless-iam-roles-per-function`
> 
> Con el plugin:
> - `getUser` solo puede LEER (GetItem)
> - `createUser` solo puede ESCRIBIR (PutItem)
> - `updateUser` solo puede ACTUALIZAR (UpdateItem)
> - `deleteUser` solo puede BORRAR (DeleteItem)
> 
> Esto es **Least Privilege**: cada función tiene exactamente los permisos que necesita, ni más ni menos."

**Verificación**:
```bash
# Ver el rol IAM de una Lambda
aws iam get-role --role-name pragma-users-serverless-dev-getUser-role

# Ver políticas adjuntas
aws iam list-attached-role-policies --role-name pragma-users-serverless-dev-getUser-role
```

---

### Fase 3: Event-Driven (SQS + SNS)

#### Requisito 1: "Configurar SQS que solo reciba eventos desde lambda crearUsuario"

**Cómo lo cumplí**:

```yaml
# serverless.yml
resources:
  Resources:
    UserCreationQueue:
      Type: AWS::SQS::Queue
      Properties:
        QueueName: ${self:service}-queue
```

**Con Resource Policy (más seguro)**:

```yaml
    UserCreationQueuePolicy:
      Type: AWS::SQS::QueuePolicy
      Properties:
        Queues:
          - !Ref UserCreationQueue
        PolicyDocument:
          Statement:
            - Effect: Allow
              Principal:
                Service: lambda.amazonaws.com
              Action: sqs:SendMessage
              Resource: !GetAtt UserCreationQueue.Arn
              Condition:
                ArnEquals:
                  aws:SourceArn: !GetAtt CreateUserLambdaFunction.Arn
```

**Explicación para entrevista**:
> "Implementé seguridad en dos capas:
> 
> **Capa 1 - IAM Role**: Solo la Lambda createUser tiene permiso `sqs:SendMessage`
> **Capa 2 - Resource Policy**: La cola SQS solo acepta mensajes de esa Lambda específica
> 
> Es defense in depth: incluso si alguien robara las credenciales de createUser, no podría enviar mensajes a otra cola. Y si alguien intentara enviar mensajes directamente a la cola, sería rechazado."

**Verificación**:
```bash
aws sqs get-queue-attributes \
  --queue-url https://sqs.us-east-2.amazonaws.com/545809281156/pragma-users-serverless-dev-queue \
  --attribute-names Policy \
  --region us-east-2
```

---

#### Requisito 2: "Lambda crearUsuario debe enviar mensaje a SQS con info del usuario"

**Cómo lo cumplí**:

```java
// UserHandler.java - createUser()
import com.amazonaws.services.sqs.AmazonSQS;
import com.amazonaws.services.sqs.AmazonSQSClientBuilder;
import com.amazonaws.services.sqs.model.SendMessageRequest;
import com.google.gson.Gson;

private final AmazonSQS sqs = AmazonSQSClientBuilder.defaultClient();
private final String queueUrl = System.getenv("SQS_QUEUE_URL");
private final Gson gson = new Gson();

public APIGatewayProxyResponseEvent createUser(...) {
    // 1. Guardar en DynamoDB
    table.putItem(item);
    
    // 2. Enviar mensaje a SQS
    String messageBody = gson.toJson(Map.of(
        "id", id,
        "email", email,
        "message", "Bienvenido a la plataforma"
    ));
    
    sqs.sendMessage(new SendMessageRequest(queueUrl, messageBody));
    
    return createResponse(201, gson.toJson(Map.of(
        "id", id,
        "message", "User created and queued"
    )));
}
```

**Explicación para entrevista**:
> "El flujo es:
> 1. Usuario hace POST /users
> 2. Lambda valida datos
> 3. Guarda en DynamoDB (operación síncrona)
> 4. Envía mensaje a SQS (operación asíncrona)
> 5. Responde al usuario inmediatamente
> 
> **¿Por qué SQS y no llamar directamente a SNS?**
> - **Desacoplamiento**: Si SNS falla, no afecta la creación del usuario
> - **Retry automático**: SQS reintenta si el Worker falla
> - **Buffer**: Si hay pico de tráfico, SQS acumula mensajes
> - **Orden garantizado** (opcional con FIFO queues)"

---

#### Requisito 3: "Crear lambda enviarCorreos que se dispare con eventos del SQS"

**Cómo lo cumplí**:

```yaml
# serverless.yml
functions:
  sendEmailWorker:
    handler: node-app/index.sendEmailWorker
    events:
      - sqs:
          arn: !GetAtt UserCreationQueue.Arn
          batchSize: 1  # Procesar 1 mensaje a la vez
```

```javascript
// node-app/index.js
const { SNSClient, PublishCommand } = require("@aws-sdk/client-sns");
const snsClient = new SNSClient({});
const SNS_TOPIC_ARN = process.env.SNS_TOPIC_ARN;

exports.sendEmailWorker = async (event) => {
  for (const record of event.Records) {
    const user = JSON.parse(record.body);
    
    console.log("Procesando evento SQS para:", user.email);
    
    await snsClient.send(new PublishCommand({
      TopicArn: SNS_TOPIC_ARN,
      Message: `Hola, tu cuenta con ID ${user.id} ha sido creada.`,
      Subject: "Bienvenido a Pragma Users"
    }));
  }
};
```

**Explicación para entrevista**:
> "Esta Lambda es un **Event Consumer**. Se dispara automáticamente cuando llegan mensajes a SQS. No tiene endpoint HTTP.
> 
> El `event.Records` contiene un array de mensajes (hasta 10 por default). Yo configuré `batchSize: 1` para procesar uno por uno y tener control granular.
> 
> **Ventajas de este patrón**:
> - Lambda no necesita polling (SQS empuja los eventos)
> - Escalabilidad automática (hasta 1,000 instancias concurrentes)
> - Si el Worker falla, el mensaje vuelve a la cola automáticamente"

---

#### Requisito 4: "Configurar SQS y SNS con accesos limitados"

**Cómo lo cumplí**:

**SQS Policy**:
```yaml
# Solo createUser puede enviar, solo Worker puede leer
UserCreationQueuePolicy:
  Type: AWS::SQS::QueuePolicy
  Properties:
    Queues:
      - !Ref UserCreationQueue
    PolicyDocument:
      Statement:
        - Sid: AllowCreateUserToSend
          Effect: Allow
          Principal:
            Service: lambda.amazonaws.com
          Action: sqs:SendMessage
          Resource: !GetAtt UserCreationQueue.Arn
          Condition:
            ArnEquals:
              aws:SourceArn: !GetAtt CreateUserLambdaFunction.Arn
```

**SNS Policy**:
```yaml
UserNotificationTopicPolicy:
  Type: AWS::SNS::TopicPolicy
  Properties:
    Topics:
      - !Ref UserNotificationTopic
    PolicyDocument:
      Statement:
        - Sid: AllowWorkerToPublish
          Effect: Allow
          Principal:
            Service: lambda.amazonaws.com
          Action: sns:Publish
          Resource: !Ref UserNotificationTopic
          Condition:
            ArnEquals:
              aws:SourceArn: !GetAtt SendEmailWorkerLambdaFunction.Arn
```

**IAM Roles**:
```yaml
functions:
  createUser:
    iamRoleStatements:
      - Effect: Allow
        Action: sqs:SendMessage
        Resource: !GetAtt UserCreationQueue.Arn
  
  sendEmailWorker:
    iamRoleStatements:
      - Effect: Allow
        Action:
          - sqs:ReceiveMessage
          - sqs:DeleteMessage
          - sqs:GetQueueAttributes
        Resource: !GetAtt UserCreationQueue.Arn
      - Effect: Allow
        Action: sns:Publish
        Resource: !Ref UserNotificationTopic
```

**Explicación para entrevista**:
> "Implementé seguridad bidireccional:
> 
> **Lado IAM (Identity-based)**:
> - createUser puede enviar a SQS
> - Worker puede leer SQS y publicar SNS
> 
> **Lado Resource (Resource-based)**:
> - SQS solo acepta mensajes de createUser
> - SNS solo acepta publicaciones del Worker
> 
> Esto es **Zero Trust**: incluso si una Lambda es comprometida, no puede acceder a recursos que no le corresponden."

---

#### Requisito 5: "Validar accesos"

**Cómo lo valido**:

**Test 1: Crear usuario y verificar flujo completo**
```bash
# 1. Crear usuario
curl -X POST https://j2tfrqvvjd.execute-api.us-east-2.amazonaws.com/users \
  -H "Content-Type: application/json" \
  -d '{"name":"Test User","email":"test@example.com"}'

# 2. Verificar en DynamoDB
aws dynamodb scan --table-name pragma-users-serverless-table --region us-east-2

# 3. Ver logs de createUser
aws logs tail /aws/lambda/pragma-users-serverless-dev-createUser --region us-east-2

# 4. Ver logs del Worker
aws logs tail /aws/lambda/pragma-users-serverless-dev-sendEmailWorker --region us-east-2

# 5. Revisar email
```

**Test 2: Intentar acceso no autorizado**
```bash
# Intentar enviar mensaje directamente a SQS (debe fallar)
aws sqs send-message \
  --queue-url https://sqs.us-east-2.amazonaws.com/545809281156/pragma-users-serverless-dev-queue \
  --message-body '{"test":"unauthorized"}' \
  --region us-east-2
# Error: Access Denied
```

**Test 3: Verificar políticas**
```bash
# Ver política de SQS
aws sqs get-queue-attributes \
  --queue-url https://sqs.us-east-2.amazonaws.com/545809281156/pragma-users-serverless-dev-queue \
  --attribute-names Policy \
  --region us-east-2

# Ver política de SNS
aws sns get-topic-attributes \
  --topic-arn arn:aws:sns:us-east-2:545809281156:pragma-users-serverless-dev-topic \
  --region us-east-2
```

**Explicación para entrevista**:
> "La validación tiene tres niveles:
> 
> **Nivel 1 - Funcional**: ¿El flujo funciona end-to-end?
> **Nivel 2 - Seguridad**: ¿Los accesos no autorizados fallan?
> **Nivel 3 - Auditoría**: ¿Las políticas están correctamente configuradas?
> 
> Documenté todo en COMANDOS-UTILES.md para que sea reproducible."

---

## 🏗️ Arquitectura Implementada

### Diagrama de Flujo

```
Usuario
  │
  │ HTTP POST /users
  ▼
API Gateway (HTTP API)
  │
  ├─── GET /users/{id} ────► Lambda getUser (Java) ────┐
  │                                                      │
  ├─── POST /users ────────► Lambda createUser (Java) ──┤
  │                                 │                    │
  │                                 ▼                    │
  │                            SQS Queue                 ├──► DynamoDB
  │                                 │                    │      (Users Table)
  │                                 ▼                    │
  ├─── PUT /users/{id} ────► Lambda updateUser (Node) ──┤
  │                                                      │
  └─── DELETE /users/{id} ─► Lambda deleteUser (Node) ──┘
                                    
                            Lambda Worker (Node)
                                    │
                                    ▼
                              SNS Topic
                                    │
                                    ▼
                                  Email
```

### Explicación para entrevista

> "La arquitectura sigue el patrón Event-Driven con dos flujos:
> 
> **Flujo Síncrono** (CRUD):
> - Usuario → API Gateway → Lambda → DynamoDB → Respuesta
> - Latencia: ~100-200ms
> 
> **Flujo Asíncrono** (Notificaciones):
> - CreateUser → SQS → Worker → SNS → Email
> - Latencia: ~2-5 segundos
> 
> **Ventajas**:
> - Desacoplamiento total
> - Alta disponibilidad (si SNS falla, no afecta al CRUD)
> - Escalabilidad independiente
> - Retry automático en cada capa"

---

## 📝 Implementación con CloudFormation Puro

### ¿Por qué CloudFormation Puro?

**Explicación para entrevista**:
> "Después de implementar con Serverless Framework, quise demostrar comprensión profunda de AWS implementando la misma arquitectura con CloudFormation puro. Esto requiere:
> - Definir TODOS los recursos manualmente (900 líneas vs 200)
> - Configurar permisos IAM explícitamente
> - Gestionar empaquetado y subida a S3
> - Entender las dependencias entre recursos
> 
> Es más verboso, pero da control total y es estándar en empresas con governance estricto."

---

### Estructura del Template CloudFormation

```yaml
# cloudformation/template.yaml (900 líneas)

AWSTemplateFormatVersion: '2010-09-09'
Description: 'Pragma Users API - CloudFormation Native'

Parameters:
  LambdaCodeBucket:
    Type: String
    Description: S3 bucket con el código de las Lambdas

Resources:
  # 1. DynamoDB Table
  UsersTable:
    Type: AWS::DynamoDB::Table
    Properties:
      TableName: pragma-users-cloudformation-users-table
      BillingMode: PAY_PER_REQUEST
      AttributeDefinitions:
        - AttributeName: id
          AttributeType: S
      KeySchema:
        - AttributeName: id
          KeyType: HASH

  # 2. SQS Queue
  UserCreationQueue:
    Type: AWS::SQS::Queue
    Properties:
      QueueName: pragma-users-cloudformation-queue
      VisibilityTimeout: 300

  # 3. SNS Topic
  UserNotificationTopic:
    Type: AWS::SNS::Topic
    Properties:
      TopicName: pragma-users-cloudformation-topic
      Subscription:
        - Protocol: email
          Endpoint: brayan.barco@pragma.com.co

  # 4-8. IAM Roles (uno por Lambda)
  GetUserRole:
    Type: AWS::IAM::Role
    Properties:
      RoleName: pragma-users-cloudformation-getUser-role
      AssumeRolePolicyDocument:
        Version: '2012-10-17'
        Statement:
          - Effect: Allow
            Principal:
              Service: lambda.amazonaws.com
            Action: sts:AssumeRole
      ManagedPolicyArns:
        - arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole
      Policies:
        - PolicyName: DynamoDBReadAccess
          PolicyDocument:
            Version: '2012-10-17'
            Statement:
              - Effect: Allow
                Action: dynamodb:GetItem
                Resource: !GetAtt UsersTable.Arn

  CreateUserRole:
    Type: AWS::IAM::Role
    Properties:
      RoleName: pragma-users-cloudformation-createUser-role
      AssumeRolePolicyDocument:
        Version: '2012-10-17'
        Statement:
          - Effect: Allow
            Principal:
              Service: lambda.amazonaws.com
            Action: sts:AssumeRole
      ManagedPolicyArns:
        - arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole
      Policies:
        - PolicyName: DynamoDBWriteAccess
          PolicyDocument:
            Version: '2012-10-17'
            Statement:
              - Effect: Allow
                Action: dynamodb:PutItem
                Resource: !GetAtt UsersTable.Arn
        - PolicyName: SQSSendMessageAccess
          PolicyDocument:
            Version: '2012-10-17'
            Statement:
              - Effect: Allow
                Action: sqs:SendMessage
                Resource: !GetAtt UserCreationQueue.Arn

  # ... (roles para updateUser, deleteUser, sendEmailWorker)

  # 9-13. Lambda Functions
  GetUserFunction:
    Type: AWS::Lambda::Function
    Properties:
      FunctionName: pragma-users-cloudformation-getUser
      Runtime: java11
      Handler: com.pragma.handler.UserHandler::getUser
      Role: !GetAtt GetUserRole.Arn
      Code:
        S3Bucket: !Ref LambdaCodeBucket
        S3Key: java/users-api-1.0-SNAPSHOT.jar
      Environment:
        Variables:
          USERS_TABLE: !Ref UsersTable
      Timeout: 30
      MemorySize: 512

  CreateUserFunction:
    Type: AWS::Lambda::Function
    Properties:
      FunctionName: pragma-users-cloudformation-createUser
      Runtime: java11
      Handler: com.pragma.handler.UserHandler::createUser
      Role: !GetAtt CreateUserRole.Arn
      Code:
        S3Bucket: !Ref LambdaCodeBucket
        S3Key: java/users-api-1.0-SNAPSHOT.jar
      Environment:
        Variables:
          USERS_TABLE: !Ref UsersTable
          SQS_QUEUE_URL: !Ref UserCreationQueue
      Timeout: 30
      MemorySize: 512

  # ... (funciones para updateUser, deleteUser)

  SendEmailWorkerFunction:
    Type: AWS::Lambda::Function
    Properties:
      FunctionName: pragma-users-cloudformation-sendEmailWorker
      Runtime: nodejs18.x
      Handler: index.sendEmailWorker
      Role: !GetAtt SendEmailWorkerRole.Arn
      Code:
        S3Bucket: !Ref LambdaCodeBucket
        S3Key: node/lambda.zip
      Environment:
        Variables:
          SNS_TOPIC_ARN: !Ref UserNotificationTopic
      Timeout: 30
      MemorySize: 256

  # 14. Event Source Mapping (SQS → Worker Lambda)
  SendEmailWorkerEventSourceMapping:
    Type: AWS::Lambda::EventSourceMapping
    Properties:
      EventSourceArn: !GetAtt UserCreationQueue.Arn
      FunctionName: !Ref SendEmailWorkerFunction
      BatchSize: 1
      Enabled: true

  # 15-19. API Gateway HTTP API
  HttpApi:
    Type: AWS::ApiGatewayV2::Api
    Properties:
      Name: pragma-users-cloudformation-api
      ProtocolType: HTTP
      CorsConfiguration:
        AllowOrigins:
          - '*'
        AllowMethods:
          - GET
          - POST
          - PUT
          - DELETE
        AllowHeaders:
          - '*'

  # 20. API Gateway Stage
  ApiStage:
    Type: AWS::ApiGatewayV2::Stage
    Properties:
      ApiId: !Ref HttpApi
      StageName: $default
      AutoDeploy: true

  # 21-24. Lambda Permissions para API Gateway
  GetUserPermission:
    Type: AWS::Lambda::Permission
    Properties:
      FunctionName: !Ref GetUserFunction
      Action: lambda:InvokeFunction
      Principal: apigateway.amazonaws.com
      SourceArn: !Sub 'arn:aws:execute-api:${AWS::Region}:${AWS::AccountId}:${HttpApi}/*'

  # ... (permisos para las otras Lambdas)

  # 25-28. API Gateway Integrations
  GetUserIntegration:
    Type: AWS::ApiGatewayV2::Integration
    Properties:
      ApiId: !Ref HttpApi
      IntegrationType: AWS_PROXY
      IntegrationUri: !GetAtt GetUserFunction.Arn
      PayloadFormatVersion: '2.0'

  # ... (integraciones para las otras Lambdas)

  # 29-32. API Gateway Routes
  GetUserRoute:
    Type: AWS::ApiGatewayV2::Route
    Properties:
      ApiId: !Ref HttpApi
      RouteKey: 'GET /users/{id}'
      Target: !Sub 'integrations/${GetUserIntegration}'

  CreateUserRoute:
    Type: AWS::ApiGatewayV2::Route
    Properties:
      ApiId: !Ref HttpApi
      RouteKey: 'POST /users'
      Target: !Sub 'integrations/${CreateUserIntegration}'

  # ... (rutas para PUT y DELETE)

  # 33-35. Resource Policies
  UserCreationQueuePolicy:
    Type: AWS::SQS::QueuePolicy
    Properties:
      Queues:
        - !Ref UserCreationQueue
      PolicyDocument:
        Statement:
          - Effect: Allow
            Principal:
              Service: lambda.amazonaws.com
            Action: sqs:SendMessage
            Resource: !GetAtt UserCreationQueue.Arn
            Condition:
              ArnEquals:
                aws:SourceArn: !GetAtt CreateUserFunction.Arn

  UserNotificationTopicPolicy:
    Type: AWS::SNS::TopicPolicy
    Properties:
      Topics:
        - !Ref UserNotificationTopic
      PolicyDocument:
        Statement:
          - Effect: Allow
            Principal:
              Service: lambda.amazonaws.com
            Action: sns:Publish
            Resource: !Ref UserNotificationTopic
            Condition:
              ArnEquals:
                aws:SourceArn: !GetAtt SendEmailWorkerFunction.Arn

Outputs:
  ApiUrl:
    Description: URL del API Gateway
    Value: !Sub 'https://${HttpApi}.execute-api.${AWS::Region}.amazonaws.com'
```

**Explicación para entrevista**:
> "Este template tiene 35 recursos explícitos vs los ~10 que defines en Serverless Framework. La diferencia:
> 
> **Serverless Framework dice**: 'Quiero una función con este endpoint'
> **CloudFormation dice**: 'Crea la función, crea el rol, crea la política, crea el permiso, crea la integración, crea la ruta, conecta todo'
> 
> Es más trabajo, pero tienes visibilidad total de cada recurso."

---

### Cómo se Cumplen los Requisitos con CloudFormation

#### Requisito 1: API Gateway único

```yaml
HttpApi:
  Type: AWS::ApiGatewayV2::Api
  Properties:
    Name: pragma-users-cloudformation-api
    ProtocolType: HTTP  # ← HTTP API (más económico que REST API)
```

**Explicación**:
> "Creo UN solo recurso `AWS::ApiGatewayV2::Api` y luego defino 4 rutas (`Route`) que apuntan a diferentes Lambdas. Es el mismo concepto que Serverless, pero explícito."

---

#### Requisito 2: Lambdas con permisos granulares

**GetUser (solo lectura)**:
```yaml
GetUserRole:
  Type: AWS::IAM::Role
  Properties:
    Policies:
      - PolicyName: DynamoDBReadAccess
        PolicyDocument:
          Statement:
            - Effect: Allow
              Action: dynamodb:GetItem  # ← Solo lectura
              Resource: !GetAtt UsersTable.Arn
```

**CreateUser (escritura + SQS)**:
```yaml
CreateUserRole:
  Type: AWS::IAM::Role
  Properties:
    Policies:
      - PolicyName: DynamoDBWriteAccess
        PolicyDocument:
          Statement:
            - Effect: Allow
              Action: dynamodb:PutItem  # ← Solo escritura
              Resource: !GetAtt UsersTable.Arn
      - PolicyName: SQSSendAccess
        PolicyDocument:
          Statement:
            - Effect: Allow
              Action: sqs:SendMessage  # ← Solo enviar a SQS
              Resource: !GetAtt UserCreationQueue.Arn
```

**Explicación**:
> "En CloudFormation puro, defines CADA política inline. Es más verboso, pero puedes ver EXACTAMENTE qué puede hacer cada Lambda. No hay 'magia' como en Serverless Framework."

---

#### Requisito 3: DynamoDB privada

```yaml
UsersTable:
  Type: AWS::DynamoDB::Table
  Properties:
    TableName: pragma-users-cloudformation-users-table
    BillingMode: PAY_PER_REQUEST
    # NO hay PublicEndpoint ni VPC config
    # La tabla es privada POR DEFECTO
```

**Explicación**:
> "DynamoDB es privada por defecto en AWS. No tiene IP pública ni endpoint directo. El acceso se controla 100% por IAM Roles. Cada Lambda tiene un role específico con permisos limitados."

---

#### Requisito 4: SQS solo accesible desde createUser

**Capa 1 - IAM Role** (solo createUser puede enviar):
```yaml
CreateUserRole:
  Policies:
    - PolicyName: SQSSendAccess
      PolicyDocument:
        Statement:
          - Effect: Allow
            Action: sqs:SendMessage
            Resource: !GetAtt UserCreationQueue.Arn
```

**Capa 2 - Resource Policy** (la cola solo acepta de createUser):
```yaml
UserCreationQueuePolicy:
  Type: AWS::SQS::QueuePolicy
  Properties:
    Queues:
      - !Ref UserCreationQueue
    PolicyDocument:
      Statement:
        - Effect: Allow
          Principal:
            Service: lambda.amazonaws.com
          Action: sqs:SendMessage
          Resource: !GetAtt UserCreationQueue.Arn
          Condition:
            ArnEquals:
              aws:SourceArn: !GetAtt CreateUserFunction.Arn  # ← Solo esta Lambda
```

**Explicación**:
> "Esta es seguridad bidireccional:
> - Solo createUser PUEDE enviar (IAM Role)
> - La cola solo ACEPTA de createUser (Resource Policy)
> 
> Incluso si comprometen las credenciales de createUser, no pueden enviar a otras colas. Y si intentan enviar directamente a la cola, es rechazado."

---

#### Requisito 5: Worker Lambda disparada por SQS

```yaml
SendEmailWorkerEventSourceMapping:
  Type: AWS::Lambda::EventSourceMapping
  Properties:
    EventSourceArn: !GetAtt UserCreationQueue.Arn
    FunctionName: !Ref SendEmailWorkerFunction
    BatchSize: 1
    Enabled: true
```

**Explicación**:
> "El `EventSourceMapping` conecta SQS con Lambda. AWS hace polling automático de la cola y dispara la Lambda cuando hay mensajes. No necesito código de polling.
> 
> En Serverless Framework esto se hace con `events: - sqs: arn: ...`
> En CloudFormation puro, creo el recurso `AWS::Lambda::EventSourceMapping` explícitamente."

---

#### Requisito 6: SNS solo accesible desde Worker

```yaml
UserNotificationTopicPolicy:
  Type: AWS::SNS::TopicPolicy
  Properties:
    Topics:
      - !Ref UserNotificationTopic
    PolicyDocument:
      Statement:
        - Effect: Allow
          Principal:
            Service: lambda.amazonaws.com
          Action: sns:Publish
          Resource: !Ref UserNotificationTopic
          Condition:
            ArnEquals:
              aws:SourceArn: !GetAtt SendEmailWorkerFunction.Arn  # ← Solo Worker
```

**Explicación**:
> "Mismo patrón que SQS: Resource Policy que valida el ARN de origen. Solo la Lambda Worker puede publicar en SNS. Si createUser intenta publicar directamente, es rechazado."

---

### Script de Despliegue (deploy.ps1)

```powershell
# cloudformation/deploy.ps1

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  Pragma Users API - CloudFormation Deploy" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

# 1. Compilar Java
Write-Host "`n[1/6] Compilando codigo Java...`n" -ForegroundColor Yellow
cd ../java-app
.\gradlew.bat shadowJar
cd ../cloudformation

# 2. Obtener Account ID
Write-Host "`n[2/6] Obteniendo Account ID de AWS...`n" -ForegroundColor Yellow
$ACCOUNT_ID = aws sts get-caller-identity --query Account --output text
$BUCKET_NAME = "pragma-users-cloudformation-lambda-code-$ACCOUNT_ID"
Write-Host "Bucket S3: $BUCKET_NAME" -ForegroundColor Green

# 3. Crear bucket S3 (si no existe)
Write-Host "`n[3/6] Verificando bucket S3...`n" -ForegroundColor Yellow
$bucketExists = aws s3 ls s3://$BUCKET_NAME 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "Creando bucket..." -ForegroundColor Yellow
    aws s3 mb s3://$BUCKET_NAME --region us-east-2
} else {
    Write-Host "Bucket ya existe" -ForegroundColor Green
}

# 4. Subir código a S3
Write-Host "`n[4/6] Subiendo codigo Lambda a S3...`n" -ForegroundColor Yellow
aws s3 cp ../java-app/build/libs/users-api-1.0-SNAPSHOT.jar `
    s3://$BUCKET_NAME/java/users-api-1.0-SNAPSHOT.jar

# Empaquetar Node.js (solo archivos necesarios)
Write-Host "Empaquetando codigo Node.js..." -ForegroundColor Yellow
Compress-Archive -Path ../node-app/index.js,../node-app/package.json `
    -DestinationPath lambda.zip -Force
aws s3 cp lambda.zip s3://$BUCKET_NAME/node/lambda.zip
Remove-Item lambda.zip

# 5. Subir template
Write-Host "`n[5/6] Subiendo template CloudFormation a S3...`n" -ForegroundColor Yellow
aws s3 cp template.yaml s3://$BUCKET_NAME/cloudformation/template.yaml

# 6. Desplegar stack
Write-Host "`n[6/6] Desplegando stack CloudFormation...`n" -ForegroundColor Yellow
$stackExists = aws cloudformation describe-stacks --stack-name pragma-users-cloudformation --region us-east-2 2>&1

if ($LASTEXITCODE -ne 0) {
    Write-Host "Creando nuevo stack..." -ForegroundColor Yellow
    aws cloudformation create-stack `
        --stack-name pragma-users-cloudformation `
        --template-url "https://$BUCKET_NAME.s3.us-east-2.amazonaws.com/cloudformation/template.yaml" `
        --parameters ParameterKey=LambdaCodeBucket,ParameterValue=$BUCKET_NAME `
        --capabilities CAPABILITY_NAMED_IAM `
        --region us-east-2
} else {
    Write-Host "Actualizando stack existente..." -ForegroundColor Yellow
    aws cloudformation update-stack `
        --stack-name pragma-users-cloudformation `
        --template-url "https://$BUCKET_NAME.s3.us-east-2.amazonaws.com/cloudformation/template.yaml" `
        --parameters ParameterKey=LambdaCodeBucket,ParameterValue=$BUCKET_NAME `
        --capabilities CAPABILITY_NAMED_IAM `
        --region us-east-2
}

# Esperar a que complete
Write-Host "`nEsperando a que el stack se complete...`n" -ForegroundColor Yellow
aws cloudformation wait stack-create-complete --stack-name pragma-users-cloudformation --region us-east-2

# Obtener URL del API
$API_URL = aws cloudformation describe-stacks `
    --stack-name pragma-users-cloudformation `
    --region us-east-2 `
    --query "Stacks[0].Outputs[?OutputKey=='ApiUrl'].OutputValue" `
    --output text

Write-Host "`n============================================" -ForegroundColor Green
Write-Host "  Despliegue Completado" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
Write-Host "`nAPI URL: $API_URL" -ForegroundColor Cyan
Write-Host "`nNota: Revisa tu email para confirmar la suscripcion SNS`n" -ForegroundColor Yellow
```

**Explicación para entrevista**:
> "El script automatiza 6 pasos:
> 1. **Compila Java** con Gradle
> 2. **Crea bucket S3** único por cuenta (usando Account ID)
> 3. **Sube JARs y código Node** a S3
> 4. **Sube template** a S3 (para evitar problemas de encoding)
> 5. **Crea/actualiza stack** usando URL de S3
> 6. **Espera** hasta completar y muestra la URL del API
> 
> Es más complejo que `serverless deploy`, pero es 100% AWS nativo."

---

### Diferencias Clave: Serverless vs CloudFormation

| Aspecto | Serverless Framework | CloudFormation Puro |
|---------|---------------------|---------------------|
| **Definición de Lambda** | 10 líneas | 50 líneas (función + rol + policies) |
| **API Gateway** | Automático | 15 recursos (API, Stage, Routes, Integrations, Permissions) |
| **IAM Roles** | Generados automáticamente | Definidos explícitamente (uno por Lambda) |
| **Empaquetado** | Automático | Manual (Gradle + script PowerShell) |
| **Despliegue** | `serverless deploy` | Script PowerShell + S3 + CloudFormation CLI |
| **Debugging** | Más difícil (abstracción) | Más fácil (todo explícito) |
| **Tiempo de setup** | 5 minutos | 15 minutos |
| **Líneas de YAML** | 200 | 900 |
| **Control** | Alto | Total |
| **Curva de aprendizaje** | Fácil | Media-Alta |

**Explicación para entrevista**:
> "Ambos producen la misma infraestructura funcional. La diferencia es en CÓMO:
> 
> **Serverless Framework**: 'Haz esto por mí' (declarativo de alto nivel)
> **CloudFormation**: 'Haz exactamente esto, paso a paso' (declarativo de bajo nivel)
> 
> Ventajas de CloudFormation puro:
> - Debugging más fácil (ves exactamente qué crea)
> - Sin dependencias externas (solo AWS CLI)
> - Más control sobre naming y configuración
> - Mejor para compliance y governance
> 
> Ventajas de Serverless:
> - Desarrollo más rápido
> - Menos código boilerplate
> - Ecosistema de plugins
> - Multi-cloud potencial"

---

## 📝 Comparación Lado a Lado: Serverless Framework vs CloudFormation

### Serverless Framework (200 líneas)

**Ventajas**:
```yaml
functions:
  createUser:
    handler: com.pragma.handler.UserHandler::createUser
    runtime: java11
    events:
      - httpApi:
          path: /users
          method: POST
```

✅ Conciso (automático)  
✅ Gestión de roles automática  
✅ Empaquetado automático  
✅ Deploy rápido (3 min)

### CloudFormation Puro (900 líneas)

**Control total**:
```yaml
CreateUserFunction:
  Type: AWS::Lambda::Function
  Properties:
    FunctionName: pragma-users-cloudformation-createUser
    Runtime: java11
    Handler: com.pragma.handler.UserHandler::createUser
    Code:
      S3Bucket: !Ref LambdaCodeBucket
      S3Key: java/users-api-1.0-SNAPSHOT.jar
    Role: !GetAtt CreateUserRole.Arn
    Environment:
      Variables:
        USERS_TABLE: !Ref UsersTable
        SQS_QUEUE_URL: !Ref UserCreationQueue

CreateUserRole:
  Type: AWS::IAM::Role
  Properties:
    AssumeRolePolicyDocument:
      Statement:
        - Effect: Allow
          Principal:
            Service: lambda.amazonaws.com
          Action: sts:AssumeRole
    ManagedPolicyArns:
      - arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole
    Policies:
      - PolicyName: DynamoDBAccess
        PolicyDocument:
          Statement:
            - Effect: Allow
              Action: dynamodb:PutItem
              Resource: !GetAtt UsersTable.Arn
      - PolicyName: SQSAccess
        PolicyDocument:
          Statement:
            - Effect: Allow
              Action: sqs:SendMessage
              Resource: !GetAtt UserCreationQueue.Arn
```

✅ Control total sobre cada recurso  
✅ Debugging más fácil  
✅ Enterprise ready  
✅ Sin dependencias externas (solo AWS CLI)

**Explicación para entrevista**:
> "Ambos producen la misma infraestructura, pero:
> 
> **Serverless Framework**: Ideal para MVPs, startups, equipos pequeños
> **CloudFormation**: Ideal para enterprise, compliance, equipos grandes
> 
> Yo implementé ambos para demostrar:
> 1. Capacidad de desarrollo rápido (Serverless)
> 2. Comprensión profunda de AWS (CloudFormation)
> 
> En un proyecto real, elegiría según el contexto empresarial."

---

## 💻 Desarrollo Backend

### Java - Handlers

**¿Por qué Java para GET y POST?**

> "Java es ideal para operaciones críticas de lectura/escritura por:
> - Tipado fuerte (menos errores en producción)
> - Performance después de warm-up
> - Integración con herramientas enterprise (Maven/Gradle)
> - Familiaridad en equipos bancarios/financieros"

**Estructura del código**:

```java
public class UserHandler implements RequestHandler<APIGatewayProxyRequestEvent, APIGatewayProxyResponseEvent> {
    
    // Clientes AWS (singleton)
    private final AmazonDynamoDB dbClient = AmazonDynamoDBClientBuilder.standard().build();
    private final DynamoDB dynamoDB = new DynamoDB(dbClient);
    private final AmazonSQS sqs = AmazonSQSClientBuilder.defaultClient();
    
    // Configuración desde variables de entorno
    private final String tableName = System.getenv("USERS_TABLE");
    private final String queueUrl = System.getenv("SQS_QUEUE_URL");
    
    public APIGatewayProxyResponseEvent getUser(APIGatewayProxyRequestEvent request, Context context) {
        String id = request.getPathParameters().get("id");
        Table table = dynamoDB.getTable(tableName);
        Item item = table.getItem("id", id);
        
        if (item == null) {
            return createResponse(404, "{\"error\":\"User not found\"}");
        }
        
        return createResponse(200, item.toJSON());
    }
    
    public APIGatewayProxyResponseEvent createUser(APIGatewayProxyRequestEvent request, Context context) {
        // Parse body
        Map<String, String> body = gson.fromJson(request.getBody(), Map.class);
        String id = UUID.randomUUID().toString();
        
        // 1. Save to DynamoDB
        table.putItem(new Item()
            .withPrimaryKey("id", id)
            .withString("name", body.get("name"))
            .withString("email", body.get("email")));
        
        // 2. Send to SQS
        sqs.sendMessage(new SendMessageRequest(queueUrl, gson.toJson(Map.of(
            "id", id,
            "email", body.get("email")
        ))));
        
        return createResponse(201, "{\"id\":\"" + id + "\"}");
    }
}
```

**Dependencias (build.gradle)**:
```gradle
dependencies {
    implementation 'com.amazonaws:aws-lambda-java-core:1.2.2'
    implementation 'com.amazonaws:aws-lambda-java-events:3.11.0'
    implementation 'com.amazonaws:aws-java-sdk-dynamodb:1.12.500'
    implementation 'com.amazonaws:aws-java-sdk-sqs:1.12.500'
    implementation 'com.google.code.gson:gson:2.10.1'
}
```

**Build**:
```bash
cd java-app
./gradlew shadowJar  # Crea JAR con todas las dependencias
```

---

### Node.js - Handlers

**¿Por qué Node.js para PUT y DELETE?**

> "Node.js es ideal para operaciones simples por:
> - Desarrollo rápido (menos boilerplate)
> - Cold start más rápido (~50ms vs ~2s de Java)
> - Mejor para I/O bound operations
> - AWS SDK v3 es muy eficiente (tree-shaking)"

**Estructura del código**:

```javascript
const { DynamoDBClient } = require("@aws-sdk/client-dynamodb");
const { DynamoDBDocumentClient, UpdateCommand, DeleteCommand } = require("@aws-sdk/lib-dynamodb");
const { SNSClient, PublishCommand } = require("@aws-sdk/client-sns");

// Clientes AWS
const client = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(client);
const snsClient = new SNSClient({});

// Configuración desde variables de entorno
const TABLE_NAME = process.env.USERS_TABLE;
const SNS_TOPIC_ARN = process.env.SNS_TOPIC_ARN;

// PUT /users/{id}
exports.updateUser = async (event) => {
  const id = event.pathParameters.id;
  const body = JSON.parse(event.body);
  
  await docClient.send(new UpdateCommand({
    TableName: TABLE_NAME,
    Key: { id },
    UpdateExpression: "set #n = :n, email = :e",
    ExpressionAttributeNames: { "#n": "name" },  // 'name' es reserved keyword
    ExpressionAttributeValues: { 
      ":n": body.name, 
      ":e": body.email 
    }
  }));

  return {
    statusCode: 200,
    body: JSON.stringify({ message: "Updated" })
  };
};

// DELETE /users/{id}
exports.deleteUser = async (event) => {
  const id = event.pathParameters.id;
  
  await docClient.send(new DeleteCommand({
    TableName: TABLE_NAME,
    Key: { id }
  }));

  return {
    statusCode: 200,
    body: JSON.stringify({ message: "Deleted" })
  };
};

// Worker - SQS Consumer
exports.sendEmailWorker = async (event) => {
  for (const record of event.Records) {
    const user = JSON.parse(record.body);
    
    await snsClient.send(new PublishCommand({
      TopicArn: SNS_TOPIC_ARN,
      Message: `Bienvenido usuario ${user.id}`,
      Subject: "Cuenta creada"
    }));
  }
};
```

**Dependencias (package.json)**:
```json
{
  "dependencies": {
    "@aws-sdk/client-dynamodb": "^3.x",
    "@aws-sdk/lib-dynamodb": "^3.x",
    "@aws-sdk/client-sns": "^3.x"
  }
}
```

---

## 🔐 Configuración de Seguridad

### Least Privilege Matrix

| Lambda | DynamoDB | SQS | SNS |
|--------|----------|-----|-----|
| **getUser** | ✅ GetItem | ❌ | ❌ |
| **createUser** | ✅ PutItem | ✅ SendMessage | ❌ |
| **updateUser** | ✅ UpdateItem | ❌ | ❌ |
| **deleteUser** | ✅ DeleteItem | ❌ | ❌ |
| **sendEmailWorker** | ❌ | ✅ Receive/Delete | ✅ Publish |

**Explicación para entrevista**:
> "Esta matriz demuestra Least Privilege puro. Cada Lambda tiene exactamente lo que necesita. Por ejemplo:
> - getUser no puede escribir en DynamoDB
> - updateUser no puede enviar mensajes a SQS
> - Worker no puede acceder a DynamoDB
> 
> Si una Lambda es comprometida, el daño está limitado."

---

## 🚀 Despliegue y Comandos

### Despliegue Serverless Framework

```bash
# 1. Compilar Java
cd java-app
./gradlew shadowJar
cd ..

# 2. Instalar dependencias Node
npm install

# 3. Desplegar
npx serverless deploy

# Output:
# ✔ Service deployed to stack pragma-users-serverless-dev
# endpoint: https://j2tfrqvvjd.execute-api.us-east-2.amazonaws.com
# functions:
#   getUser: pragma-users-serverless-dev-getUser
#   createUser: pragma-users-serverless-dev-createUser
#   updateUser: pragma-users-serverless-dev-updateUser
#   deleteUser: pragma-users-serverless-dev-deleteUser
#   sendEmailWorker: pragma-users-serverless-dev-sendEmailWorker
```

**Explicación para entrevista**:
> "El comando `serverless deploy`:
> 1. Lee serverless.yml
> 2. Valida sintaxis
> 3. Empaqueta código (crea ZIP automáticamente)
> 4. Genera template CloudFormation (puedes verlo con `serverless package`)
> 5. Sube a S3 (crea bucket automáticamente)
> 6. Despliega el stack
> 7. Conecta todo (API Gateway, Lambdas, permisos)
> 
> Todo esto en UN solo comando. Es la ventaja de la abstracción."

---

### Despliegue CloudFormation

```powershell
cd cloudformation
powershell -ExecutionPolicy Bypass -File .\deploy.ps1

# El script hace:
# 1. Compila Java con Gradle
# 2. Obtiene Account ID de AWS
# 3. Crea bucket S3 (si no existe)
# 4. Sube JARs y código Node
# 5. Sube template.yaml
# 6. Crea/actualiza stack CloudFormation
# 7. Espera a que complete (3-5 minutos)
```

**Explicación para entrevista**:
> "Con CloudFormation puro, TODO es manual:
> - Yo decido el nombre del bucket (uso Account ID para unicidad)
> - Yo subo el código a S3
> - Yo especifico la ubicación S3 en el template
> - Yo llamo a `aws cloudformation create-stack`
> 
> Es más trabajo, pero tengo control total del proceso. En CI/CD empresarial, este nivel de control es valioso."

---

## ✅ Validación y Testing

### Validar que AMBOS stacks están desplegados

```bash
# Ver stacks activos
aws cloudformation list-stacks --region us-east-2 \
  --query "StackSummaries[?contains(StackName, 'pragma-users')].{Name:StackName, Status:StackStatus}" \
  --output table

# Output esperado:
# -----------------------------------------------------------------
# |                        ListStacks                            |
# +------------------------------------------+-------------------+
# |                   Name                   |     Status        |
# +------------------------------------------+-------------------+
# |  pragma-users-serverless-dev             | CREATE_COMPLETE   |
# |  pragma-users-cloudformation             | CREATE_COMPLETE   |
# +------------------------------------------+-------------------+
```

**Explicación para entrevista**:
> "Tengo ambos stacks coexistiendo en la misma cuenta AWS. Tienen nombres diferentes y recursos con nombres únicos, por lo que no hay conflictos. Esto demuestra que ambos enfoques producen infraestructura funcional independiente."

---

### Testing del Flujo Completo (Serverless Framework)

```bash
# URL del API Serverless
BASE_URL="https://j2tfrqvvjd.execute-api.us-east-2.amazonaws.com"

# 1. Crear usuario (POST)
curl -X POST $BASE_URL/users \
  -H "Content-Type: application/json" \
  -d '{"name":"Ana Garcia","email":"ana@test.com"}'

# Respuesta esperada:
# {"id":"abc-123-xyz","message":"User created and queued"}

# 2. Obtener usuario (GET)
USER_ID="abc-123-xyz"  # Del paso anterior
curl $BASE_URL/users/$USER_ID

# Respuesta esperada:
# {"id":"abc-123-xyz","name":"Ana Garcia","email":"ana@test.com"}

# 3. Actualizar usuario (PUT)
curl -X PUT $BASE_URL/users/$USER_ID \
  -H "Content-Type: application/json" \
  -d '{"name":"Ana Updated","email":"ana.new@test.com"}'

# Respuesta esperada:
# {"message":"Updated (NodeJS)"}

# 4. Verificar actualización (GET)
curl $BASE_URL/users/$USER_ID

# Respuesta esperada:
# {"id":"abc-123-xyz","name":"Ana Updated","email":"ana.new@test.com"}

# 5. Eliminar usuario (DELETE)
curl -X DELETE $BASE_URL/users/$USER_ID

# Respuesta esperada:
# {"message":"Deleted (NodeJS)"}

# 6. Verificar eliminación (GET - debe fallar)
curl $BASE_URL/users/$USER_ID

# Respuesta esperada:
# 404 Not Found
```

**Explicación para entrevista**:
> "Este flujo valida el CRUD completo:
> - POST crea en DynamoDB y dispara el flujo asíncrono (SQS → Worker → SNS → Email)
> - GET lee de DynamoDB
> - PUT actualiza
> - DELETE elimina
> 
> El email llega ~3 segundos después del POST, demostrando el flujo event-driven."

---

### Testing del Flujo Completo (CloudFormation)

```bash
# URL del API CloudFormation
BASE_URL="https://7a10hy4un9.execute-api.us-east-2.amazonaws.com"

# Los mismos comandos pero con la URL de CloudFormation
curl -X POST $BASE_URL/users \
  -H "Content-Type: application/json" \
  -d '{"name":"Pedro Lopez","email":"pedro@test.com"}'

# El flujo es IDÉNTICO porque la arquitectura es la misma
```

**Explicación para entrevista**:
> "Ambos APIs son funcionalmente equivalentes. La diferencia está en CÓMO se desplegaron, no en QUÉ hacen. Esto demuestra que CloudFormation y Serverless Framework son dos caminos hacia el mismo destino."

---

### Validar Seguridad (Least Privilege)

**Test 1: Verificar que getUser NO puede escribir**

```bash
# Ver permisos del rol
aws iam get-role-policy \
  --role-name pragma-users-serverless-dev-getUser-role \
  --policy-name getUser-policy

# Output esperado: Solo dynamodb:GetItem, NO PutItem ni UpdateItem
```

**Test 2: Intentar acceso no autorizado a SQS**

```bash
# Intentar enviar mensaje directamente (debe fallar)
aws sqs send-message \
  --queue-url https://sqs.us-east-2.amazonaws.com/545809281156/pragma-users-serverless-dev-queue \
  --message-body '{"test":"unauthorized"}' \
  --region us-east-2

# Error esperado:
# An error occurred (AccessDenied) when calling the SendMessage operation
```

**Test 3: Ver Resource Policy de SQS**

```bash
aws sqs get-queue-attributes \
  --queue-url https://sqs.us-east-2.amazonaws.com/545809281156/pragma-users-cloudformation-queue \
  --attribute-names Policy \
  --region us-east-2

# Output: Política que SOLO permite envíos desde createUser Lambda
```

**Explicación para entrevista**:
> "Estos tests validan que la seguridad funciona:
> - Las políticas IAM están correctamente configuradas
> - Los accesos no autorizados son bloqueados
> - Las Resource Policies protegen SQS y SNS
> 
> En una auditoría de seguridad, estos comandos demostrarían compliance con Least Privilege."

---

### Validar Flujo Event-Driven

**Monitorear en tiempo real**:

```bash
# Terminal 1: Ver logs de createUser
aws logs tail /aws/lambda/pragma-users-serverless-dev-createUser \
  --region us-east-2 \
  --follow

# Terminal 2: Ver logs del Worker
aws logs tail /aws/lambda/pragma-users-serverless-dev-sendEmailWorker \
  --region us-east-2 \
  --follow

# Terminal 3: Crear usuario
curl -X POST https://j2tfrqvvjd.execute-api.us-east-2.amazonaws.com/users \
  -H "Content-Type: application/json" \
  -d '{"name":"Test User","email":"test@example.com"}'
```

**Qué verás**:

```
Terminal 1 (createUser):
START RequestId: abc-123-def
[INFO] Guardando usuario en DynamoDB: id=xyz-789
[INFO] Enviando mensaje a SQS: {"id":"xyz-789","email":"test@example.com"}
END RequestId: abc-123-def
REPORT Duration: 234.56 ms  Billed Duration: 235 ms  Memory Size: 512 MB

Terminal 2 (Worker) - 2 segundos después:
START RequestId: ghi-456-jkl
[INFO] Procesando evento SQS para: test@example.com
[INFO] Publicando en SNS: Bienvenido usuario xyz-789
END RequestId: ghi-456-jkl
REPORT Duration: 89.12 ms  Billed Duration: 90 ms  Memory Size: 256 MB
```

**Explicación para entrevista**:
> "Esta es la prueba definitiva del flujo event-driven:
> 1. createUser responde al usuario INMEDIATAMENTE (200ms)
> 2. SQS recibe el mensaje
> 3. Worker se dispara automáticamente (~2s después)
> 4. SNS envía el email
> 
> El usuario no espera por operaciones lentas. Esto es arquitectura asíncrona bien hecha."

---

### Validar Diferencias de Performance

**Cold Start: Java vs Node.js**

```bash
# 1. "Enfriar" las Lambdas (esperar 15 minutos sin tráfico)

# 2. Medir Java (GET)
time curl https://j2tfrqvvjd.execute-api.us-east-2.amazonaws.com/users/test-id

# Cold start: ~2-3 segundos
# Warm: ~100-200ms

# 3. Medir Node.js (PUT)
time curl -X PUT https://j2tfrqvvjd.execute-api.us-east-2.amazonaws.com/users/test-id \
  -H "Content-Type: application/json" \
  -d '{"name":"Test","email":"test@test.com"}'

# Cold start: ~50-100ms
# Warm: ~50-80ms
```

**Explicación para entrevista**:
> "Java tiene cold start más lento (~2s) porque:
> - JVM initialization
> - Class loading
> - SDK initialization
> 
> Node.js es más rápido (~50ms) porque:
> - V8 engine ligero
> - JavaScript interpretado
> 
> En producción, mitigarías el cold start de Java con:
> - Provisioned Concurrency
> - Lambda SnapStart (Java 11+)
> - Scheduled warm-up
> 
> Para este MVP, el cold start es aceptable."

---

### Comparar Ambos Stacks

```bash
# Ver recursos de Serverless Framework
aws cloudformation describe-stack-resources \
  --stack-name pragma-users-serverless-dev \
  --region us-east-2 \
  --query 'StackResources[*].[ResourceType,LogicalResourceId]' \
  --output table

# Ver recursos de CloudFormation
aws cloudformation describe-stack-resources \
  --stack-name pragma-users-cloudformation \
  --region us-east-2 \
  --query 'StackResources[*].[ResourceType,LogicalResourceId]' \
  --output table

# Comparar: Ambos tienen ~35 recursos del mismo tipo
```

**Explicación para entrevista**:
> "Ambos stacks tienen recursos equivalentes:
> - 5 Lambdas
> - 5 IAM Roles
> - 1 API Gateway
> - 1 DynamoDB Table
> - 1 SQS Queue
> - 1 SNS Topic
> - ~20 recursos de integración (Routes, Permissions, etc.)
> 
> La diferencia está en CÓMO se definieron, no en QUÉ se creó."

---

## ❓ Preguntas Frecuentes en Entrevistas

### P1: ¿Por qué usaste dos tecnologías (Java y Node.js)?

**R**: "Para demostrar versatilidad y aplicar el principio 'right tool for the job':
- **Java**: Operaciones críticas (GET/POST) que requieren robustez
- **Node.js**: Operaciones simples (PUT/DELETE) y procesamiento asíncrono

En producción, la elección dependería de:
- Expertise del equipo
- Latencia requerida (cold start)
- Complejidad del negocio"

### P2: ¿Qué pasa si DynamoDB falla?

**R**: "Implementé retry automático en el SDK. Si persiste:
1. La Lambda retorna 500 al usuario
2. CloudWatch registra el error
3. SNS puede alertar al equipo (si se configura alarma)

Para mejorar:
- DynamoDB Global Tables (multi-región)
- Circuit breaker pattern
- Fallback a caché (ElastiCache)"

### P3: ¿Cómo manejas el cold start de Java?

**R**: "Estrategias:
1. **Provisioned Concurrency**: Pre-calentar Lambdas ($$)
2. **Lambda SnapStart**: Snapshot del proceso inicializado (Java 11+)
3. **Scheduled warm-up**: CloudWatch Event cada 5 min
4. **Migrar a Node/Python**: Para endpoints menos críticos

En mi proyecto, el cold start de Java es ~2s, aceptable para un MVP."

### P4: ¿Cómo validaste la seguridad?

**R**: "Tres niveles de validación:

**Funcional**:
- Creé usuario → Verifiqué en DynamoDB → Confirmé email

**Seguridad**:
- Intenté enviar a SQS sin credenciales → Falló ✅
- Intenté publicar en SNS desde createUser → Falló ✅

**Auditoría**:
- Revisé políticas IAM con AWS CLI
- Documenté todo en COMANDOS-UTILES.md"

### P5: ¿Cuál fue el mayor desafío?

**R**: "El encoding UTF-8 en Windows al desplegar CloudFormation. AWS CLI en PowerShell tenía problemas leyendo el YAML.

**Solución**:
1. Subir template a S3 primero
2. Usar URL de S3 en `create-stack` en lugar del archivo local
3. Cambiar estrategia de empaquetado para node_modules

Lo documenté en TROUBLESHOOTING.md para referencia futura."

### P6: ¿Cómo escala esta arquitectura?

**R**: "Escalabilidad por componente:

- **Lambda**: 1,000 instancias concurrentes por región (soft limit)
- **DynamoDB**: Ilimitado con on-demand
- **SQS**: Ilimitado (throughput)
- **API Gateway**: 10,000 RPS (soft limit)

Cuellos de botella potenciales:
- Cuota de Lambda en la cuenta AWS
- Throttling en DynamoDB (si provisioned)
- Límites de SNS email (100 por segundo)

Para millones de usuarios:
- Multi-región
- DynamoDB Global Tables
- SES en lugar de SNS para emails"

---

## 🎯 Mensaje Final para la Entrevista

> "Este proyecto me permitió aplicar principios modernos de cloud:
> 
> ✅ **Event-Driven Architecture**: Desacoplamiento y resiliencia
> ✅ **Infrastructure as Code**: Reproducible y versionado
> ✅ **Security by Design**: Least Privilege desde el inicio
> ✅ **Multi-language**: Right tool for the job
> 
> Lo más valioso fue aprender a:
> - Diseñar arquitecturas escalables
> - Implementar seguridad enterprise
> - Troubleshootear problemas reales
> - Documentar para el equipo
> 
> Estoy listo para aplicar esto en proyectos reales de la empresa."

---

---

## 🎯 Resumen: Serverless Framework vs CloudFormation (Para Entrevista)

### Tabla Comparativa Completa

| Aspecto | Serverless Framework | CloudFormation Puro | Cuándo Usar |
|---------|---------------------|---------------------|-------------|
| **Líneas de código** | 200 | 900 | SLS: MVP rápido / CF: Control total |
| **Tiempo de setup** | 5 min | 15 min | SLS: Desarrollo ágil / CF: Setup controlado |
| **Definición de Lambda** | 10 líneas | 50 líneas | SLS: Conciso / CF: Explícito |
| **IAM Roles** | Automático | Manual (5 roles) | SLS: Desarrollo / CF: Auditoría |
| **API Gateway** | 1 bloque | 15 recursos | SLS: Simplificado / CF: Control routing |
| **Empaquetado** | Automático (ZIP) | Manual (S3) | SLS: Dev local / CF: CI/CD enterprise |
| **Despliegue** | `sls deploy` | Script + AWS CLI | SLS: 1 comando / CF: Pipeline controlado |
| **Rollback** | `sls remove` | Stack delete | SLS: Rápido / CF: Controlado |
| **Debugging** | Difícil (abstracción) | Fácil (explícito) | SLS: Trust framework / CF: Control total |
| **Resource naming** | Automático (hash) | Explícito | SLS: No importa / CF: Naming standards |
| **Multi-ambiente** | Stages (dev, prod) | Stacks separados | SLS: Built-in / CF: Manual |
| **Plugins** | Ecosistema rico | N/A (solo AWS) | SLS: Extensibilidad / CF: Nativo |
| **Dependencias** | Node.js, npm | Solo AWS CLI | SLS: Laptop dev / CF: CI/CD mínimo |
| **Curva aprendizaje** | Fácil (DSL) | Media (YAML AWS) | SLS: Junior / CF: Senior |
| **Enterprise ready** | ⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ | SLS: Startups / CF: Bancos |
| **Compliance** | Bueno | Excelente | SLS: General / CF: SOC2, PCI-DSS |
| **Portabilidad** | Multi-cloud potencial | AWS exclusivo | SLS: Vendor flexibility / CF: AWS committed |

---

### Cuando el Entrevistador Pregunta: "¿Cuál usarías en producción?"

**Respuesta recomendada**:

> "Depende del contexto empresarial:
> 
> **Usaría Serverless Framework si:**
> - Es una startup o equipo pequeño (~5 devs)
> - Necesito iterar rápido (MVP, proof of concept)
> - El equipo es nuevo en AWS
> - Quiero ecosistema de plugins (warmup, offline, etc.)
> - Potencialmente migraré a otro cloud
> 
> **Usaría CloudFormation si:**
> - Es una empresa grande con governance estricto
> - Hay requisitos de compliance (SOC2, PCI-DSS)
> - El equipo DevOps ya domina CloudFormation
> - Necesito debugging granular de recursos
> - Hay naming standards corporativos
> - Quiero CI/CD 100% AWS nativo (CodePipeline)
> 
> **En mi proyecto actual**:
> - Demostré ambos para mostrar versatilidad
> - En una empresa real, consultaría con:
>   - Equipo de seguridad (compliance requirements)
>   - DevOps (herramientas existentes)
>   - Arquitectos (standards corporativos)"

---

## 🗣️ Estrategia de Explicación en Entrevista

### Estructura Recomendada (15-20 minutos)

#### Parte 1: Introducción (2 min)
```
1. Contexto del proyecto
2. Objetivo: Demostrar dominio de AWS con dos enfoques
3. Elevator pitch (30 segundos)
```

#### Parte 2: Arquitectura (5 min)
```
1. Dibujar diagrama en pizarra
2. Explicar flujo síncrono (CRUD)
3. Explicar flujo asíncrono (SQS → SNS)
4. Mencionar Least Privilege
```

#### Parte 3: Implementación (5 min)
```
1. Serverless Framework (código conciso)
2. CloudFormation puro (control total)
3. Por qué ambos
4. Cumplimiento de requisitos
```

#### Parte 4: Seguridad (3 min)
```
1. IAM Roles granulares
2. Resource Policies
3. DynamoDB privada
4. Validación de accesos
```

#### Parte 5: Demostración (3 min)
```
1. Mostrar ambos APIs funcionando
2. Crear usuario → Ver email
3. Mostrar logs en tiempo real (si hay laptop)
```

#### Parte 6: Aprendizajes (2 min)
```
1. Desafíos enfrentados (encoding UTF-8)
2. Cómo los resolví
3. Qué haría diferente
```

---

### Preguntas Difíciles y Cómo Responderlas

#### P: "¿Por qué no usaste Terraform en lugar de CloudFormation?"

**R**: 
> "Terraform es excelente para multi-cloud, pero CloudFormation tiene ventajas para AWS puro:
> - Integración nativa (no necesita state backend)
> - Stack drift detection automático
> - Rollback automático en errores
> - Sin costo adicional (Terraform Cloud tiene pricing)
> 
> Si el proyecto requiere multi-cloud, usaría Terraform. Si es AWS exclusivo, CloudFormation es más simple."

---

#### P: "¿Cómo manejarías secretos (API keys, passwords)?"

**R**:
> "En este MVP no hay autenticación, pero en producción usaría:
> 
> **AWS Secrets Manager** o **Parameter Store (SSM)**:
> ```yaml
> Environment:
>   Variables:
>     DB_PASSWORD: !Sub '{{resolve:secretsmanager:${SecretId}:SecretString:password}}'
> ```
> 
> **Ventajas**:
> - Rotación automática
> - Auditoría con CloudTrail
> - Encriptación at-rest con KMS
> - No hardcoded en código
> 
> Para API keys externas (Stripe, SendGrid), mismo enfoque."

---

#### P: "¿Cómo escalarías esto a millones de usuarios?"

**R**:
> "Optimizaciones por capa:
> 
> **Lambda**:
> - Provisioned Concurrency para Java (eliminar cold start)
> - Lambda Layers para compartir dependencias
> - Límite de concurrencia por función (evitar throttling downstream)
> 
> **DynamoDB**:
> - GSI (Global Secondary Index) para queries complejas
> - DAX (DynamoDB Accelerator) para caché
> - Auto Scaling (si uso provisioned capacity)
> 
> **API Gateway**:
> - CloudFront delante (CDN + edge caching)
> - Rate limiting por API key
> - WAF para DDoS protection
> 
> **SQS/SNS**:
> - FIFO queues si necesito orden garantizado
> - Dead Letter Queue para mensajes fallidos
> - Fan-out con múltiples workers
> 
> **Multi-región**:
> - DynamoDB Global Tables
> - Route53 latency-based routing
> - S3 replication para código Lambda"

---

#### P: "¿Cuánto cuesta ejecutar esto mensualmente?"

**R**:
> "Con free tier (primer año):
> - Lambda: $0 (1M requests gratis)
> - DynamoDB: $0 (25 GB gratis)
> - API Gateway: $0 (1M requests HTTP API gratis)
> - SQS: $0 (1M requests gratis)
> - SNS: $0 (1,000 emails gratis)
> **Total: $0/mes** con uso moderado
> 
> Sin free tier (10,000 requests/mes):
> - Lambda: $0.20 (0.0000002 por request)
> - DynamoDB: $0.25 (on-demand 1GB)
> - API Gateway: $1.00 ($1 por millón)
> - SQS: $0.40
> - SNS: $2.00
> **Total: ~$4/mes**
> 
> A 1 millón de requests/mes: ~$40-60/mes
> 
> Serverless es económico para tráfico variable, no para tráfico constante alto."

---

#### P: "¿Qué mejoras harías si tuvieras más tiempo?"

**R**:
> "En orden de prioridad:
> 
> **1. Testing automatizado** (1 semana):
> - Tests unitarios (JUnit, Jest)
> - Tests de integración (LocalStack)
> - Tests E2E (Postman collections en CI)
> 
> **2. CI/CD Pipeline** (1 semana):
> - GitHub Actions o AWS CodePipeline
> - Deploy automático a dev/staging/prod
> - Rollback automático si tests fallan
> 
> **3. Observabilidad** (3 días):
> - CloudWatch Dashboards personalizados
> - X-Ray para distributed tracing
> - Alarmas para errores de Lambda
> - Logs estructurados (JSON)
> 
> **4. Autenticación** (1 semana):
> - Cognito User Pools
> - API Gateway Authorizer
> - JWT tokens
> - Rate limiting por usuario
> 
> **5. Validación de datos** (2 días):
> - JSON Schema validation
> - Email format validation
> - Error handling robusto
> 
> **6. Documentación API** (2 días):
> - OpenAPI spec (Swagger)
> - API Gateway console docs
> - Postman collection publicada"

---

## 📝 Checklist Pre-Entrevista

### Conocimiento Técnico
- [ ] Puedo explicar qué es event-driven architecture
- [ ] Entiendo la diferencia entre síncrono y asíncrono
- [ ] Sé explicar Least Privilege con ejemplos
- [ ] Conozco las ventajas/desventajas de Java vs Node.js para Lambda
- [ ] Puedo dibujar la arquitectura en una pizarra
- [ ] Entiendo qué hace cada servicio AWS (Lambda, DynamoDB, SQS, SNS, API Gateway)

### Implementación
- [ ] Sé explicar por qué usé dos tecnologías (Java + Node.js)
- [ ] Puedo justificar la elección de Serverless Framework Y CloudFormation
- [ ] Entiendo la diferencia entre IAM Roles y Resource Policies
- [ ] Conozco el flujo completo desde POST hasta email
- [ ] Sé cómo se despliega cada stack

### Demostración
- [ ] Tengo ambos APIs funcionando
- [ ] Puedo hacer un POST en vivo y recibir el email
- [ ] Sé mostrar los logs en CloudWatch
- [ ] Puedo mostrar los recursos en la consola AWS

### Troubleshooting
- [ ] Conozco el problema de encoding UTF-8 que resolví
- [ ] Sé explicar cómo lo solucioné (S3 + URL)
- [ ] Puedo mencionar otros desafíos y soluciones

### Soft Skills
- [ ] Tengo un elevator pitch de 30 segundos
- [ ] Puedo explicar qué aprendí del proyecto
- [ ] Sé responder "¿qué harías diferente?"
- [ ] Tengo ejemplos de debugging que hice

---

## 🎯 Mensajes Clave para Recordar

### 1. Versatilidad Tecnológica
> "Implementé la misma arquitectura de dos formas para demostrar que entiendo tanto herramientas de alto nivel (Serverless) como bajo nivel (CloudFormation puro)."

### 2. Security First
> "Desde el diseño apliqué Least Privilege: cada Lambda tiene exactamente los permisos que necesita, validado con Resource Policies bidireccionales."

### 3. Event-Driven Expertise
> "El flujo asíncrono es clave: el usuario recibe respuesta en 200ms, pero el email se procesa en background. Esto es desacoplamiento real."

### 4. Problem Solver
> "Enfrenté problemas reales (encoding, cold start, empaquetado) y los resolví con investigación, documentación y prueba-error. Todo está documentado."

### 5. Production-Ready Mindset
> "Aunque es un MVP, pensé en seguridad, escalabilidad, monitoreo y costos desde el inicio. Conozco las mejoras necesarias para producción."

---

## 📚 Recursos para Profundizar

Si el entrevistador pregunta sobre algo que no dominas al 100%:

**Sobre Lambda**:
- "Conozco lo básico de Provisioned Concurrency, pero no lo implementé porque aumenta costos. Puedo investigarlo más si es crítico."

**Sobre DynamoDB**:
- "Implementé queries simples por partition key. Para queries complejas, sé que necesitaría GSI pero no los probé en este proyecto."

**Sobre CI/CD**:
- "Tengo scripts de despliegue automatizados, pero no CI/CD completo con tests. Es mi siguiente paso de aprendizaje."

**Estrategia**: Sé honesto sobre lo que NO sabes, pero menciona:
1. Lo que SÍ implementaste
2. Que conoces el concepto
3. Que estás dispuesto a aprender

---

## ✅ Checklist Final

Antes de la entrevista, asegúrate de que:

- [ ] **Ambos stacks están desplegados y funcionando**
- [ ] **Puedes acceder a la consola AWS** (para demostración en vivo)
- [ ] **Tienes los comandos curl listos** (en un archivo .txt)
- [ ] **Conoces las URLs de memoria** (o las tienes anotadas)
- [ ] **Has revisado los logs recientes** (para mostrar actividad)
- [ ] **El email de SNS está confirmado** (para recibir notificaciones)
- [ ] **Has practicado el elevator pitch** (30 segundos)
- [ ] **Sabes dibujar la arquitectura** (en papel o pizarra)
- [ ] **Tienes respuestas para las preguntas difíciles**
- [ ] **Has leído TODOS los documentos .md del proyecto**

---

**Tiempo estimado para explicar en entrevista**: 
- **Breve**: 5 minutos (arquitectura + demo)
- **Medio**: 15 minutos (arquitectura + implementación + demo)
- **Completo**: 30 minutos (todo + Q&A)

**Nivel de detalle**: Ajustable según el entrevistador (junior vs senior vs architect)

**Documentos de apoyo**: 
- GUIA-ENTREVISTA-TECNICA.md (este documento)
- DIAGRAMAS-VISUALES.md (para referencia visual)
- COMANDOS-UTILES.md (para testing en vivo)

---

# 🎉 ¡Estás listo para la entrevista!

Has creado un proyecto que demuestra:
✅ Dominio de AWS (8 servicios integrados)
✅ Arquitectura moderna (event-driven)
✅ Seguridad enterprise (Least Privilege)
✅ Versatilidad (Java + Node.js)
✅ IaC expertise (Serverless + CloudFormation)
✅ Problem solving (troubleshooting documentado)

**Este proyecto es un diferenciador significativo. Úsalo con confianza.**

**¡Mucha suerte! 🚀**

