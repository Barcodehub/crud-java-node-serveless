# Script de despliegue CloudFormation con PowerShell
# Uso: .\deploy.ps1

param(
    [string]$StackName = "pragma-users-cloudformation",
    [string]$Environment = "dev",
    [string]$Region = "us-east-2",
    [string]$Email = "brayan.barco@pragma.com.co"
)

$ErrorActionPreference = "Stop"

Write-Host "============================================" -ForegroundColor Green
Write-Host "  Pragma Users API - CloudFormation Deploy" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
Write-Host ""

# Paso 1: Compilar código Java
Write-Host "[1/6] Compilando codigo Java..." -ForegroundColor Yellow
Push-Location ..\java-app
& .\gradlew.bat clean shadowJar
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Fallo la compilacion de Java" -ForegroundColor Red
    exit 1
}
Pop-Location

# Paso 2: Obtener Account ID
Write-Host "[2/6] Obteniendo Account ID de AWS..." -ForegroundColor Yellow
$AccountId = aws sts get-caller-identity --query Account --output text
$BucketName = "$StackName-lambda-code-$AccountId"
Write-Host "Bucket S3: $BucketName"

# Paso 3: Crear bucket S3 (si no existe)
Write-Host "[3/6] Verificando bucket S3..." -ForegroundColor Yellow
$bucketExists = aws s3 ls "s3://$BucketName" 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "Creando bucket S3..."
    aws s3 mb "s3://$BucketName" --region $Region
} else {
    Write-Host "Bucket ya existe"
}

# Paso 4: Subir código a S3
Write-Host "[4/6] Subiendo codigo Lambda a S3..." -ForegroundColor Yellow

# Subir JAR de Java
aws s3 cp ..\java-app\build\libs\users-api-1.0-SNAPSHOT.jar "s3://$BucketName/java/users-api-1.0-SNAPSHOT.jar"

# Empaquetar y subir código Node.js
Write-Host "Empaquetando codigo Node.js..."
Push-Location ..\node-app

# Copiar node_modules si no existen
if (-not (Test-Path "node_modules")) {
    Write-Host "Copiando node_modules..."
    Copy-Item -Path "..\node_modules" -Destination "." -Recurse -Force
}

if (Test-Path "lambda.zip") {
    Remove-Item "lambda.zip" -Force
}

Compress-Archive -Path index.js,node_modules -DestinationPath lambda.zip -Force
aws s3 cp lambda.zip "s3://$BucketName/node/lambda.zip"
Remove-Item lambda.zip -Force

# Limpiar node_modules copiados
if (Test-Path "node_modules") {
    Remove-Item -Path "node_modules" -Recurse -Force
}

Pop-Location

# Paso 5: Subir template a S3 (para evitar problemas de encoding)
Write-Host "[5/6] Subiendo template CloudFormation a S3..." -ForegroundColor Yellow
aws s3 cp template.yaml "s3://$BucketName/cloudformation/template.yaml"

# Paso 6: Desplegar stack usando URL de S3
Write-Host "[6/6] Desplegando stack CloudFormation..." -ForegroundColor Yellow

# Usar URL de S3 para el template
$templateUrl = "https://$BucketName.s3.$Region.amazonaws.com/cloudformation/template.yaml"

# Verificar si el stack ya existe
$stackExists = $false
try {
    $stackStatus = aws cloudformation describe-stacks --stack-name $StackName --region $Region --query 'Stacks[0].StackStatus' --output text 2>$null
    if ($LASTEXITCODE -eq 0) {
        $stackExists = $true
        Write-Host "Stack existe con estado: $stackStatus" -ForegroundColor Cyan
    }
} catch {
    $stackExists = $false
}

if ($stackExists) {
    # Actualizar stack existente
    Write-Host "Actualizando stack existente..." -ForegroundColor Cyan
    aws cloudformation update-stack `
        --stack-name $StackName `
        --template-url $templateUrl `
        --parameters `
            ParameterKey=Environment,ParameterValue=$Environment `
            ParameterKey=NotificationEmail,ParameterValue=$Email `
            ParameterKey=LambdaCodeBucket,ParameterValue=$BucketName `
            ParameterKey=JavaLambdaS3Key,ParameterValue=java/users-api-1.0-SNAPSHOT.jar `
            ParameterKey=NodeLambdaS3Key,ParameterValue=node/lambda.zip `
        --capabilities CAPABILITY_NAMED_IAM `
        --region $Region

    if ($LASTEXITCODE -eq 0) {
        Write-Host "Esperando a que el stack se actualice..." -ForegroundColor Cyan
        aws cloudformation wait stack-update-complete --stack-name $StackName --region $Region
    } else {
        $errorMsg = $Error[0].Exception.Message
        if ($errorMsg -like "*No updates are to be performed*") {
            Write-Host "No hay cambios que aplicar al stack" -ForegroundColor Yellow
        } else {
            Write-Host "ERROR: Fallo la actualizacion del stack" -ForegroundColor Red
            exit 1
        }
    }
} else {
    # Crear nuevo stack
    Write-Host "Creando nuevo stack..." -ForegroundColor Cyan
    aws cloudformation create-stack `
        --stack-name $StackName `
        --template-url $templateUrl `
        --parameters `
            ParameterKey=Environment,ParameterValue=$Environment `
            ParameterKey=NotificationEmail,ParameterValue=$Email `
            ParameterKey=LambdaCodeBucket,ParameterValue=$BucketName `
            ParameterKey=JavaLambdaS3Key,ParameterValue=java/users-api-1.0-SNAPSHOT.jar `
            ParameterKey=NodeLambdaS3Key,ParameterValue=node/lambda.zip `
        --capabilities CAPABILITY_NAMED_IAM `
        --region $Region

    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR: Fallo la creacion del stack" -ForegroundColor Red
        exit 1
    }

    Write-Host "Esperando a que el stack se cree..." -ForegroundColor Cyan
    aws cloudformation wait stack-create-complete --stack-name $StackName --region $Region

    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR: El stack no se completo correctamente" -ForegroundColor Red
        Write-Host "Revisa los eventos en AWS Console para mas detalles" -ForegroundColor Yellow
        exit 1
    }
}

# Obtener outputs
Write-Host ""
Write-Host "============================================" -ForegroundColor Green
Write-Host "  Despliegue Completado" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
Write-Host ""

$ApiUrl = aws cloudformation describe-stacks `
    --stack-name $StackName `
    --region $Region `
    --query 'Stacks[0].Outputs[?OutputKey==`ApiUrl`].OutputValue' `
    --output text

Write-Host "API URL: $ApiUrl" -ForegroundColor Green
Write-Host ""
Write-Host "Nota: Revisa tu email para confirmar la suscripcion SNS" -ForegroundColor Yellow
Write-Host ""

