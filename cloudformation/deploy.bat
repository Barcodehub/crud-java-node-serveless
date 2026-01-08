@echo off
REM Script de despliegue con CloudFormation para Windows
REM Uso: deploy.bat [stack-name] [environment]

setlocal enabledelayedexpansion

set STACK_NAME=%1
if "%STACK_NAME%"=="" set STACK_NAME=pragma-users-cloudformation

set ENVIRONMENT=%2
if "%ENVIRONMENT%"=="" set ENVIRONMENT=dev

set REGION=us-east-2
set EMAIL=brayan.barco@pragma.com.co

echo ============================================
echo   Pragma Users API - CloudFormation Deploy
echo ============================================
echo.

REM Paso 1: Compilar código Java
echo [1/6] Compilando codigo Java...
cd ..\java-app
call gradlew.bat clean shadowJar
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Fallo la compilacion de Java
    exit /b 1
)
cd ..\cloudformation

REM Paso 2: Obtener Account ID
echo [2/6] Obteniendo Account ID de AWS...
for /f "delims=" %%i in ('aws sts get-caller-identity --query Account --output text') do set ACCOUNT_ID=%%i
set BUCKET_NAME=%STACK_NAME%-lambda-code-%ACCOUNT_ID%
echo Bucket S3: %BUCKET_NAME%

REM Paso 3: Crear bucket S3 (si no existe)
echo [3/6] Verificando bucket S3...
aws s3 ls s3://%BUCKET_NAME% >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo Creando bucket S3...
    aws s3 mb s3://%BUCKET_NAME% --region %REGION%
) else (
    echo Bucket ya existe
)

REM Paso 4: Subir código a S3
echo [4/6] Subiendo codigo Lambda a S3...

REM Subir JAR de Java
aws s3 cp ..\java-app\build\libs\users-api-1.0-SNAPSHOT.jar s3://%BUCKET_NAME%/java/users-api-1.0-SNAPSHOT.jar

REM Empaquetar y subir código Node.js
echo Empaquetando codigo Node.js...
cd ..\node-app

REM Copiar node_modules de la raíz si no existen
if not exist node_modules (
    echo Copiando node_modules...
    xcopy /E /I /Y ..\node_modules node_modules
)

if exist lambda.zip del lambda.zip
powershell -command "Compress-Archive -Path index.js,node_modules -DestinationPath lambda.zip -Force"
aws s3 cp lambda.zip s3://%BUCKET_NAME%/node/lambda.zip
del lambda.zip

REM Limpiar node_modules copiados
if exist node_modules (
    rmdir /S /Q node_modules
)

cd ..\cloudformation

REM Paso 5: Validar template CloudFormation
echo [5/6] Validando template CloudFormation...
set TEMPLATE_PATH=%CD%\template.yaml
aws cloudformation validate-template --template-body file://%TEMPLATE_PATH% --region %REGION% >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo ADVERTENCIA: No se pudo validar el template, pero continuaremos con el despliegue
) else (
    echo Template valido
)

REM Paso 6: Subir template a S3 (para evitar problemas de encoding)
echo [6/6] Desplegando stack CloudFormation...
echo Subiendo template a S3...
aws s3 cp template.yaml s3://%BUCKET_NAME%/cloudformation/template.yaml

REM Desplegar usando la URL de S3
echo Desplegando stack desde S3...
aws cloudformation deploy ^
    --template-file s3://%BUCKET_NAME%/cloudformation/template.yaml ^
    --stack-name %STACK_NAME% ^
    --parameter-overrides ^
        Environment=%ENVIRONMENT% ^
        NotificationEmail=%EMAIL% ^
        LambdaCodeBucket=%BUCKET_NAME% ^
        JavaLambdaS3Key=java/users-api-1.0-SNAPSHOT.jar ^
        NodeLambdaS3Key=node/lambda.zip ^
    --capabilities CAPABILITY_NAMED_IAM ^
    --region %REGION% ^
    --no-fail-on-empty-changeset

if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Fallo el despliegue de CloudFormation
    echo Intentando con archivo local...
    powershell -Command "aws cloudformation deploy --template-file template.yaml --stack-name %STACK_NAME% --parameter-overrides Environment=%ENVIRONMENT% NotificationEmail=%EMAIL% LambdaCodeBucket=%BUCKET_NAME% JavaLambdaS3Key=java/users-api-1.0-SNAPSHOT.jar NodeLambdaS3Key=node/lambda.zip --capabilities CAPABILITY_NAMED_IAM --region %REGION% --no-fail-on-empty-changeset"

    if !ERRORLEVEL! NEQ 0 (
        echo ERROR: Fallo el despliegue de CloudFormation
        exit /b 1
    )
)

REM Obtener outputs
echo.
echo ============================================
echo   Despliegue Completado
echo ============================================
echo.

for /f "delims=" %%i in ('aws cloudformation describe-stacks --stack-name %STACK_NAME% --region %REGION% --query "Stacks[0].Outputs[?OutputKey=='ApiUrl'].OutputValue" --output text') do set API_URL=%%i

echo API URL: %API_URL%
echo.
echo NOTA: Revisa tu email para confirmar la suscripcion SNS
echo.

endlocal

