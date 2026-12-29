package com.example.toolkit.serviceclient.web;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import com.example.toolkit.serviceclient.api.CallReport;
import com.example.toolkit.serviceclient.api.GroceryApi;
import com.example.toolkit.serviceclient.security.TokenSource;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Read-only endpoints that make this program call the API and report how it
 * went. They exist so that the toolkit scripts (and you) can watch the client
 * credentials flow working. No endpoint returns a token.
 */
@RestController
public class ServiceController {

    private final GroceryApi api;
    private final TokenSource tokens;

    public ServiceController(GroceryApi api, TokenSource tokens) {
        this.api = api;
        this.tokens = tokens;
    }

    @GetMapping("/")
    public Map<String, Object> about() {
        Map<String, Object> answer = new LinkedHashMap<>();
        answer.put("application", "java-service-client");
        answer.put("what", "Signs in at Keycloak as a program (client credentials) and calls java-api-server.");
        answer.put("endpoints", List.of(
                "GET /call/hello      the public greeting of the API",
                "GET /call/products   needs the role service-reader - should work",
                "GET /call/identity   what the API reads from the token, and the mesh identity it saw",
                "GET /call/inventory  the service account has no right to this - should be refused with 403",
                "GET /token/status    is a token cached, and until when (never the token itself)"));
        return answer;
    }

    @GetMapping("/call/hello")
    public ResponseEntity<CallReport> hello() {
        return answer(api.get("/api/hello"));
    }

    @GetMapping("/call/products")
    public ResponseEntity<CallReport> products() {
        return answer(api.get("/api/products"));
    }

    @GetMapping("/call/identity")
    public ResponseEntity<CallReport> identity() {
        return answer(api.get("/api/security/identity"));
    }

    /** A controlled refusal: proves that the API really checks roles. */
    @GetMapping("/call/inventory")
    public ResponseEntity<CallReport> inventory() {
        return answer(api.get("/api/inventory"));
    }

    @GetMapping("/token/status")
    public TokenSource.Status tokenStatus() {
        return tokens.status();
    }

    /**
     * The report is the body in every case. The status tells a script quickly
     * what happened: 200 worked, 502 the API or Keycloak refused or failed,
     * 504 nobody answered.
     */
    private static ResponseEntity<CallReport> answer(CallReport report) {
        if (report.ok()) {
            return ResponseEntity.ok(report);
        }
        return ResponseEntity.status("no_answer".equals(report.error()) ? 504 : 502).body(report);
    }
}
