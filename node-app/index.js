const { DynamoDBClient } = require("@aws-sdk/client-dynamodb");
const { DynamoDBDocumentClient, UpdateCommand, DeleteCommand } = require("@aws-sdk/lib-dynamodb");
const { SNSClient, PublishCommand } = require("@aws-sdk/client-sns");

const client = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(client);
const snsClient = new SNSClient({});
const TABLE_NAME = process.env.USERS_TABLE;
const SNS_TOPIC_ARN = process.env.SNS_TOPIC_ARN;

// PUT User
exports.updateUser = async (event) => {
  const id = event.pathParameters.id;
  const body = JSON.parse(event.body);

  await docClient.send(new UpdateCommand({
    TableName: TABLE_NAME,
    Key: { id },
    UpdateExpression: "set #n = :n, email = :e",
    ExpressionAttributeNames: { "#n": "name" },
    ExpressionAttributeValues: { ":n": body.name, ":e": body.email }
  }));

  return { statusCode: 200, body: JSON.stringify({ message: "Updated (NodeJS)" }) };
};

// DELETE User
exports.deleteUser = async (event) => {
  const id = event.pathParameters.id;
  await docClient.send(new DeleteCommand({ TableName: TABLE_NAME, Key: { id } }));
  return { statusCode: 200, body: JSON.stringify({ message: "Deleted (NodeJS)" }) };
};

// WORKER: SQS -> SNS (Enviar Correo)
exports.sendEmailWorker = async (event) => {
  for (const record of event.Records) {
    const user = JSON.parse(record.body);
    console.log("Procesando evento SQS para:", user.email);

    // Publicar en SNS (Simula envío de correo)
    await snsClient.send(new PublishCommand({
      TopicArn: SNS_TOPIC_ARN,
      Message: `Hola ${user.name}, tu cuenta con ID ${user.id} ha sido creada exitosamente.`,
      Subject: "Bienvenido a Pragma Users"
    }));
  }
};

