package com.example.toolkit.apiserver.security;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * Where the access tokens come from (prefix {@code app.oidc}).
 *
 * @param issuerUri         the issuer exactly as written in the tokens (the public Keycloak address)
 * @param internalIssuerUri address the pod uses to reach the same realm inside the cluster (may be empty)
 * @param jwkSetUri         address of the signing keys; empty = Keycloak's standard path below the realm
 * @param audience          value the "aud" claim of a token must contain
 */
@ConfigurationProperties(prefix = "app.oidc")
public record OidcProperties(String issuerUri, String internalIssuerUri, String jwkSetUri, String audience) {

    /** Address the signing keys are downloaded from. */
    public String resolvedJwkSetUri() {
        if (jwkSetUri != null && !jwkSetUri.isBlank()) {
            return jwkSetUri;
        }
        String base = (internalIssuerUri != null && !internalIssuerUri.isBlank()) ? internalIssuerUri : issuerUri;
        return stripSlash(base) + "/protocol/openid-connect/certs";
    }

    private static String stripSlash(String value) {
        return value.endsWith("/") ? value.substring(0, value.length() - 1) : value;
    }
}
