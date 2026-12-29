package com.example.toolkit.serviceclient.security;

import java.time.Duration;
import java.time.Instant;
import java.util.Set;

import org.springframework.security.oauth2.client.OAuth2AuthorizeRequest;
import org.springframework.security.oauth2.client.OAuth2AuthorizedClient;
import org.springframework.security.oauth2.client.OAuth2AuthorizedClientManager;
import org.springframework.security.oauth2.client.OAuth2AuthorizedClientService;
import org.springframework.security.oauth2.core.OAuth2AccessToken;
import org.springframework.stereotype.Component;

/**
 * Hands out the current access token.
 *
 * <p><b>Caching:</b> the first call asks Keycloak; later calls get the same
 * token from memory. <b>Renewal:</b> when the token expires within a minute, a
 * new one is fetched automatically. The token value leaves this class only to
 * be put into an Authorization header; it is never logged or returned to a
 * caller.</p>
 */
@Component
public class TokenSource {

    /**
     * @param value     the token (handle with care)
     * @param expiresAt when it stops being valid
     * @param scopes    scopes Keycloak granted
     */
    public record Token(String value, Instant expiresAt, Set<String> scopes) {

        /** Never print the token. */
        @Override
        public String toString() {
            return "Token[value=***, expiresAt=" + expiresAt + ", scopes=" + scopes + "]";
        }
    }

    /**
     * What may be told about the cached token.
     *
     * @param cached      a token is in the cache
     * @param expiresAt   when it expires (null without a token)
     * @param secondsLeft seconds until then (0 without a token)
     * @param scopes      granted scopes
     */
    public record Status(boolean cached, String expiresAt, long secondsLeft, Set<String> scopes) {
    }

    private final OAuth2AuthorizedClientManager manager;
    private final OAuth2AuthorizedClientService clients;
    private final String principal;

    public TokenSource(OAuth2AuthorizedClientManager manager, OAuth2AuthorizedClientService clients, OidcProperties oidc) {
        this.manager = manager;
        this.clients = clients;
        // The "user" of a client-credentials token is the client itself.
        this.principal = oidc.clientId();
    }

    /** The cached token, or a new one. Throws OAuth2AuthorizationException when Keycloak refuses. */
    public Token current() {
        OAuth2AuthorizeRequest request = OAuth2AuthorizeRequest
            .withClientRegistrationId(ClientCredentialsConfig.REGISTRATION_ID)
            .principal(principal)
            .build();
        OAuth2AuthorizedClient client = manager.authorize(request);
        if (client == null) {
            throw new IllegalStateException("Keycloak returned no access token for client " + principal + ".");
        }
        OAuth2AccessToken token = client.getAccessToken();
        return new Token(token.getTokenValue(), token.getExpiresAt(), token.getScopes());
    }

    /** Drops the cached token, so that the next call fetches a new one (used after a 401 from the API). */
    public void forget() {
        clients.removeAuthorizedClient(ClientCredentialsConfig.REGISTRATION_ID, principal);
    }

    /** Facts about the cached token - without the token. Does not contact Keycloak. */
    public Status status() {
        OAuth2AuthorizedClient client = clients.loadAuthorizedClient(ClientCredentialsConfig.REGISTRATION_ID, principal);
        if (client == null || client.getAccessToken().getExpiresAt() == null) {
            return new Status(false, null, 0, Set.of());
        }
        Instant expiresAt = client.getAccessToken().getExpiresAt();
        long left = Math.max(0, Duration.between(Instant.now(), expiresAt).toSeconds());
        return new Status(true, expiresAt.toString(), left, client.getAccessToken().getScopes());
    }
}
