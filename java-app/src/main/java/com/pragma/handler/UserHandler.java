package com.pragma.handler;

import com.amazonaws.services.dynamodbv2.AmazonDynamoDB;
import com.amazonaws.services.dynamodbv2.AmazonDynamoDBClientBuilder;
import com.amazonaws.services.dynamodbv2.document.DynamoDB;
import com.amazonaws.services.dynamodbv2.document.Item;
import com.amazonaws.services.dynamodbv2.document.Table;
import com.amazonaws.services.lambda.runtime.Context;
import com.amazonaws.services.lambda.runtime.events.APIGatewayProxyRequestEvent;
import com.amazonaws.services.lambda.runtime.events.APIGatewayProxyResponseEvent;
import com.amazonaws.services.sqs.AmazonSQS;
import com.amazonaws.services.sqs.AmazonSQSClientBuilder;
import com.amazonaws.services.sqs.model.SendMessageRequest;
import com.google.gson.Gson;
import java.util.HashMap;
import java.util.Map;
import java.util.UUID;

public class UserHandler {

    private final AmazonDynamoDB client = AmazonDynamoDBClientBuilder.standard().build();
    private final DynamoDB dynamoDB = new DynamoDB(client);
    private final AmazonSQS sqs = AmazonSQSClientBuilder.defaultClient();
    private final String tableName = System.getenv("USERS_TABLE");
    private final String queueUrl = System.getenv("SQS_QUEUE_URL");
    private final Gson gson = new Gson();

    // GET User (Lectura DynamoDB)
    public APIGatewayProxyResponseEvent getUser(APIGatewayProxyRequestEvent request, Context context) {
        String id = request.getPathParameters().get("id");
        Table table = dynamoDB.getTable(tableName);
        Item item = table.getItem("id", id);

        if (item == null) return createResponse(404, "{\"message\":\"User not found\"}");
        return createResponse(200, item.toJSON());
    }

    // POST User (Escritura DynamoDB + Envio SQS)
    public APIGatewayProxyResponseEvent createUser(APIGatewayProxyRequestEvent request, Context context) {
        Map<String, Object> body = gson.fromJson(request.getBody(), Map.class);
        String id = UUID.randomUUID().toString();
        String name = (String) body.get("name");
        String email = (String) body.get("email");

        // 1. Guardar en DynamoDB
        Table table = dynamoDB.getTable(tableName);
        Item item = new Item()
            .withPrimaryKey("id", id)
            .withString("name", name)
            .withString("email", email);
        table.putItem(item);

        // 2. Enviar mensaje a SQS
        Map<String, Object> messageData = new HashMap<>();
        messageData.put("id", id);
        messageData.put("name", name);
        messageData.put("email", email);
        messageData.put("message", "Bienvenido a la plataforma");

        String messageBody = gson.toJson(messageData);
        sqs.sendMessage(new SendMessageRequest(queueUrl, messageBody));

        Map<String, Object> response = new HashMap<>();
        response.put("id", id);
        response.put("message", "User created and queued (Java)");

        return createResponse(201, gson.toJson(response));
    }

    private APIGatewayProxyResponseEvent createResponse(int statusCode, String body) {
        APIGatewayProxyResponseEvent response = new APIGatewayProxyResponseEvent();
        response.setStatusCode(statusCode);
        response.setBody(body);
        return response;
    }
}

