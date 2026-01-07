# Ejemplos de pruebas con cURL para la API Serverless

API_URL="https://zqpikeeqa3.execute-api.us-east-2.amazonaws.com"

## 1. Crear Usuario (POST) - Java Lambda
curl -X POST $API_URL/users \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Maria Garcia",
    "email": "maria.garcia@pragma.com.co"
  }'

# Respuesta esperada:
# {"id":"uuid-generado","message":"User created and queued (Java)"}

## 2. Obtener Usuario (GET) - Java Lambda
# Reemplaza {USER_ID} con el ID obtenido en el paso anterior
curl -X GET $API_URL/users/{USER_ID}

# Respuesta esperada:
# {"id":"uuid","name":"Maria Garcia","email":"maria.garcia@pragma.com.co"}

## 3. Actualizar Usuario (PUT) - Node.js Lambda
curl -X PUT $API_URL/users/{USER_ID} \
  -H "Content-Type: application/json" \
  -d '{
    "name": "Maria Isabel Garcia",
    "email": "maria.isabel@pragma.com.co"
  }'

# Respuesta esperada:
# {"message":"Updated (NodeJS)"}

## 4. Eliminar Usuario (DELETE) - Node.js Lambda
curl -X DELETE $API_URL/users/{USER_ID}

# Respuesta esperada:
# {"message":"Deleted (NodeJS)"}

## 5. Verificar eliminación (debe retornar 404)
curl -X GET $API_URL/users/{USER_ID}

# Respuesta esperada:
# {"message":"User not found"}

## PRUEBA COMPLETA (Ejecuta este script completo)

echo "=== Creando usuario ==="
RESPONSE=$(curl -s -X POST $API_URL/users \
  -H "Content-Type: application/json" \
  -d '{"name":"Test User","email":"test@pragma.com.co"}')

echo $RESPONSE

USER_ID=$(echo $RESPONSE | jq -r '.id')
echo "Usuario creado con ID: $USER_ID"

sleep 2

echo "=== Obteniendo usuario ==="
curl -s -X GET $API_URL/users/$USER_ID | jq

sleep 1

echo "=== Actualizando usuario ==="
curl -s -X PUT $API_URL/users/$USER_ID \
  -H "Content-Type: application/json" \
  -d '{"name":"Test User Updated","email":"test.updated@pragma.com.co"}' | jq

sleep 1

echo "=== Verificando actualización ==="
curl -s -X GET $API_URL/users/$USER_ID | jq

sleep 1

echo "=== Eliminando usuario ==="
curl -s -X DELETE $API_URL/users/$USER_ID | jq

echo "=== Verificando eliminación (debe retornar 404) ==="
curl -s -X GET $API_URL/users/$USER_ID

echo ""
echo "Pruebas completadas!"

