package com.example.toolkit.serviceclient.security;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * How this program signs in at Keycloak (prefix {@code app.oidc}).
 *
 * @param issuerUri         public address of the realm (the issuer in the tokens)
 * @param internalIssuerUri address of the same realm inside the cluster (may be empty)
 * @param clientId          the client registered in Keycloak
 * @param clientSecret      the client secret (from a Kubernetes Secret)
 * @param clientSecretFile  alternative: a file that holds the secret (a mounted Secret volume)
 * @param scopes            scopes to ask for; empty = the default scopes of the client
 */
@ConfigurationProperties(prefix = "app.oidc")
public record OidcProperties(String issuerUri, String internalIssuerUri, String clientId, String clientSecret,
        String clientSecretFile, List<String> scopes) {

    /** Address of the token endpoint as this pod reaches it. */
    public String tokenUri() {
        String base = (internalIssuerUri == null || internalIssuerUri.isBlank()) ? issuerUri : internalIssuerUri;
        return (base.endsWith("/") ? base.substring(0, base.length() - 1) : base) + "/protocol/openid-connect/token";
    }

    /**
     * The client secret. It is read from the file when one is configured (so
     * a rotated Secret volume is picked up at the next start), otherwise from
     * the environment. The application refuses to start without one.
     */
    public String resolvedClientSecret() {
        if (clientSecretFile != null && !clientSecretFile.isBlank()) {
            try {
                return Files.readString(Path.of(clientSecretFile)).strip();
            }
            catch (IOException exception) {
                throw new IllegalStateException("The client secret file " + clientSecretFile + " cannot be read.", exception);
            }
        }
        if (clientSecret == null || clientSecret.isBlank()) {
            throw new IllegalStateException("No client secret is configured. Set APP_OIDC_CLIENT_SECRET or "
                    + "APP_OIDC_CLIENT_SECRET_FILE. In Kubernetes the Helm chart reads it from the Secret "
                    + "java-service-client-oidc (create it with create-keycloak-client-secret --client java-service-client).");
        }
        return clientSecret;
    }

    /** Never print the secret, not even in a debug log. */
    @Override
    public String toString() {
        return "OidcProperties[issuerUri=" + issuerUri + ", internalIssuerUri=" + internalIssuerUri + ", clientId="
                + clientId + ", clientSecret=***, scopes=" + scopes + "]";
    }
}
