# 🎓 GUÍA COMPLETA PARA PRINCIPIANTES - Serverless con AWS

## 📚 Índice
1. [¿Qué es Serverless?](#que-es-serverless)
2. [Spring Boot vs Serverless](#spring-boot-vs-serverless)
3. [Arquitectura del Proyecto](#arquitectura-del-proyecto)
4. [Componentes AWS Explicados](#componentes-aws-explicados)
5. [Flujo de Datos Completo](#flujo-de-datos-completo)
6. [Cómo Funciona Cada Endpoint](#como-funciona-cada-endpoint)
7. [Guía de Pruebas con Postman](#guia-de-pruebas-con-postman)
8. [Verificación Manual en AWS Console](#verificacion-manual-en-aws-console)

---

## 🤔 ¿Qué es Serverless?

### Definición Simple
**Serverless NO significa "sin servidores"**. Significa que **TÚ no administras los servidores**. AWS los maneja por ti.

### Analogía con el Mundo Real

#### Programación Tradicional (Spring Boot)
Es como **ser dueño de un restaurante**:
- 🏢 Tienes que rentar el local (servidor EC2)
- 👨‍🍳 Contratas personal fijo (pagan sueldo completo aunque no haya clientes)
- 💡 Pagas luz, agua, renta **TODO EL TIEMPO**
- 📈 Si llegan muchos clientes, debes contratar más personal rápidamente
- 💸 **Pagas 24/7**, incluso cuando NO hay clientes

**Ejemplo:**
```java
@SpringBootApplication
public class UserApplication {
    public static void main(String[] args) {
        SpringApplication.run(UserApplication.class, args);
        // Este servidor está corriendo 24/7 esperando peticiones
    }
}
```

#### Programación Serverless (Lambda)
Es como **contratar un servicio de catering bajo demanda**:
- 🎯 Solo pagas cuando alguien hace un pedido (pago por ejecución)
- ⚡ El personal aparece SOLO cuando hay clientes
- 🔄 Escala automáticamente (1 cliente = 1 chef, 1000 clientes = 1000 chefs)
- 💰 **Pagas solo por las peticiones que se ejecutan**
- 🛌 Si no hay clientes, NO pagas NADA

**Ejemplo:**
```java
public class UserHandler {
    // Esta función SOLO se ejecuta cuando llega una petición HTTP
    public APIGatewayProxyResponseEvent getUser(APIGatewayProxyRequestEvent request) {
        // Código ejecutado ÚNICAMENTE cuando alguien hace GET /users/{id}
    }
}
```

---

## 🔄 Spring Boot vs Serverless

### Comparación Detallada

| Aspecto | Spring Boot (Tradicional) | AWS Lambda (Serverless) |
|---------|---------------------------|-------------------------|
| **Servidor** | Tomcat corriendo 24/7 en EC2 | Lambda se activa SOLO al recibir petición |
| **Costo** | Pagas por el servidor completo ($50-200/mes) | Pagas por milisegundos de ejecución ($0.0001/request) |
| **Escalabilidad** | Manual: agregas instancias EC2 | Automática: AWS crea copias instantáneas |
| **Mantenimiento** | Tú actualizas SO, Java, parches de seguridad | AWS maneja TODO |
| **Cold Start** | No existe (servidor siempre activo) | Primera petición puede tardar ~500ms |
| **Límite de tiempo** | Sin límite | Máximo 15 minutos por petición |

### Ejemplo Comparativo

#### Spring Boot - Crear Usuario
```java
@RestController
@RequestMapping("/users")
public class UserController {
    
    @Autowired
    private UserRepository userRepository;
    
    @PostMapping
    public ResponseEntity<User> createUser(@RequestBody User user) {
        User saved = userRepository.save(user);
        return ResponseEntity.ok(saved);
    }
}

// Este controlador está EN MEMORIA 24/7 esperando peticiones
// Tomcat escucha en el puerto 8080 constantemente
```

#### Lambda Serverless - Crear Usuario
```java
public class UserHandler {
    private final DynamoDB dynamoDB;
    
    public APIGatewayProxyResponseEvent createUser(APIGatewayProxyRequestEvent request) {
        // Este código SOLO se ejecuta cuando alguien hace POST /users
        // Después de responder, la función se "apaga" (en segundos)
        // Pagas solo por los ~100ms que tardó en ejecutarse
        
        Map<String, Object> body = gson.fromJson(request.getBody(), Map.class);
        // ... guardar en DynamoDB
        return response(201, "Usuario creado");
    }
}
```

---

## 🏗️ Arquitectura del Proyecto

### Visión General (Spring Boot vs Esta Implementación)

#### Spring Boot Tradicional
```
Cliente → NGINX → Spring Boot App (Tomcat 24/7) → MySQL
                         ↓
                   @RestController
                   @Service
                   @Repository
```

#### Serverless (Esta Implementación)
```
Cliente → API Gateway → Lambda (solo cuando se necesita) → DynamoDB
                              ↓
                        SQS → Worker Lambda → SNS → Email
```

### Diagrama Explicado

```
┌─────────────────────────────────────────────────────────────────┐
│  NAVEGADOR / POSTMAN / CURL                                      │
│  "Quiero crear un usuario"                                       │
└────────────────────────┬────────────────────────────────────────┘
                         │ POST https://xxx.amazonaws.com/users
                         │ Body: {"name":"Juan","email":"juan@..."}
                         ▼
         ┌───────────────────────────────────────┐
         │  🌐 API GATEWAY (Punto de Entrada)    │
         │  - Recibe la petición HTTP            │
         │  - Valida el formato                  │
         │  - Llama a la Lambda correspondiente  │
         └───────────────┬───────────────────────┘
                         │
                         ▼
         ┌───────────────────────────────────────┐
         │  ⚡ Lambda: createUser (Java)         │
         │  - AWS "enciende" esta función        │
         │  - Parsea el JSON del body            │
         │  - Genera un UUID para el usuario     │
         └───────────────┬───────────────────────┘
                         │
            ┌────────────┴────────────┐
            ▼                         ▼
    ┌───────────────┐       ┌─────────────────┐
    │ 💾 DynamoDB   │       │ 📬 SQS Queue    │
    │ (Base Datos)  │       │ (Cola Mensajes) │
    │               │       │                 │
    │ Guarda:       │       │ Encola:         │
    │ {             │       │ {               │
    │  id: "123",   │       │  id: "123",     │
    │  name: "Juan" │       │  email: "..."   │
    │ }             │       │ }               │
    └───────────────┘       └────────┬────────┘
                                     │
                                     │ (Después de unos segundos)
                                     ▼
                         ┌────────────────────────┐
                         │ ⚡ Lambda: emailWorker │
                         │ - SQS dispara esta λ   │
                         │ - Lee mensaje de cola  │
                         │ - Envía a SNS          │
                         └────────────┬───────────┘
                                      │
                                      ▼
                         ┌─────────────────────────┐
                         │ 📧 SNS (Email Service)  │
                         │ - Envía correo real     │
                         │ - A: juan@example.com   │
                         │ - Asunto: Bienvenido    │
                         └─────────────────────────┘
```

---

## 🧩 Componentes AWS Explicados

### 1. 🌐 API Gateway (La Puerta de Entrada)

**¿Qué es?**
Es como el **recepcionista de un hotel**. Recibe todas las peticiones y las dirige al servicio correcto.

**En Spring Boot equivale a:**
```java
@SpringBootApplication
public class App {
    public static void main(String[] args) {
        SpringApplication.run(App.class);
        // Tomcat escucha en puerto 8080 ← Esto es el API Gateway
    }
}
```

**En Serverless:**
- API Gateway recibe: `POST https://xxx.amazonaws.com/users`
- Identifica que debe llamar a la Lambda `createUser`
- Transforma la petición HTTP a un objeto JSON para la Lambda
- Devuelve la respuesta al cliente

---

### 2. ⚡ AWS Lambda (Tus Funciones)

**¿Qué es?**
Son **funciones que se ejecutan SOLO cuando se necesitan**. 

**En Spring Boot equivale a:**
```java
@RestController
public class UserController {
    
    @GetMapping("/users/{id}")  // ← Esto es una Lambda
    public User getUser(@PathVariable String id) {
        return userService.findById(id);
    }
    
    @PostMapping("/users")      // ← Esto es otra Lambda
    public User createUser(@RequestBody User user) {
        return userService.save(user);
    }
}
```

**Diferencia clave:**
- **Spring Boot**: El `UserController` está EN MEMORIA 24/7
- **Lambda**: Cada función solo existe durante la petición (~100-500ms)

**Nuestras 5 Lambdas:**

1. **getUser** (Java)
   - Trigger: `GET /users/{id}`
   - Acción: Lee de DynamoDB
   - Equivalente Spring: `@GetMapping("/users/{id}")`

2. **createUser** (Java)
   - Trigger: `POST /users`
   - Acción: Guarda en DynamoDB + Envía mensaje a SQS
   - Equivalente Spring: `@PostMapping("/users")`

3. **updateUser** (Node.js)
   - Trigger: `PUT /users/{id}`
   - Acción: Actualiza registro en DynamoDB
   - Equivalente Spring: `@PutMapping("/users/{id}")`

4. **deleteUser** (Node.js)
   - Trigger: `DELETE /users/{id}`
   - Acción: Borra registro de DynamoDB
   - Equivalente Spring: `@DeleteMapping("/users/{id}")`

5. **sendEmailWorker** (Node.js)
   - Trigger: Mensaje llega a SQS (NO es HTTP)
   - Acción: Envía email via SNS
   - Equivalente Spring: `@RabbitListener` o `@KafkaListener`

---

### 3. 💾 DynamoDB (Base de Datos NoSQL)

**¿Qué es?**
Es como MongoDB o una tabla MySQL, pero **serverless** (no administras el servidor de BD).

**En Spring Boot equivale a:**
```java
@Entity
public class User {
    @Id
    private String id;
    private String name;
    private String email;
}

@Repository
interface UserRepository extends JpaRepository<User, String> {}
```

**En DynamoDB:**
```json
{
  "id": "123-456-789",        // Llave primaria
  "name": "Juan Perez",       // Atributo
  "email": "juan@example.com" // Atributo
}
```

**Ventajas vs MySQL tradicional:**
- ✅ Escala automáticamente (1 registro o 1 millón)
- ✅ No necesitas administrar servidor MySQL
- ✅ Pagas solo por las lecturas/escrituras que haces
- ⚠️ No soporta JOIN (debes desnormalizar datos)

---

### 4. 📬 SQS (Cola de Mensajes)

**¿Qué es?**
Es como una **bandeja de tareas pendientes**. Recibes mensajes y los procesas uno por uno.

**En Spring Boot equivale a:**
```java
@Service
public class EmailService {
    
    @Async
    public void sendWelcomeEmail(User user) {
        // Esto se ejecuta en segundo plano
        emailClient.send(user.getEmail(), "Bienvenido");
    }
}

// O usando RabbitMQ/Kafka:
@RabbitListener(queues = "user-created")
public void onUserCreated(UserCreatedEvent event) {
    sendEmail(event.getEmail());
}
```

**En Serverless (SQS):**
```
createUser Lambda → Envía mensaje a SQS → emailWorker Lambda lo procesa
```

**¿Por qué usar SQS?**
- ✅ **Desacopla servicios**: Si el email falla, no afecta la creación del usuario
- ✅ **Procesamiento asíncrono**: El usuario no espera a que se envíe el email
- ✅ **Retry automático**: Si falla, SQS reintenta automáticamente

---

### 5. 📧 SNS (Sistema de Notificaciones)

**¿Qué es?**
Es un **servicio de mensajería** que puede enviar emails, SMS, push notifications, etc.

**En Spring Boot equivale a:**
```java
@Service
public class EmailService {
    
    @Autowired
    private JavaMailSender mailSender;
    
    public void sendEmail(String to, String message) {
        SimpleMailMessage email = new SimpleMailMessage();
        email.setTo(to);
        email.setText(message);
        mailSender.send(email);
    }
}
```

**En Serverless (SNS):**
```javascript
await snsClient.send(new PublishCommand({
  TopicArn: SNS_TOPIC_ARN,
  Message: "Bienvenido a la plataforma"
}));
```

---

## 🔄 Flujo de Datos Completo

### Escenario: Usuario Hace POST para Crear una Cuenta

#### Paso 1: Cliente Envía Petición
```bash
POST https://zqpikeeqa3.execute-api.us-east-2.amazonaws.com/users
Content-Type: application/json

{
  "name": "Juan Perez",
  "email": "juan.perez@pragma.com.co"
}
```

#### Paso 2: API Gateway Procesa
- ✅ Valida que el Content-Type sea JSON
- ✅ Verifica que la ruta `/users` exista
- ✅ Identifica que debe llamar a la Lambda `createUser`
- ✅ Transforma la petición HTTP a un objeto `APIGatewayProxyRequestEvent`

#### Paso 3: Lambda createUser (Java) se Ejecuta
```java
public APIGatewayProxyResponseEvent createUser(APIGatewayProxyRequestEvent request) {
    // 1. AWS "enciende" esta función (cold start ~400ms primera vez)
    // 2. Parsea el body JSON
    Map<String, Object> body = gson.fromJson(request.getBody(), Map.class);
    String name = body.get("name");  // "Juan Perez"
    String email = body.get("email"); // "juan.perez@..."
    
    // 3. Genera un UUID único
    String id = UUID.randomUUID().toString(); // "819544cf-2d19..."
    
    // 4. Guarda en DynamoDB
    dynamoDB.putItem(new Item()
        .withPrimaryKey("id", id)
        .withString("name", name)
        .withString("email", email)
    );
    
    // 5. Envía mensaje a SQS
    sqs.sendMessage(queueUrl, gson.toJson(Map.of(
        "id", id,
        "name", name,
        "email", email
    )));
    
    // 6. Devuelve respuesta al cliente
    return response(201, "{\"id\":\"" + id + "\"}");
}
```

#### Paso 4: API Gateway Devuelve Respuesta
```json
HTTP/1.1 201 Created
Content-Type: application/json

{
  "id": "819544cf-2d19-48ab-b718-289d329f0dcb",
  "message": "User created and queued (Java)"
}
```

#### Paso 5: SQS Almacena el Mensaje (Asíncrono)
```json
{
  "id": "819544cf-2d19-48ab-b718-289d329f0dcb",
  "name": "Juan Perez",
  "email": "juan.perez@pragma.com.co",
  "message": "Bienvenido a la plataforma"
}
```

#### Paso 6: Lambda emailWorker se Dispara Automáticamente
```javascript
exports.sendEmailWorker = async (event) => {
  // AWS dispara esta función cuando hay mensajes en SQS
  
  for (const record of event.Records) {
    const user = JSON.parse(record.body);
    console.log("Procesando:", user.email);
    
    // Publica en SNS
    await snsClient.send(new PublishCommand({
      TopicArn: SNS_TOPIC_ARN,
      Subject: "Bienvenido a Pragma Users",
      Message: `Hola ${user.name}, tu cuenta con ID ${user.id} ha sido creada.`
    }));
  }
};
```

#### Paso 7: SNS Envía el Email
```
De: AWS Notifications <no-reply@sns.amazonaws.com>
Para: juan.perez@pragma.com.co
Asunto: Bienvenido a Pragma Users

Hola Juan Perez, tu cuenta con ID 819544cf-2d19... ha sido creada exitosamente.
```

---

## 📝 Cómo Funciona Cada Endpoint

### 1. GET /users/{id} - Obtener Usuario

**Código Java (UserHandler.java):**
```java
public APIGatewayProxyResponseEvent getUser(APIGatewayProxyRequestEvent request) {
    // 1. Extrae el ID de la URL
    String id = request.getPathParameters().get("id");
    
    // 2. Consulta DynamoDB
    Table table = dynamoDB.getTable(tableName);
    Item item = table.getItem("id", id);
    
    // 3. Si no existe, devuelve 404
    if (item == null) {
        return createResponse(404, "{\"message\":\"User not found\"}");
    }
    
    // 4. Devuelve el usuario en formato JSON
    return createResponse(200, item.toJSON());
}
```

**Equivalente Spring Boot:**
```java
@GetMapping("/users/{id}")
public ResponseEntity<User> getUser(@PathVariable String id) {
    return userRepository.findById(id)
        .map(ResponseEntity::ok)
        .orElse(ResponseEntity.notFound().build());
}
```

---

### 2. POST /users - Crear Usuario

**Flujo:**
1. Genera UUID único
2. Guarda en DynamoDB
3. Envía mensaje a SQS (para enviar email después)
4. Devuelve ID generado

**Código Java:**
```java
public APIGatewayProxyResponseEvent createUser(APIGatewayProxyRequestEvent request) {
    Map<String, Object> body = gson.fromJson(request.getBody(), Map.class);
    String id = UUID.randomUUID().toString();
    
    // Guardar en BD
    table.putItem(new Item()
        .withPrimaryKey("id", id)
        .withString("name", (String) body.get("name"))
        .withString("email", (String) body.get("email"))
    );
    
    // Encolar para envío de email
    sqs.sendMessage(queueUrl, gson.toJson(body));
    
    return createResponse(201, gson.toJson(Map.of("id", id)));
}
```

---

### 3. PUT /users/{id} - Actualizar Usuario

**Código Node.js (index.js):**
```javascript
exports.updateUser = async (event) => {
  const id = event.pathParameters.id;
  const body = JSON.parse(event.body);
  
  // Actualiza solo los campos proporcionados
  await docClient.send(new UpdateCommand({
    TableName: TABLE_NAME,
    Key: { id },
    UpdateExpression: "set #n = :n, email = :e",
    ExpressionAttributeNames: { "#n": "name" },
    ExpressionAttributeValues: {
      ":n": body.name,
      ":e": body.email
    }
  }));
  
  return { statusCode: 200, body: JSON.stringify({ message: "Updated" }) };
};
```

---

### 4. DELETE /users/{id} - Eliminar Usuario

**Código Node.js:**
```javascript
exports.deleteUser = async (event) => {
  const id = event.pathParameters.id;
  
  await docClient.send(new DeleteCommand({
    TableName: TABLE_NAME,
    Key: { id }
  }));
  
  return { statusCode: 200, body: JSON.stringify({ message: "Deleted" }) };
};
```

---

## 🧪 Guía de Pruebas con Postman

### Configuración Inicial de Postman

#### 1. Crear una Nueva Colección

1. Abre Postman
2. Click en **"New"** → **"Collection"**
3. Nombre: `Pragma Users API`
4. Descripción: `API Serverless para gestión de usuarios`

#### 2. Configurar Variables de Entorno

1. Click en el ícono de engranaje (⚙️) arriba a la derecha
2. Click en **"Add"**
3. Nombre: `Pragma Users - Dev`
4. Agrega esta variable:

| Variable | Initial Value | Current Value |
|----------|---------------|---------------|
| `base_url` | `https://zqpikeeqa3.execute-api.us-east-2.amazonaws.com` | `https://zqpikeeqa3.execute-api.us-east-2.amazonaws.com` |
| `user_id` | | (se llenará automáticamente) |

5. Click en **"Save"**

---

### 📬 Peticiones de Postman

#### Petición 1: Crear Usuario (POST)

**Configuración:**
```
Método: POST
URL: {{base_url}}/users
Headers:
  Content-Type: application/json
Body (raw):
{
  "name": "Juan Perez",
  "email": "juan.perez@pragma.com.co"
}
```

**Script de Test (Tab "Tests"):**
```javascript
// Guarda el ID del usuario creado para usarlo en otras peticiones
if (pm.response.code === 201) {
    var jsonData = pm.response.json();
    pm.environment.set("user_id", jsonData.id);
    pm.test("Usuario creado exitosamente", function () {
        pm.response.to.have.status(201);
        pm.expect(jsonData).to.have.property('id');
    });
}
```

**Respuesta Esperada:**
```json
{
  "id": "819544cf-2d19-48ab-b718-289d329f0dcb",
  "message": "User created and queued (Java)"
}
```

---

#### Petición 2: Obtener Usuario (GET)

**Configuración:**
```
Método: GET
URL: {{base_url}}/users/{{user_id}}
Headers:
  (ninguno necesario)
```

**Script de Test:**
```javascript
pm.test("Usuario obtenido correctamente", function () {
    pm.response.to.have.status(200);
    var jsonData = pm.response.json();
    pm.expect(jsonData).to.have.property('name');
    pm.expect(jsonData).to.have.property('email');
});
```

**Respuesta Esperada:**
```json
{
  "id": "819544cf-2d19-48ab-b718-289d329f0dcb",
  "name": "Juan Perez",
  "email": "juan.perez@pragma.com.co"
}
```

---

#### Petición 3: Actualizar Usuario (PUT)

**Configuración:**
```
Método: PUT
URL: {{base_url}}/users/{{user_id}}
Headers:
  Content-Type: application/json
Body (raw):
{
  "name": "Juan Carlos Perez",
  "email": "juanc.perez@pragma.com.co"
}
```

**Script de Test:**
```javascript
pm.test("Usuario actualizado correctamente", function () {
    pm.response.to.have.status(200);
    var jsonData = pm.response.json();
    pm.expect(jsonData.message).to.include("Updated");
});
```

**Respuesta Esperada:**
```json
{
  "message": "Updated (NodeJS)"
}
```

---

#### Petición 4: Eliminar Usuario (DELETE)

**Configuración:**
```
Método: DELETE
URL: {{base_url}}/users/{{user_id}}
Headers:
  (ninguno necesario)
```

**Script de Test:**
```javascript
pm.test("Usuario eliminado correctamente", function () {
    pm.response.to.have.status(200);
});
```

**Respuesta Esperada:**
```json
{
  "message": "Deleted (NodeJS)"
}
```

---

#### Petición 5: Verificar Eliminación (GET 404)

**Configuración:**
```
Método: GET
URL: {{base_url}}/users/{{user_id}}
```

**Script de Test:**
```javascript
pm.test("Usuario no existe (404)", function () {
    pm.response.to.have.status(404);
});
```

**Respuesta Esperada:**
```json
{
  "message": "User not found"
}
```

---

### 🔄 Ejecutar Todas las Pruebas

1. Click derecho en la colección `Pragma Users API`
2. Selecciona **"Run collection"**
3. Verifica que todas las peticiones se ejecuten en orden
4. Deberías ver ✅ en todas las pruebas

---

## 🖥️ Verificación Manual en AWS Console

### 1. Ver las Funciones Lambda

1. Ir a: https://console.aws.amazon.com/lambda
2. Región: **us-east-2 (Ohio)** (arriba a la derecha)
3. Verás 5 funciones:
   - `pragma-users-serverless-dev-getUser`
   - `pragma-users-serverless-dev-createUser`
   - `pragma-users-serverless-dev-updateUser`
   - `pragma-users-serverless-dev-deleteUser`
   - `pragma-users-serverless-dev-sendEmailWorker`

#### Probar una Lambda Manualmente

1. Click en `pragma-users-serverless-dev-getUser`
2. Click en la pestaña **"Test"**
3. **Event name**: `TestGetUser`
4. **Template**: `apigateway-aws-proxy`
5. Modifica el JSON:
```json
{
  "pathParameters": {
    "id": "TU_USER_ID_AQUI"
  },
  "httpMethod": "GET"
}
```
6. Click en **"Test"**
7. Verás la respuesta en **"Execution result"**

---

### 2. Ver Logs de CloudWatch

1. Dentro de cualquier Lambda, click en **"Monitor"**
2. Click en **"View logs in CloudWatch"**
3. Click en el último log stream
4. Verás cada ejecución de la función:

```
START RequestId: abc123
2026-01-06T19:02:23.477Z    INFO    Procesando evento SQS para: juan@...
END RequestId: abc123
REPORT Duration: 103.81 ms  Memory Used: 87 MB
```

**Interpretación:**
- `START`: Lambda comenzó a ejecutarse
- `INFO`: Tu código hizo un `console.log()` o `System.out.println()`
- `END`: Lambda terminó
- `REPORT`: Métricas de rendimiento

---

### 3. Ver Tabla DynamoDB

1. Ir a: https://console.aws.amazon.com/dynamodbv2
2. Región: **us-east-2**
3. Click en **"Tables"** (menú izquierdo)
4. Click en `pragma-users-serverless-table`
5. Click en **"Explore table items"**
6. Verás todos los usuarios creados

**Para agregar un usuario manualmente:**
1. Click en **"Create item"**
2. Llena los campos:
   - `id`: `test-123`
   - `name`: `Usuario de Prueba`
   - `email`: `test@example.com`
3. Click en **"Create item"**
4. Ahora puedes hacer `GET /users/test-123` desde Postman

**Para editar un usuario:**
1. Click en el usuario
2. Modifica los valores
3. Click en **"Save changes"**

**Para eliminar un usuario:**
1. Selecciona el checkbox del usuario
2. Click en **"Actions"** → **"Delete items"**

---

### 4. Ver Cola SQS

1. Ir a: https://console.aws.amazon.com/sqs
2. Región: **us-east-2**
3. Click en `pragma-users-serverless-queue`
4. Click en **"Send and receive messages"**

**Ver mensajes en la cola:**
1. Click en **"Poll for messages"**
2. Si hay mensajes, aparecerán aquí
3. Click en un mensaje para ver su contenido

**Enviar un mensaje manualmente:**
1. En la sección **"Message body"**, pega:
```json
{
  "id": "test-456",
  "name": "Prueba Manual",
  "email": "prueba@example.com"
}
```
2. Click en **"Send message"**
3. En unos segundos, la Lambda `sendEmailWorker` lo procesará
4. Revisa los logs de CloudWatch de esa Lambda para confirmar

---

### 5. Ver Tópico SNS

1. Ir a: https://console.aws.amazon.com/sns
2. Región: **us-east-2**
3. Click en **"Topics"** (menú izquierdo)
4. Click en `pragma-users-serverless-topic`

**Ver suscripciones:**
1. Click en la pestaña **"Subscriptions"**
2. Verás tu email: `brayan.barco@pragma.com.co`
3. Estado debe ser: **Confirmed** ✅

**Publicar un mensaje de prueba:**
1. Click en **"Publish message"**
2. **Subject**: `Prueba Manual`
3. **Message body**:
```
Hola, esto es una prueba manual desde AWS Console.
```
4. Click en **"Publish message"**
5. Revisa tu bandeja de entrada (puede llegar en 1-2 minutos)

---

### 6. Ver API Gateway

1. Ir a: https://console.aws.amazon.com/apigateway
2. Región: **us-east-2**
3. Click en el API (ID: `zqpikeeqa3`)
4. Click en **"Routes"** (menú izquierdo)
5. Verás todas las rutas:
   - `GET /users/{id}`
   - `POST /users`
   - `PUT /users/{id}`
   - `DELETE /users/{id}`

**Probar un endpoint desde la consola:**
1. Click en una ruta (ej: `GET /users/{id}`)
2. Click en **"Test"**
3. Llena los parámetros requeridos
4. Click en **"Test"**
5. Verás la respuesta completa

---

### 7. Ver Métricas y Monitoreo

#### Métricas de Lambda

1. Dentro de cualquier Lambda
2. Click en **"Monitor"**
3. Click en **"Metrics"**
4. Verás gráficas de:
   - **Invocations**: Cuántas veces se ejecutó
   - **Duration**: Tiempo promedio de ejecución
   - **Errors**: Errores ocurridos
   - **Throttles**: Peticiones rechazadas por límite

#### Métricas de API Gateway

1. En API Gateway, click en tu API
2. Click en **"Monitor"** (menú izquierdo)
3. Verás:
   - **Number of requests**: Total de peticiones
   - **Latency**: Tiempo de respuesta
   - **4XX errors**: Errores del cliente (ej: 404)
   - **5XX errors**: Errores del servidor

---

## 🎯 Ejercicios Prácticos

### Ejercicio 1: Crear y Verificar un Usuario

1. Crea un usuario desde Postman con tus datos reales
2. Ve a DynamoDB Console y verifica que apareció
3. Verifica en los logs de CloudWatch que la Lambda se ejecutó
4. Verifica que el mensaje llegó a SQS
5. Verifica en los logs de `sendEmailWorker` que procesó el mensaje
6. Revisa tu email para el mensaje de bienvenida

### Ejercicio 2: Simular un Error

1. En Postman, crea un usuario con email inválido: `{"name":"Test","email":123}`
2. Ve a CloudWatch Logs de la Lambda `createUser`
3. Verás el error en los logs
4. **Pregunta**: ¿Qué tipo de validación agregarías?

### Ejercicio 3: Medir el Cold Start

1. Espera 15 minutos sin hacer peticiones (las Lambdas se "apagan")
2. Haz una petición GET
3. Ve a CloudWatch Logs
4. Busca la línea `INIT_START` y `REPORT Duration`
5. **Observación**: El `Duration` será ~400-500ms (cold start)
6. Haz otra petición inmediatamente
7. Ahora el `Duration` será ~50-100ms (warm start)

---

## 📚 Glosario de Términos

| Término | Significado | Ejemplo Cotidiano |
|---------|-------------|-------------------|
| **Cold Start** | Primera ejecución de una Lambda (tarda más) | Encender un carro en invierno |
| **Warm Start** | Ejecuciones subsecuentes (más rápidas) | Carro ya encendido |
| **Event-Driven** | Código que se ejecuta en respuesta a eventos | Timbre de casa (suena cuando alguien toca) |
| **Serverless** | No administras servidores | Uber (no eres dueño del carro) |
| **IAM Role** | Permisos que tiene una Lambda | Llaves de tu casa |
| **Trigger** | Evento que dispara una Lambda | Alarma despertador |
| **Handler** | Función principal que se ejecuta | Método `main()` |

---

## ❓ Preguntas Frecuentes

### ¿Por qué mi primera petición es lenta?

**R:** Es el "cold start". AWS necesita:
1. Descargar tu código
2. Inicializar el runtime (Java/Node.js)
3. Ejecutar tu función

Después de la primera petición, la Lambda se mantiene "caliente" ~15 minutos.

---

### ¿Puedo ver el servidor donde corre mi Lambda?

**R:** NO. Ese es el punto de serverless. AWS maneja todo por ti. No tienes acceso SSH, no ves el sistema operativo, nada.

---

### ¿Cómo depuro mi código?

**R:** Usando CloudWatch Logs:
```java
// Java
System.out.println("DEBUG: User ID = " + userId);

// Node.js
console.log("DEBUG: User data =", user);
```

---

### ¿Puedo conectarme a una base de datos tradicional (MySQL)?

**R:** SÍ, pero:
- ❌ NO uses conexiones desde Lambda directamente (se agotan)
- ✅ USA RDS Proxy para manejar el pool de conexiones
- ✅ MEJOR: Usa DynamoDB (está diseñada para serverless)

---

### ¿Qué pasa si mi Lambda falla?

**R:**
- API Gateway: Devuelve error 500 al cliente
- SQS: Reintenta automáticamente 3 veces
- Después de 3 intentos: Mueve el mensaje a DLQ (Dead Letter Queue)

---

## 🎓 Próximos Pasos de Aprendizaje

1. **Día 1-2**: Familiarízate con AWS Console (explora cada servicio)
2. **Día 3-4**: Modifica el código Java para agregar validaciones
3. **Día 5-6**: Agrega un nuevo endpoint (ej: `GET /users` para listar todos)
4. **Día 7**: Implementa autenticación con AWS Cognito
5. **Día 8-10**: Agrega pruebas unitarias (JUnit para Java, Jest para Node)

---

**¡Felicidades!** 🎉 Ahora entiendes cómo funciona una arquitectura serverless completa.

**Autor**: Pragma  
**Fecha**: 2026-01-06  
**Versión**: 1.0

