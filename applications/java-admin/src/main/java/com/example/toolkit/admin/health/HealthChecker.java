package com.example.toolkit.admin.health;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.stereotype.Component;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.RestClientResponseException;

/**
 * Asks the applications of the demonstration how they are.
 *
 * <p>Each application answers on its management port at
 * {@code /actuator/health} with {@code {"status":"UP"}}. The list of
 * addresses is set by the operator (app.admin.health-targets); a user of the
 * page cannot make this application call any other address.</p>
 */
@Component
public class HealthChecker {

    /**
     * @param name   application
     * @param url    address that was asked
     * @param status UP, DOWN or NO ANSWER
     * @param up     true when the status is UP
     */
    public record HealthLine(String name, String url, String status, boolean up) {
    }

    private static final ParameterizedTypeReference<Map<String, Object>> JSON_OBJECT = new ParameterizedTypeReference<>() {
    };

    private final RestClient rest;
    private final List<String[]> targets = new ArrayList<>();

    /** The targets are written as "name=address,name=address". */
    public HealthChecker(RestClient.Builder builder, @Value("${app.admin.health-targets:}") String configured) {
        this.rest = builder.build();
        for (String entry : configured.split(",")) {
            int equals = entry.indexOf('=');
            if (equals > 0 && equals < entry.length() - 1) {
                targets.add(new String[] {entry.substring(0, equals).strip(), entry.substring(equals + 1).strip()});
            }
        }
    }

    public List<HealthLine> check() {
        List<HealthLine> lines = new ArrayList<>();
        for (String[] target : targets) {
            lines.add(checkOne(target[0], target[1]));
        }
        return lines;
    }

    private HealthLine checkOne(String name, String url) {
        try {
            Map<String, Object> body = rest.get().uri(url).retrieve().body(JSON_OBJECT);
            String status = body == null ? "UNKNOWN" : String.valueOf(body.get("status"));
            return new HealthLine(name, url, status, "UP".equals(status));
        }
        catch (RestClientResponseException exception) {
            // The health endpoint answers 503 when the application is not healthy.
            return new HealthLine(name, url, "DOWN (HTTP " + exception.getStatusCode().value() + ")", false);
        }
        catch (ResourceAccessException exception) {
            return new HealthLine(name, url, "NO ANSWER", false);
        }
        catch (RestClientException exception) {
            return new HealthLine(name, url, "UNREADABLE ANSWER", false);
        }
    }
}
