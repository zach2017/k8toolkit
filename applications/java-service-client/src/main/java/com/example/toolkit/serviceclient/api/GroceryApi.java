package com.example.toolkit.serviceclient.api;

import java.time.Duration;

import com.example.toolkit.serviceclient.security.TokenSource;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.oauth2.core.OAuth2AuthorizationException;
import org.springframework.stereotype.Component;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

/**
 * Calls java-api-server with the access token of this program.
 *
 * <p><b>Retries.</b> A call is repeated only when repeating can help and
 * cannot do harm: the API did not answer (connection refused, timeout) or
 * answered with a server error (5xx), and only for read requests. A 4xx
 * answer means "your request is wrong" - asking again changes nothing. One
 * exception: after a 401 the cached token is dropped and the call is tried
 * once more with a fresh token.</p>
 *
 * <p><b>Mutual TLS.</b> The address is plain {@code http://}. Inside the
 * service mesh the two sidecars encrypt the connection and prove each
 * workload's identity to the other (Istio mutual TLS); the application does
 * not handle certificates. Call {@code /call/identity} to see which mesh
 * identity the API saw.</p>
 */
@Component
public class GroceryApi {

    private static final Logger log = LoggerFactory.getLogger(GroceryApi.class);

    private final RestClient rest;
    private final TokenSource tokens;
    private final String baseUrl;
    private final int maxAttempts;
    private final Duration backoff;

    /** Connection and response timeouts come from spring.http.clients.* in application.yaml. */
    public GroceryApi(RestClient.Builder builder, TokenSource tokens,
            @Value("${app.api.base-url}") String baseUrl,
            @Value("${app.api.retry.max-attempts}") int maxAttempts,
            @Value("${app.api.retry.backoff}") Duration backoff) {
        this.rest = builder.baseUrl(baseUrl).build();
        this.tokens = tokens;
        this.baseUrl = baseUrl;
        this.maxAttempts = Math.max(1, Math.min(maxAttempts, 10));
        this.backoff = backoff;
    }

    /** GET a path of the API and report what happened. */
    public CallReport get(String path) {
        String target = "GET " + baseUrl + path;
        long started = System.nanoTime();
        int attempts = 0;
        int status = 0;
        String error = "no_attempt";
        String hint = null;
        boolean freshTokenTried = false;

        while (attempts < maxAttempts) {
            attempts++;
            try {
                String token = tokens.current().value();
                Object body = rest.get().uri(path)
                    .headers(headers -> headers.setBearerAuth(token))
                    .retrieve()
                    .body(Object.class);
                return new CallReport(true, target, 200, attempts, millisSince(started), body, null, null);
            }
            catch (OAuth2AuthorizationException exception) {
                // Keycloak refused to give a token. Repeating with the same secret cannot help.
                String code = exception.getError().getErrorCode();
                log.warn("Token request failed: {}", code);
                return new CallReport(false, target, 0, attempts, millisSince(started), null, "token_request_failed:" + code,
                        "Keycloak did not issue a token. Check that the Secret and Keycloak hold the same client secret (sync-keycloak-client-secret), that the "
                        + "client has 'service accounts' switched on, and that Keycloak is reachable (get-keycloak-status).");
            }
            catch (RestClientResponseException exception) {
                status = exception.getStatusCode().value();
                if (status == 401 && !freshTokenTried) {
                    // The API did not accept the token (expired early, keys rotated): fetch a new one, once.
                    freshTokenTried = true;
                    tokens.forget();
                    error = "unauthorized";
                    hint = "The API did not accept the token.";
                    continue;
                }
                if (status < 500) {
                    return new CallReport(false, target, status, attempts, millisSince(started), null, reason(status), advice(status));
                }
                error = "server_error";
                hint = "The API answered with a server error. Look at its logs (get-java-application-logs --name java-api-server).";
            }
            catch (ResourceAccessException exception) {
                status = 0;
                error = "no_answer";
                hint = "The API did not answer in time. Check that it is running (get-java-application-status --name "
                        + "java-api-server), the address " + baseUrl + ", and network or mesh policies (diagnose-service).";
            }
            if (attempts < maxAttempts && !pause(attempts)) {
                break;
            }
        }
        return new CallReport(false, target, status, attempts, millisSince(started), null, error, hint);
    }

    /** Waits a little longer after every failed attempt. Returns false when the thread was interrupted. */
    private boolean pause(int attempt) {
        try {
            Thread.sleep(backoff.multipliedBy(attempt));
            return true;
        }
        catch (InterruptedException exception) {
            Thread.currentThread().interrupt();
            return false;
        }
    }

    private static long millisSince(long startedNanos) {
        return (System.nanoTime() - startedNanos) / 1_000_000;
    }

    private static String reason(int status) {
        return switch (status) {
            case 401 -> "unauthorized";
            case 403 -> "forbidden";
            case 404 -> "not_found";
            default -> "client_error";
        };
    }

    private static String advice(int status) {
        return switch (status) {
            case 401 -> "The API refused even a fresh token. Compare issuer and audience (check-oidc-issuer, check-oidc-audience).";
            case 403 -> "The token is valid, but the service account lacks the role for this request. "
                    + "Roles of the service account are set in Keycloak (get-keycloak-client --client java-service-client).";
            case 404 -> "The API does not know this address.";
            default -> "The API rejected the request with status " + status + ".";
        };
    }
}
