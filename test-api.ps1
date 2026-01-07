# Script de pruebas para la API de Usuarios Serverless
$API_URL = "https://zqpikeeqa3.execute-api.us-east-2.amazonaws.com"

Write-Host "===============================================" -ForegroundColor Cyan
Write-Host "  Probando API Serverless de Usuarios" -ForegroundColor Cyan
Write-Host "  URL: $API_URL" -ForegroundColor Cyan
Write-Host "===============================================" -ForegroundColor Cyan
Write-Host ""

# Test 1: Crear Usuario (POST)
Write-Host "[TEST 1] Creando usuario con Java Lambda..." -ForegroundColor Yellow
$body = @{
    name = "Juan Perez"
    email = "juan.perez@pragma.com.co"
} | ConvertTo-Json

try {
    $response = Invoke-RestMethod -Uri "$API_URL/users" -Method POST -Body $body -ContentType "application/json"
    Write-Host "[OK] Usuario creado exitosamente!" -ForegroundColor Green
    Write-Host "ID: $($response.id)" -ForegroundColor White
    Write-Host "Mensaje: $($response.message)" -ForegroundColor White
    $userId = $response.id
    Write-Host ""
} catch {
    Write-Host "[ERROR] Error al crear usuario: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
    exit 1
}

# Esperar un momento para que DynamoDB procese
Start-Sleep -Seconds 2

# Test 2: Obtener Usuario (GET)
Write-Host "[TEST 2] Obteniendo usuario con Java Lambda..." -ForegroundColor Yellow
try {
    $response = Invoke-RestMethod -Uri "$API_URL/users/$userId" -Method GET
    Write-Host "[OK] Usuario obtenido exitosamente!" -ForegroundColor Green
    Write-Host "Datos: $($response | ConvertTo-Json -Compress)" -ForegroundColor White
    Write-Host ""
} catch {
    Write-Host "[ERROR] Error al obtener usuario: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
}

# Test 3: Actualizar Usuario (PUT)
Write-Host "[TEST 3] Actualizando usuario con Node.js Lambda..." -ForegroundColor Yellow
$updateBody = @{
    name = "Juan Carlos Perez"
    email = "juanc.perez@pragma.com.co"
} | ConvertTo-Json

try {
    $response = Invoke-RestMethod -Uri "$API_URL/users/$userId" -Method PUT -Body $updateBody -ContentType "application/json"
    Write-Host "[OK] Usuario actualizado exitosamente!" -ForegroundColor Green
    Write-Host "Mensaje: $($response.message)" -ForegroundColor White
    Write-Host ""
} catch {
    Write-Host "[ERROR] Error al actualizar usuario: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
}

# Esperar un momento
Start-Sleep -Seconds 1

# Test 4: Verificar actualización
Write-Host "[TEST 4] Verificando actualizacion..." -ForegroundColor Yellow
try {
    $response = Invoke-RestMethod -Uri "$API_URL/users/$userId" -Method GET
    Write-Host "[OK] Usuario actualizado verificado!" -ForegroundColor Green
    Write-Host "Nombre actual: $($response.name)" -ForegroundColor White
    Write-Host "Email actual: $($response.email)" -ForegroundColor White
    Write-Host ""
} catch {
    Write-Host "[ERROR] Error al verificar usuario: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
}

# Test 5: Eliminar Usuario (DELETE)
Write-Host "[TEST 5] Eliminando usuario con Node.js Lambda..." -ForegroundColor Yellow
try {
    $response = Invoke-RestMethod -Uri "$API_URL/users/$userId" -Method DELETE
    Write-Host "[OK] Usuario eliminado exitosamente!" -ForegroundColor Green
    Write-Host "Mensaje: $($response.message)" -ForegroundColor White
    Write-Host ""
} catch {
    Write-Host "[ERROR] Error al eliminar usuario: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
}

# Test 6: Verificar eliminación
Write-Host "[TEST 6] Verificando eliminacion..." -ForegroundColor Yellow
try {
    $response = Invoke-RestMethod -Uri "$API_URL/users/$userId" -Method GET
    Write-Host "[ERROR] Error: El usuario aun existe!" -ForegroundColor Red
    Write-Host ""
} catch {
    if ($_.Exception.Response.StatusCode -eq 404) {
        Write-Host "[OK] Usuario eliminado correctamente (404 Not Found)" -ForegroundColor Green
    } else {
        Write-Host "[WARN] Respuesta inesperada: $($_.Exception.Message)" -ForegroundColor Yellow
    }
    Write-Host ""
}

Write-Host "===============================================" -ForegroundColor Cyan
Write-Host "  Pruebas completadas!" -ForegroundColor Cyan
Write-Host "===============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "NOTA: Verifica tu bandeja de entrada en brayan.barco@pragma.com.co" -ForegroundColor Yellow
Write-Host "Deberias recibir un email de notificacion via SNS." -ForegroundColor Yellow

