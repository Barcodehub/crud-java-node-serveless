@echo off
setlocal enabledelayedexpansion

echo ============================================
echo  Configurando Gradle Wrapper
echo ============================================

cd java-app

REM Crear estructura de directorios
if not exist "gradle\wrapper" mkdir gradle\wrapper

REM Descargar archivos del wrapper usando PowerShell
echo Descargando Gradle Wrapper...

powershell -Command "Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/gradle/gradle/v8.5.0/gradlew.bat' -OutFile 'gradlew.bat'"
powershell -Command "Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/gradle/gradle/v8.5.0/gradlew' -OutFile 'gradlew'"
powershell -Command "Invoke-WebRequest -Uri 'https://services.gradle.org/distributions/gradle-8.5-bin.zip' -OutFile 'gradle\wrapper\gradle-wrapper.jar'"

REM Crear gradle-wrapper.properties
(
echo distributionBase=GRADLE_USER_HOME
echo distributionPath=wrapper/dists
echo distributionUrl=https\://services.gradle.org/distributions/gradle-8.5-bin.zip
echo zipStoreBase=GRADLE_USER_HOME
echo zipStorePath=wrapper/dists
) > gradle\wrapper\gradle-wrapper.properties

echo.
echo ============================================
echo  Compilando proyecto Java con Gradle
echo ============================================

call gradlew.bat clean build shadowJar

if %errorlevel% equ 0 (
    echo.
    echo ============================================
    echo  Compilacion exitosa!
    echo  JAR creado en: java-app\build\libs\
    echo ============================================
) else (
    echo.
    echo ============================================
    echo  Error en la compilacion
    echo ============================================
    exit /b 1
)

cd ..

