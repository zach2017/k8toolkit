package com.example.toolkit.admin.api;

import java.util.Map;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.stereotype.Component;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

/**
 * Calls the administrator endpoints of java-api-server with the access token
 * of the signed-in administrator. The API checks the role again.
 */
@Component
public class ApiClient {

    /**
     * @param ok      the call worked
     * @param data    the answer of the API (empty when the call failed)
     * @param message explanation when the call failed
     */
    public record Answer(boolean ok, Map<String, Object> data, String message) {
    }

    private static final ParameterizedTypeReference<Map<String, Object>> JSON_OBJECT = new ParameterizedTypeReference<>() {
    };

    private final RestClient rest;

    public ApiClient(RestClient.Builder builder, @Value("${app.api.base-url}") String baseUrl) {
        this.rest = builder.baseUrl(baseUrl).build();
    }

    /** GET /api/admin/status - needs the role admin. */
    public Answer adminStatus(String accessToken) {
        return get("/api/admin/status", accessToken);
    }

    /** GET /api/security/identity - what the API reads from the token. */
    public Answer identity(String accessToken) {
        return get("/api/security/identity", accessToken);
    }

    private Answer get(String path, String accessToken) {
        try {
            Map<String, Object> body = rest.get().uri(path)
                .headers(headers -> headers.setBearerAuth(accessToken))
                .retrieve()
                .body(JSON_OBJECT);
            return new Answer(true, body == null ? Map.of() : body, null);
        }
        catch (RestClientResponseException exception) {
            int status = exception.getStatusCode().value();
            String text = switch (status) {
                case 401 -> "The API did not accept the access token (401). Sign out and sign in again.";
                case 403 -> "The API refused the request (403): the token does not carry the role admin.";
                default -> "The API answered with status " + status + ".";
            };
            return new Answer(false, Map.of(), text);
        }
        catch (ResourceAccessException exception) {
            return new Answer(false, Map.of(), "The API did not answer. Check that java-api-server is running.");
        }
    }
}
