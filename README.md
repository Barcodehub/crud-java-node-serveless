# 🚀 Pragma Users Serverless API

> **Arquitectura Serverless Event-Driven completa** con AWS Lambda, DynamoDB, SQS, SNS y API Gateway, orquestada con Serverless Framework.

[![AWS](https://img.shields.io/badge/AWS-Lambda-orange)](https://aws.amazon.com/lambda/)
[![Java](https://img.shields.io/badge/Java-11-blue)](https://www.oracle.com/java/)
[![Node.js](https://img.shields.io/badge/Node.js-18-green)](https://nodejs.org/)
[![Serverless](https://img.shields.io/badge/Serverless-Framework-red)](https://www.serverless.com/)

---

## 📚 Documentación Completa

### 📄 Documentos Disponibles

1. **[COMANDOS-UTILES.md](./COMANDOS-UTILES.md)** 🛠️ - Guía rápida de comandos y operaciones
2. **[COMPARACION-SERVERLESS-VS-CLOUDFORMATION.md](./COMPARACION-SERVERLESS-VS-CLOUDFORMATION.md)** 📊 - Comparación técnica detallada
3. **[cloudformation/README.md](./cloudformation/README.md)** 📘 - Guía completa de CloudFormation

---

### 🎯 Dos Opciones de Despliegue Equivalentes

Este proyecto implementa la **misma arquitectura serverless** de dos formas diferentes para que aprendas ambos enfoques:

#### 🟢 Opción 1: Serverless Framework (YA DESPLEGADO ✅)
- ✅ Más simple y conciso (~200 líneas)
- ✅ Gestión automática de recursos
- ✅ Plugins y ecosistema rico
- 📄 **Archivos**: `serverless.yml`, `deploy.bat`
- 🌐 **URL**: https://j2tfrqvvjd.execute-api.us-east-2.amazonaws.com
- 📊 **Stack**: pragma-users-serverless-dev

**Para redesplegar:**
```powershell
npx serverless deploy
```

#### 🔵 Opción 2: CloudFormation Puro (✅ DESPLEGADO)
- ✅ Control explícito de cada recurso (~700 líneas)
- ✅ 100% AWS nativo (sin dependencias externas)
- ✅ Ideal para entornos empresariales
- 📁 **Carpeta**: `cloudformation/`
- 📄 **Guía**: **[cloudformation/README.md](./cloudformation/README.md)**
- 📊 **Stack**: pragma-users-cloudformation
- 🌐 **URL**: https://7a10hy4un9.execute-api.us-east-2.amazonaws.com

**Para redesplegar:**
```powershell
cd cloudformation
powershell -ExecutionPolicy Bypass -File .\deploy.ps1
```

**📌 NOTA**: Ambos stacks pueden **coexistir sin problemas** ya que usan nombres diferentes. Serverless usa `pragma-users-serverless-dev` y CloudFormation usa `pragma-users-cloudformation`.

---

## 🏗️ Arquitectura

### Componentes AWS

| Componente | Descripción | Tecnología |
|------------|-------------|------------|
| **API Gateway** | Punto de entrada HTTP único | AWS HTTP API |
| **Lambda getUser** | Obtiene usuario por ID | Java 11 |
| **Lambda createUser** | Crea usuario + dispara eventos | Java 11 |
| **Lambda updateUser** | Actualiza datos de usuario | Node.js 18 |
| **Lambda deleteUser** | Elimina usuario | Node.js 18 |
| **Lambda sendEmailWorker** | Procesa cola y envía emails | Node.js 18 |
| **DynamoDB** | Base de datos NoSQL | Tabla: `pragma-users-serverless-table` |
| **SQS** | Cola de mensajes asíncrona | Cola: `pragma-users-serverless-queue` |
| **SNS** | Sistema de notificaciones | Tópico: `pragma-users-serverless-topic` |

### Flujo de Eventos

```
Cliente → API Gateway → Lambda createUser → DynamoDB (guarda)
                                    ↓
                                   SQS (encola mensaje)
                                    ↓
                         Lambda sendEmailWorker
                                    ↓
                         SNS → Email al usuario
```

---

## 📁 Estructura del Proyecto

```
lambda-users-api/
├── 📄 serverless.yml                    # IaC - Toda la infraestructura AWS
├── 📄 package.json                      # Dependencias Node.js
├── 📄 deploy.bat                        # Script de despliegue automático
├── 📄 test-api.ps1                      # Script de pruebas automatizadas
├── 📄 info.bat                          # Ver recursos AWS desplegados
├── 📄 ejemplos-curl.sh                  # Ejemplos de pruebas con cURL
│
├── 📘 README.md                         # Este archivo
├── 📗 GUIA-COMPLETA-PRINCIPIANTES.md   # Guía detallada para aprender
├── 📙 RESUMEN-COMPLETO.md              # Documentación técnica completa
├── 📕 DEPLOYMENT-SUCCESS.md            # Confirmación de despliegue
│
├── 📦 Pragma-Users-API.postman_collection.json  # Colección de Postman
│
├── 📂 java-app/                        # Aplicación Java
│   ├── build.gradle                    # Configuración Gradle
│   ├── gradlew.bat                     # Wrapper de Gradle (Windows)
│   └── src/main/java/com/pragma/handler/
│       └── UserHandler.java            # Handlers GET y POST
│
└── 📂 node-app/                        # Aplicación Node.js
    └── index.js                        # Handlers PUT, DELETE y Worker
```

---

## 🔧 Requisitos Previos

### Software Necesario

✅ **Node.js** (v18 o superior)
```bash
node --version  # Debe mostrar v18.x o superior
```

✅ **Java** (JDK 11 o superior)
```bash
java -version   # Debe mostrar versión 11+
```

✅ **AWS CLI** (configurado con credenciales)
```bash
aws --version
aws sts get-caller-identity  # Verifica credenciales
```

✅ **Gradle** (incluido en el proyecto via Gradle Wrapper)

---

## 🚀 Instalación y Despliegue

### Opción 1: Despliegue Automático (Recomendado)

```bash
# Ejecuta todo el proceso de una vez
.\deploy.bat
```

Este script hará:
1. ✅ Compilar el código Java con Gradle
2. ✅ Instalar dependencias de Node.js
3. ✅ Desplegar toda la infraestructura en AWS

---

### Opción 2: Despliegue Manual

#### Paso 1: Instalar Dependencias Node.js

```bash
npm install
```

#### Paso 2: Compilar Código Java

```bash
cd java-app
.\gradlew.bat clean shadowJar
cd ..
```

#### Paso 3: Desplegar en AWS

```bash
npx serverless deploy
```

**Tiempo estimado**: 3-5 minutos

---

## 🧪 Pruebas

### Opción 1: Script Automático de Pruebas

```powershell
.\test-api.ps1
```

Este script ejecutará:
- ✅ Crear usuario (POST)
- ✅ Obtener usuario (GET)
- ✅ Actualizar usuario (PUT)
- ✅ Verificar actualización
- ✅ Eliminar usuario (DELETE)
- ✅ Verificar eliminación (404)

---

### Opción 2: Postman

#### Importar Colección

1. Abre Postman
2. Click en **"Import"**
3. Selecciona el archivo: `Pragma-Users-API.postman_collection.json`
4. La colección incluye:
   - ✅ 7 peticiones pre-configuradas
   - ✅ Tests automatizados
   - ✅ Variables de entorno
   - ✅ Documentación en cada endpoint

#### Ejecutar Todas las Pruebas

1. Click derecho en la colección **"Pragma Users Serverless API"**
2. Selecciona **"Run collection"**
3. Click en **"Run Pragma Users..."**
4. Verás los resultados en tiempo real
---

### Opción 3: cURL / PowerShell

#### Crear Usuario
```bash
curl -X POST https://zqpikeeqa3.execute-api.us-east-2.amazonaws.com/users \
  -H "Content-Type: application/json" \
  -d '{"name":"Test User","email":"test@pragma.com.co"}'
```

**PowerShell:**
```powershell
$body = @{name="Test User"; email="test@pragma.com.co"} | ConvertTo-Json
Invoke-RestMethod -Uri "https://zqpikeeqa3.execute-api.us-east-2.amazonaws.com/users" `
  -Method POST -Body $body -ContentType "application/json"
```

#### Obtener Usuario
```bash
curl https://zqpikeeqa3.execute-api.us-east-2.amazonaws.com/users/{USER_ID}
```

**Más ejemplos**: Ver `ejemplos-curl.sh`

---

## 🖥️ Verificación Manual en AWS Console

### 1. Ver Lambdas Desplegadas

1. Ve a: https://console.aws.amazon.com/lambda
2. Región: **us-east-2 (Ohio)**
3. Verás 5 funciones Lambda desplegadas

### 2. Ver Datos en DynamoDB

1. Ve a: https://console.aws.amazon.com/dynamodbv2
2. Click en **"Tables"** → `pragma-users-serverless-table`
3. Click en **"Explore table items"**
4. Verás todos los usuarios creados

### 3. Ver Cola SQS

1. Ve a: https://console.aws.amazon.com/sqs
2. Click en `pragma-users-serverless-queue`
3. Click en **"Send and receive messages"** → **"Poll for messages"**

### 4. Ver Logs de CloudWatch

1. Ve a cualquier Lambda
2. Click en **"Monitor"** → **"View logs in CloudWatch"**
3. Verás cada ejecución con métricas detalladas

**📖 Guía Detallada**: Ver [GUIA-COMPLETA-PRINCIPIANTES.md](./GUIA-COMPLETA-PRINCIPIANTES.md#verificacion-manual-en-aws-console)

---

## 📡 Endpoints Disponibles

| Método | Ruta | Tecnología | Descripción |
|--------|------|------------|-------------|
| `POST` | `/users` | Java 11 | Crea usuario + envía a SQS |
| `GET` | `/users/{id}` | Java 11 | Obtiene usuario por ID |
| `PUT` | `/users/{id}` | Node.js 18 | Actualiza usuario |
| `DELETE` | `/users/{id}` | Node.js 18 | Elimina usuario |

**URL Base**: `https://zqpikeeqa3.execute-api.us-east-2.amazonaws.com`

---

## 🔒 Seguridad

### Principio de Least Privilege

Cada Lambda tiene **permisos IAM específicos**:

| Lambda | DynamoDB | SQS | SNS |
|--------|----------|-----|-----|
| getUser | ✅ GetItem | ❌ | ❌ |
| createUser | ✅ PutItem | ✅ SendMessage | ❌ |
| updateUser | ✅ UpdateItem | ❌ | ❌ |
| deleteUser | ✅ DeleteItem | ❌ | ❌ |
| sendEmailWorker | ❌ | ✅ Receive/Delete | ✅ Publish |

- ✅ DynamoDB es **privada** (sin acceso público)
- ✅ SQS solo accesible desde 2 Lambdas específicas
- ✅ SNS solo accesible desde 1 Lambda específica

---

## 🛠️ Comandos Útiles

### Ver Información de Recursos AWS
```bash
.\info.bat
```

### Ver Logs en Tiempo Real
```bash
npx serverless logs -f createUser --tail
```

### Escanear Todos los Usuarios en DynamoDB
```bash
aws dynamodb scan --table-name pragma-users-serverless-table --region us-east-2
```

### Ver Estado del Stack
```bash
aws cloudformation describe-stacks --stack-name pragma-users-serverless-dev --region us-east-2
```

### Eliminar Toda la Infraestructura
```bash
npx serverless remove
```

**⚠️ ADVERTENCIA**: Este comando eliminará TODOS los recursos AWS (DynamoDB, Lambdas, SQS, SNS, etc.)

---

## 💰 Costos Estimados

Con AWS Free Tier, el costo mensual es **$0.00** para uso moderado:

| Servicio | Free Tier | Costo por Exceso |
|----------|-----------|------------------|
| Lambda | 1M requests/mes | $0.20 por 1M adicionales |
| DynamoDB | 25 GB + 200M requests | $1.25/GB + $0.25/1M |
| API Gateway | 1M requests/mes | $1.00 por 1M adicionales |
| SQS | 1M requests/mes | $0.40 por 1M adicionales |
| SNS (email) | 1,000 emails/mes | $2.00 por 100k adicionales |

---

## 📈 Métricas de Rendimiento

- **Cold Start (Java)**: ~400-500ms
- **Warm Start (Java)**: ~100-150ms
- **Cold Start (Node.js)**: ~200-300ms
- **Warm Start (Node.js)**: ~50-100ms
- **Latency API Gateway**: <50ms

---

## 🎓 Aprender Más

### Recursos Incluidos

- 📗 **[Guía Completa para Principiantes](./GUIA-COMPLETA-PRINCIPIANTES.md)** - Aprende desde cero
  - Comparación Spring Boot vs Serverless
  - Explicación de cada componente AWS
  - Flujo de datos detallado
  - Ejercicios prácticos

- 📙 **[Resumen Completo](./RESUMEN-COMPLETO.md)** - Documentación técnica
  - Arquitectura completa
  - Validación de requisitos
  - Checklist de implementación

- 📕 **[Deployment Success](./DEPLOYMENT-SUCCESS.md)** - Estado del despliegue
  - URL del API
  - Resultados de pruebas
  - Comandos útiles

### Documentación Externa

- [AWS Lambda](https://docs.aws.amazon.com/lambda/)
- [Serverless Framework](https://www.serverless.com/framework/docs)
- [DynamoDB](https://docs.aws.amazon.com/dynamodb/)
- [AWS SDK para JavaScript v3](https://docs.aws.amazon.com/AWSJavaScriptSDK/v3/latest/)

---

## ❓ Troubleshooting

### Error: "Gradlew no reconocido"
```bash
cd java-app
gradle wrapper --gradle-version 8.5
```

### Error: "Access Denied" al desplegar
Verifica tus credenciales AWS:
```bash
aws sts get-caller-identity
```

### Error: Cold Start muy lento
Es normal en la primera petición. Las siguientes serán rápidas (~100ms).

### No recibo emails de SNS
1. Verifica tu bandeja de spam
2. Confirma la suscripción (debes recibir email de AWS primero)
3. Verifica en AWS Console: SNS → Topics → Subscriptions

---

## 🤝 Contribuir

1. Fork el proyecto
2. Crea una rama: `git checkout -b feature/nueva-funcionalidad`
3. Commit tus cambios: `git commit -m 'Agrega nueva funcionalidad'`
4. Push a la rama: `git push origin feature/nueva-funcionalidad`
5. Abre un Pull Request

---

## 📝 Licencia

Este proyecto es de uso educativo para Pragma.

---

## 👥 Autor

**Pragma - Brayan Barco**  
📧 Contacto: brayan.barco@pragma.com.co

---

## 🎯 Próximos Pasos

1. ✅ **Completado**: Infraestructura serverless básica
2. 🔜 **Siguiente**: Autenticación con AWS Cognito
3. 🔜 **Siguiente**: Validación de datos con JSON Schema
4. 🔜 **Siguiente**: Pruebas unitarias (JUnit + Jest)
5. 🔜 **Siguiente**: CI/CD con GitHub Actions

---

**¡Gracias por usar Pragma Users Serverless API!** 🚀

```

#### Paso 3: Desplegar en AWS
```

### 3. Configurar el email para notificaciones

Edita `serverless.yml` y cambia el endpoint del SNS Topic:

```yaml
Endpoint: "TU_EMAIL@ejemplo.com"
```

### 4. Desplegar en AWS

```bash
serverless deploy
```

Al finalizar, obtendrás la URL del API Gateway.

## 📡 Endpoints

```
GET    /users/{id}    - Obtener usuario (Java)
POST   /users         - Crear usuario (Java) -> Envía a SQS
PUT    /users/{id}    - Actualizar usuario (Node.js)
DELETE /users/{id}    - Eliminar usuario (Node.js)
```

## 🔐 Seguridad (Least Privilege)

Cada lambda tiene permisos específicos:

- **getUser**: Solo lectura DynamoDB
- **createUser**: Escritura DynamoDB + Envío SQS
- **updateUser**: Solo actualización DynamoDB
- **deleteUser**: Solo eliminación DynamoDB
- **sendEmailWorker**: Lectura SQS + Publicación SNS

## 🧪 Pruebas

### Crear usuario (POST)

```bash
curl -X POST https://TU_API_ID.execute-api.us-east-2.amazonaws.com/users \
  -H "Content-Type: application/json" \
  -d '{"name":"Juan Pérez","email":"juan@ejemplo.com"}'
```

### Obtener usuario (GET)

```bash
curl https://TU_API_ID.execute-api.us-east-2.amazonaws.com/users/{id}
```

### Actualizar usuario (PUT)

```bash
curl -X PUT https://TU_API_ID.execute-api.us-east-2.amazonaws.com/users/{id} \
  -H "Content-Type: application/json" \
  -d '{"name":"Juan Actualizado","email":"juan.nuevo@ejemplo.com"}'
```

### Eliminar usuario (DELETE)

```bash
curl -X DELETE https://TU_API_ID.execute-api.us-east-2.amazonaws.com/users/{id}
```

## 📧 Flujo de Notificaciones

1. Se hace POST a `/users` (Lambda Java)
2. Lambda guarda en DynamoDB
3. Lambda envía mensaje a SQS
4. SQS dispara Lambda Worker (Node.js)
5. Lambda Worker publica en SNS
6. SNS envía correo al email configurado

## 🗑️ Eliminar la infraestructura

```bash
serverless remove
```

## 📝 Notas

- La tabla DynamoDB usa facturación bajo demanda (PAY_PER_REQUEST)
- Los mensajes en SQS se procesan en lotes de 1
- Debes confirmar la suscripción de SNS en tu correo la primera vez

