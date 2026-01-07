@echo off
echo ============================================
echo   Pragma Serverless Users API - Deployment
echo ============================================
echo.

echo [1/3] Construyendo aplicacion Java...
cd java-app
call gradlew.bat clean shadowJar
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Fallo la construccion de Java
    exit /b 1
)
cd ..

echo.
echo [2/3] Instalando dependencias de Node.js...
call npm install
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Fallo la instalacion de dependencias
    exit /b 1
)

echo.
echo [3/3] Desplegando en AWS con Serverless Framework...
call npx serverless deploy
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Fallo el despliegue
    exit /b 1
)

echo.
echo ============================================
echo   Despliegue completado exitosamente!
echo ============================================

