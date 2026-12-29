package com.example.toolkit.webclient.api;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import java.util.function.Supplier;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

/**
 * Calls java-api-server on behalf of the signed-in user.
 *
 * <p>Every call carries the user's access token in the Authorization header.
 * The API reads the roles from that token and decides. This class never
 * decides who may do what; it only reports what the API answered.</p>
 */
@Component
public class ApiClient {

    private static final ParameterizedTypeReference<List<Product>> PRODUCT_LIST = new ParameterizedTypeReference<>() {
    };

    private final RestClient rest;

    /** Connection and read timeouts come from spring.http.clients.* in application.yaml. */
    public ApiClient(RestClient.Builder builder, @Value("${app.api.base-url}") String baseUrl) {
        this.rest = builder.baseUrl(baseUrl).build();
    }

    public ApiResult<List<Product>> products(String accessToken) {
        return call(200, () -> rest.get().uri("/api/products")
            .headers(headers -> headers.setBearerAuth(accessToken))
            .retrieve()
            .body(PRODUCT_LIST));
    }

    public ApiResult<Product> create(String accessToken, String name, BigDecimal price, int quantity) {
        return call(201, () -> rest.post().uri("/api/products")
            .headers(headers -> headers.setBearerAuth(accessToken))
            .contentType(MediaType.APPLICATION_JSON)
            .body(Map.of("name", name, "price", price, "quantity", quantity))
            .retrieve()
            .body(Product.class));
    }

    public ApiResult<Void> delete(String accessToken, long id) {
        return call(204, () -> {
            rest.delete().uri("/api/products/{id}", id)
                .headers(headers -> headers.setBearerAuth(accessToken))
                .retrieve()
                .toBodilessEntity();
            return null;
        });
    }

    private static <T> ApiResult<T> call(int expectedStatus, Supplier<T> request) {
        try {
            return ApiResult.success(expectedStatus, request.get());
        }
        catch (RestClientResponseException exception) {
            int status = exception.getStatusCode().value();
            return ApiResult.failure(status, explain(status));
        }
        catch (ResourceAccessException exception) {
            // No answer at all: wrong address, the API is down, or a timeout.
            return ApiResult.failure(0, "The API did not answer. Check that java-api-server is running "
                    + "(get-java-application-status --name java-api-server).");
        }
    }

    static String explain(int status) {
        return switch (status) {
            case 400 -> "The API did not accept the values (400). Check the name, the price and the quantity.";
            case 401 -> "The API did not accept the access token (401). Sign out and sign in again.";
            case 403 -> "The API refused the request (403): your roles do not allow it.";
            case 404 -> "The API does not know this product (404). It may have been deleted already.";
            case 503 -> "The API is not available right now (503). Try again in a moment.";
            default -> "The API answered with status " + status + ".";
        };
    }
}
