@echo off
echo ============================================
echo   Informacion de la Infraestructura AWS
echo ============================================
echo.

echo [1] URL del API Gateway:
aws cloudformation describe-stacks --stack-name pragma-users-serverless-dev --region us-east-2 --query "Stacks[0].Outputs[?OutputKey=='HttpApiUrl'].OutputValue" --output text
echo.

echo [2] Lambdas Desplegadas:
aws lambda list-functions --region us-east-2 --query "Functions[?contains(FunctionName, 'pragma-users-serverless')].FunctionName" --output table
echo.

echo [3] Tabla DynamoDB:
aws dynamodb describe-table --table-name pragma-users-serverless-table --region us-east-2 --query "Table.{Nombre:TableName,Estado:TableStatus,Items:ItemCount}" --output table
echo.

echo [4] Cola SQS:
aws sqs get-queue-attributes --queue-url https://sqs.us-east-2.amazonaws.com/545809281156/pragma-users-serverless-queue --region us-east-2 --attribute-names ApproximateNumberOfMessages --query "Attributes.ApproximateNumberOfMessages"
echo  mensajes en cola
echo.

echo [5] Topico SNS:
aws sns list-subscriptions-by-topic --topic-arn arn:aws:sns:us-east-2:545809281156:pragma-users-serverless-topic --region us-east-2 --query "Subscriptions[0].{Protocolo:Protocol,Destinatario:Endpoint,Estado:SubscriptionArn}" --output table
echo.

echo ============================================
echo   Para probar la API, ejecuta:
echo   .\test-api.ps1
echo ============================================
pause

