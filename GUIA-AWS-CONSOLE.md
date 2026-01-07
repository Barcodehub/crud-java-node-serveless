# 🖥️ GUÍA DE VERIFICACIÓN EN AWS CONSOLE

## 📋 Índice
1. [Acceso a AWS Console](#acceso-a-aws-console)
2. [Verificar Lambdas](#verificar-lambdas)
3. [Probar Lambdas Manualmente](#probar-lambdas-manualmente)
4. [Ver y Manipular DynamoDB](#ver-y-manipular-dynamodb)
5. [Monitorear SQS](#monitorear-sqs)
6. [Configurar SNS](#configurar-sns)
7. [Ver Logs en CloudWatch](#ver-logs-en-cloudwatch)
8. [Monitorear API Gateway](#monitorear-api-gateway)
9. [Ver Métricas y Costos](#ver-metricas-y-costos)

---

## 🌐 Acceso a AWS Console

### 1. Iniciar Sesión

1. Ve a: https://console.aws.amazon.com/
2. Ingresa tus credenciales
3. **IMPORTANTE**: Verifica la región en la esquina superior derecha
4. Debe decir: **Ohio (us-east-2)**
5. Si no, haz click y selecciona **US East (Ohio) us-east-2**

---

## ⚡ Verificar Lambdas

### Ver Todas las Funciones Lambda

1. En el buscador superior, escribe: `Lambda`
2. Click en **Lambda** (primer resultado)
3. Verás 5 funciones:

```
✅ pragma-users-serverless-dev-getUser
✅ pragma-users-serverless-dev-createUser
✅ pragma-users-serverless-dev-updateUser
✅ pragma-users-serverless-dev-deleteUser
✅ pragma-users-serverless-dev-sendEmailWorker
```

### Ver Detalles de una Lambda

1. Click en cualquier función (ej: `createUser`)
2. Verás:
   - **Runtime**: Java 11 o Node.js 18
   - **Handler**: Función principal
   - **Memory**: 1024 MB
   - **Timeout**: 6 segundos
   - **Environment variables**:
     - `USERS_TABLE`: pragma-users-serverless-table
     - `SQS_QUEUE_URL`: URL de la cola
     - `SNS_TOPIC_ARN`: ARN del tópico

### Ver el Código de la Lambda

#### Para Lambdas de Java:
1. Click en la función `getUser` o `createUser`
2. Scroll hacia abajo hasta **"Code source"**
3. Verás: `users-api-1.0-SNAPSHOT.jar`
4. **Nota**: No puedes ver el código Java desde la consola (está compilado)

#### Para Lambdas de Node.js:
1. Click en `updateUser`, `deleteUser` o `sendEmailWorker`
2. Scroll hasta **"Code source"**
3. Click en **"index.js"**
4. ¡Verás tu código JavaScript completo! 🎉
5. Puedes editarlo aquí mismo si quieres hacer cambios rápidos

---

## 🧪 Probar Lambdas Manualmente

### Probar getUser

1. Abre la Lambda `pragma-users-serverless-dev-getUser`
2. Click en la pestaña **"Test"**
3. Si es la primera vez, verás: **"Configure test event"**

#### Configurar Evento de Prueba

4. **Event name**: `TestGetUser`
5. **Template**: Busca y selecciona `apigateway-aws-proxy`
6. Verás un JSON grande. **BORRA TODO** y pega esto:

```json
{
  "pathParameters": {
    "id": "test-123"
  },
  "httpMethod": "GET",
  "headers": {
    "Content-Type": "application/json"
  },
  "body": null
}
```

7. Click en **"Save"**
8. Click en **"Test"**

#### Interpretar Resultados

**Si el usuario NO existe:**
```json
{
  "statusCode": 404,
  "body": "{\"message\":\"User not found\"}"
}
```

**Si el usuario existe:**
```json
{
  "statusCode": 200,
  "body": "{\"id\":\"test-123\",\"name\":\"Juan\",\"email\":\"juan@example.com\"}"
}
```

### Crear un Usuario de Prueba (desde DynamoDB primero)

1. Ve a DynamoDB (siguiente sección)
2. Crea un item con id: `test-123`
3. Regresa a la Lambda y ejecuta el test nuevamente
4. Ahora deberías ver status 200 con los datos

---

### Probar createUser

1. Abre la Lambda `pragma-users-serverless-dev-createUser`
2. Click en **"Test"**
3. **Event name**: `TestCreateUser`
4. Pega este JSON:

```json
{
  "httpMethod": "POST",
  "headers": {
    "Content-Type": "application/json"
  },
  "body": "{\"name\":\"Usuario de Prueba\",\"email\":\"prueba@pragma.com.co\"}"
}
```

5. Click en **"Test"**

#### Resultado Esperado

```json
{
  "statusCode": 201,
  "body": "{\"id\":\"819544cf-...\",\"message\":\"User created and queued (Java)\"}"
}
```

#### Verificar que Funcionó

1. Ve a DynamoDB → Verás el nuevo usuario creado
2. Ve a SQS → Verás 1 mensaje en la cola
3. Ve a CloudWatch Logs de `sendEmailWorker` → Verás que procesó el mensaje

---

## 💾 Ver y Manipular DynamoDB

### Ver Todos los Usuarios

1. En el buscador, escribe: `DynamoDB`
2. Click en **DynamoDB**
3. En el menú izquierdo, click en **"Tables"**
4. Click en `pragma-users-serverless-table`
5. Click en el botón **"Explore table items"**

#### Lo que Verás

Una tabla con tus usuarios:

| id | name | email |
|----|------|-------|
| 819544cf-... | Juan Perez | juan@pragma.com.co |
| abc123-... | Maria Garcia | maria@pragma.com.co |

---

### Crear un Usuario Manualmente

1. Estando en la tabla, click en **"Create item"**
2. Verás un formulario JSON
3. Completa así:

```json
{
  "id": {
    "S": "manual-001"
  },
  "name": {
    "S": "Usuario Manual"
  },
  "email": {
    "S": "manual@pragma.com.co"
  }
}
```

**Explicación**:
- `"S"` significa **String** (tipo de dato)
- `"N"` sería Number
- `"B"` sería Boolean

4. Click en **"Create item"**
5. Ahora puedes hacer: `GET /users/manual-001` desde Postman

---

### Editar un Usuario

1. En la lista de items, click en un usuario (click en su ID)
2. Verás el JSON completo del item
3. Click en **"Edit"**
4. Modifica los valores:

```json
{
  "id": {
    "S": "manual-001"
  },
  "name": {
    "S": "Usuario Modificado"  ← Cambió
  },
  "email": {
    "S": "nuevo-email@pragma.com.co"  ← Cambió
  }
}
```

5. Click en **"Save changes"**
6. Verifica desde Postman: `GET /users/manual-001`

---

### Eliminar un Usuario

1. Selecciona el checkbox del usuario a eliminar
2. Click en **"Actions"** (arriba a la derecha)
3. Click en **"Delete items"**
4. Confirma la eliminación
5. El usuario desaparece de la tabla

---

### Buscar un Usuario Específico

1. En **"Explore table items"**, verás un campo de búsqueda
2. Click en **"Scan or query items"**
3. Selecciona **"Query"**
4. Ingresa el ID exacto que buscas
5. Click en **"Run"**

---

## 📬 Monitorear SQS

### Ver la Cola de Mensajes

1. En el buscador, escribe: `SQS`
2. Click en **SQS**
3. Click en `pragma-users-serverless-queue`

### Ver Información de la Cola

Verás estas métricas:

- **Messages Available**: Mensajes esperando ser procesados
- **Messages in Flight**: Mensajes siendo procesados ahora
- **Messages Delayed**: Mensajes en espera

**Normalmente todas deberían estar en 0** (la Lambda Worker es muy rápida)

---

### Enviar un Mensaje Manual a la Cola

1. Click en **"Send and receive messages"**
2. En **"Message body"**, pega:

```json
{
  "id": "test-sqs-001",
  "name": "Prueba SQS Manual",
  "email": "prueba-sqs@pragma.com.co",
  "message": "Este mensaje fue enviado manualmente"
}
```

3. Click en **"Send message"**
4. Verás: **"Successfully sent message"**

#### ¿Qué Pasa Ahora?

1. En **~5-10 segundos**, la Lambda `sendEmailWorker` se disparará automáticamente
2. Ve a CloudWatch Logs de esa Lambda (siguiente sección)
3. Verás una línea: `"Procesando evento SQS para: prueba-sqs@pragma.com.co"`
4. ¡El correo se enviará via SNS! 📧

---

### Ver Mensajes en la Cola (Polling)

1. Click en **"Send and receive messages"**
2. Scroll hasta **"Receive messages"**
3. Click en **"Poll for messages"**
4. Si hay mensajes, aparecerán aquí
5. Click en un mensaje para ver su contenido completo

**Nota**: Normalmente la cola estará vacía porque el Worker procesa instantáneamente.

---

## 📧 Configurar SNS

### Ver el Tópico SNS

1. En el buscador, escribe: `SNS`
2. Click en **Simple Notification Service**
3. En el menú izquierdo, click en **"Topics"**
4. Click en `pragma-users-serverless-topic`

### Ver Suscripciones

1. Click en la pestaña **"Subscriptions"**
2. Verás tu email: `brayan.barco@pragma.com.co`
3. **Status** debe decir: **Confirmed** ✅

**Si dice "Pending confirmation":**
1. Revisa tu bandeja de entrada (o spam)
2. Busca email de: `AWS Notifications`
3. Click en **"Confirm subscription"**
4. Refresca la página en AWS Console

---

### Publicar un Mensaje de Prueba

1. En el tópico, click en **"Publish message"**
2. **Subject**: `Prueba Manual desde AWS Console`
3. **Message body**:

```
Hola,

Este es un mensaje de prueba enviado manualmente desde AWS Console.

Si recibes este email, significa que SNS está funcionando correctamente.

Saludos,
Tu API Serverless
```

4. Click en **"Publish message"**
5. Verás: **"Successfully published message"**
6. **Revisa tu email** (debería llegar en 1-2 minutos)

---

### Agregar una Nueva Suscripción

**Para recibir emails en otra dirección:**

1. En el tópico, click en **"Create subscription"**
2. **Protocol**: `Email`
3. **Endpoint**: `nuevo-email@pragma.com.co`
4. Click en **"Create subscription"**
5. La nueva persona recibirá un email de confirmación
6. Debe hacer click en **"Confirm subscription"**

---

## 📊 Ver Logs en CloudWatch

### Acceder a los Logs

1. Ve a cualquier Lambda
2. Click en la pestaña **"Monitor"**
3. Click en **"View logs in CloudWatch"**
4. Verás una lista de **Log streams** (uno por ejecución reciente)

### Ver un Log Stream

1. Click en el último log stream (el más reciente)
2. Verás líneas como estas:

```
START RequestId: abc123-def456
INIT_START Runtime Version: nodejs:18.v98
2026-01-06T19:02:23.477Z INFO Procesando evento SQS para: juan@pragma.com.co
END RequestId: abc123-def456
REPORT RequestId: abc123-def456  Duration: 103.81 ms  Memory Used: 87 MB
```

### Interpretar el Log

| Línea | Significado |
|-------|-------------|
| `START` | Lambda comenzó a ejecutarse |
| `INIT_START` | Primera ejecución (cold start) - solo aparece si la Lambda estaba "dormida" |
| `INFO` | Tu código hizo `console.log()` o `System.out.println()` |
| `ERROR` | Tu código lanzó una excepción |
| `END` | Lambda terminó exitosamente |
| `REPORT` | Métricas de rendimiento |

### Métricas en el REPORT

```
Duration: 103.81 ms         ← Tiempo de ejecución
Billed Duration: 104 ms     ← Tiempo facturado (redondeado)
Memory Size: 1024 MB        ← Memoria asignada
Max Memory Used: 87 MB      ← Memoria realmente usada
Init Duration: 425.12 ms    ← Tiempo de cold start (solo aparece la primera vez)
```

---

### Buscar en los Logs

1. En **CloudWatch Logs**, click en **"Search Log Group"**
2. Puedes buscar por:
   - Email: `juan@pragma.com.co`
   - ID de usuario: `819544cf-2d19`
   - Palabra clave: `ERROR`, `SUCCESS`, etc.

**Ejemplo**: Buscar todos los errores de la última hora:
```
filter @message like /ERROR/
| fields @timestamp, @message
| sort @timestamp desc
| limit 20
```

---

## 🌐 Monitorear API Gateway

### Ver tu API

1. En el buscador, escribe: `API Gateway`
2. Click en **API Gateway**
3. Verás tu API (nombre sin título con ID: `zqpikeeqa3`)
4. Click en ella

### Ver las Rutas (Endpoints)

1. En el menú izquierdo, click en **"Routes"**
2. Verás 4 rutas:

```
✅ GET    /users/{id}
✅ POST   /users
✅ PUT    /users/{id}
✅ DELETE /users/{id}
```

3. Click en cualquier ruta para ver sus detalles

### Ver qué Lambda se Ejecuta

1. Click en una ruta (ej: `GET /users/{id}`)
2. Verás una sección **"Integration"**
3. **Integration target**: `Lambda function`
4. **Lambda function**: `pragma-users-serverless-dev-getUser`

---

### Probar un Endpoint desde la Consola

**Esto NO funciona en HTTP APIs, solo en REST APIs**. Para probar, usa Postman o cURL.

---

### Ver Métricas del API Gateway

1. En el API, click en **"Monitor"** (menú izquierdo)
2. Verás gráficas de:

| Métrica | Descripción |
|---------|-------------|
| **Count** | Número total de peticiones |
| **Latency** | Tiempo promedio de respuesta |
| **4xx errors** | Errores del cliente (404, 400, etc.) |
| **5xx errors** | Errores del servidor |
| **Data processed** | Datos transferidos |

---

## 💰 Ver Métricas y Costos

### Métricas de una Lambda

1. Ve a cualquier Lambda
2. Click en **"Monitor"**
3. Click en **"Metrics"**

#### Gráficas Disponibles

1. **Invocations**: Cuántas veces se ejecutó
2. **Duration**: Tiempo promedio de ejecución
3. **Errors**: Errores ocurridos
4. **Throttles**: Peticiones rechazadas por límite de concurrencia
5. **Concurrent executions**: Ejecuciones simultáneas

---

### Ver Costos en Billing

1. En la esquina superior derecha, click en tu nombre
2. Click en **"Billing and Cost Management"**
3. En el menú izquierdo, click en **"Bills"**
4. Selecciona el mes actual
5. Expand **"Charges by service"**

#### Servicios que Verás

```
✅ AWS Lambda: $0.00 (dentro del Free Tier)
✅ Amazon DynamoDB: $0.00
✅ Amazon API Gateway: $0.00
✅ Amazon SQS: $0.00
✅ Amazon SNS: $0.00 (primeros 1,000 emails gratis)
```

---

### Configurar Alarmas de Costo

1. En **Billing**, click en **"Budgets"**
2. Click en **"Create budget"**
3. Selecciona **"Cost budget"**
4. **Budget amount**: `$10.00`
5. **Alert threshold**: `80%` (te avisará al llegar a $8)
6. **Email**: Tu correo
7. Click en **"Create budget"**

---

## 🔍 Monitoreo Avanzado

### Crear un Dashboard en CloudWatch

1. Ve a **CloudWatch**
2. En el menú izquierdo, click en **"Dashboards"**
3. Click en **"Create dashboard"**
4. **Dashboard name**: `Pragma-Users-Monitoring`
5. Agrega widgets:
   - **Line**: Invocations de todas las Lambdas
   - **Number**: Total de usuarios en DynamoDB
   - **Line**: Mensajes en SQS

---

### Configurar Alarmas

#### Alarma: Errores en Lambda

1. Ve a **CloudWatch** → **Alarms**
2. Click en **"Create alarm"**
3. **Select metric** → **Lambda** → **Across All Functions**
4. Selecciona **Errors**
5. **Threshold**: `Greater than 10` errores
6. **Period**: `5 minutes`
7. **Notification**: Enviar email si se dispara
8. Click en **"Create alarm"**

---

## 📋 Checklist de Verificación Completa

Usa este checklist después de cada despliegue:

### Lambdas
- [ ] 5 funciones Lambda desplegadas
- [ ] Todas tienen runtime correcto (Java 11 o Node.js 18)
- [ ] Variables de entorno configuradas
- [ ] Permisos IAM correctos

### DynamoDB
- [ ] Tabla `pragma-users-serverless-table` existe
- [ ] Puedes crear items manualmente
- [ ] Puedes leer/actualizar/eliminar items

### SQS
- [ ] Cola `pragma-users-serverless-queue` existe
- [ ] Puedes enviar mensajes manuales
- [ ] Worker Lambda procesa mensajes automáticamente

### SNS
- [ ] Tópico `pragma-users-serverless-topic` existe
- [ ] Tu email está suscrito y **confirmado**
- [ ] Puedes publicar mensajes de prueba
- [ ] Recibes emails correctamente

### API Gateway
- [ ] API HTTP existe con ID correcto
- [ ] 4 rutas configuradas
- [ ] Cada ruta apunta a la Lambda correcta

### CloudWatch
- [ ] Logs de cada Lambda son visibles
- [ ] Métricas se actualizan correctamente
- [ ] No hay errores persistentes

---

## 🎯 Ejercicios Prácticos

### Ejercicio 1: Flujo Completo Manual

1. Crea un usuario en DynamoDB (id: `ejercicio-001`)
2. Verifica desde API Gateway (GET request)
3. Envía un mensaje a SQS con ese usuario
4. Verifica los logs de `sendEmailWorker`
5. Confirma que recibiste el email

### Ejercicio 2: Simular un Error

1. Ve a la Lambda `createUser`
2. Modifica el código para lanzar una excepción
3. Ejecuta un test
4. Ve a CloudWatch Logs y encuentra el error
5. Revierte el cambio

### Ejercicio 3: Monitoreo en Tiempo Real

1. Abre CloudWatch Logs en una pestaña
2. Click en el último log stream de `createUser`
3. Activa **"Auto-refresh"** (arriba a la derecha)
4. En otra pestaña, ejecuta peticiones desde Postman
5. Observa los logs aparecer en tiempo real

---

## 🆘 Problemas Comunes

### No Veo Mis Lambdas

**Solución**: Verifica que estés en la región **us-east-2 (Ohio)**

### No Puedo Ver el Código Java

**Explicación**: El código Java está compilado en un JAR. Solo puedes verlo en tu editor local.

### Los Logs No Aparecen

**Solución**: 
1. Espera 30 segundos (hay un delay)
2. Refresca la página
3. Verifica que la Lambda se haya ejecutado

### SNS No Envía Emails

**Solución**:
1. Verifica que la suscripción esté **Confirmed**
2. Revisa tu carpeta de spam
3. Intenta con otro email

---

**¡Listo!** 🎉 Ahora sabes cómo verificar y monitorear toda tu infraestructura serverless desde AWS Console.

**Autor**: Pragma  
**Fecha**: 2026-01-06

