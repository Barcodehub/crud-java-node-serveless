#!/bin/bash

# Script de despliegue con CloudFormation
# Uso: ./deploy-cloudformation.sh [stack-name] [environment]

set -e

STACK_NAME=${1:-pragma-users-cloudformation}
ENVIRONMENT=${2:-dev}
REGION="us-east-2"
EMAIL="brayan.barco@pragma.com.co"

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}============================================${NC}"
echo -e "${GREEN}  Pragma Users API - CloudFormation Deploy${NC}"
echo -e "${GREEN}============================================${NC}"
echo ""

# Paso 1: Compilar código Java
echo -e "${YELLOW}[1/5] Compilando código Java...${NC}"
cd ../java-app
./gradlew clean shadowJar
cd ../cloudformation

# Paso 2: Crear bucket S3 para código Lambda (si no existe)
BUCKET_NAME="${STACK_NAME}-lambda-code-${AWS::AccountId}"
echo -e "${YELLOW}[2/5] Verificando bucket S3: ${BUCKET_NAME}${NC}"

if aws s3 ls "s3://${BUCKET_NAME}" 2>&1 | grep -q 'NoSuchBucket'; then
    echo "Creando bucket S3..."
    aws s3 mb "s3://${BUCKET_NAME}" --region ${REGION}
else
    echo "Bucket ya existe"
fi

# Paso 3: Subir código a S3
echo -e "${YELLOW}[3/5] Subiendo código Lambda a S3...${NC}"

# Subir JAR de Java
aws s3 cp ../java-app/build/libs/users-api-1.0-SNAPSHOT.jar \
    "s3://${BUCKET_NAME}/java/users-api-1.0-SNAPSHOT.jar"

# Empaquetar y subir código Node.js
cd ../node-app
zip -r lambda.zip index.js node_modules
aws s3 cp lambda.zip "s3://${BUCKET_NAME}/node/lambda.zip"
rm lambda.zip
cd ../cloudformation

# Paso 4: Validar template CloudFormation
echo -e "${YELLOW}[4/5] Validando template CloudFormation...${NC}"
aws cloudformation validate-template \
    --template-body file://template.yaml \
    --region ${REGION}

# Paso 5: Desplegar stack
echo -e "${YELLOW}[5/5] Desplegando stack CloudFormation...${NC}"
aws cloudformation deploy \
    --template-file template.yaml \
    --stack-name ${STACK_NAME} \
    --parameter-overrides \
        Environment=${ENVIRONMENT} \
        NotificationEmail=${EMAIL} \
        LambdaCodeBucket=${BUCKET_NAME} \
        JavaLambdaS3Key="java/users-api-1.0-SNAPSHOT.jar" \
        NodeLambdaS3Key="node/lambda.zip" \
    --capabilities CAPABILITY_NAMED_IAM \
    --region ${REGION} \
    --no-fail-on-empty-changeset

# Obtener outputs
echo ""
echo -e "${GREEN}============================================${NC}"
echo -e "${GREEN}  Despliegue Completado${NC}"
echo -e "${GREEN}============================================${NC}"
echo ""

API_URL=$(aws cloudformation describe-stacks \
    --stack-name ${STACK_NAME} \
    --region ${REGION} \
    --query 'Stacks[0].Outputs[?OutputKey==`ApiUrl`].OutputValue' \
    --output text)

echo -e "${GREEN}API URL:${NC} ${API_URL}"
echo ""
echo -e "${YELLOW}Nota:${NC} Revisa tu email para confirmar la suscripción SNS"
echo ""

