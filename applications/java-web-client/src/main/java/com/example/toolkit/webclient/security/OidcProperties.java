package com.example.toolkit.webclient.security;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * How this application talks to Keycloak (prefix {@code app.oidc}).
 *
 * <p>Two addresses are needed because of where the callers stand. The
 * <b>browser</b> stands outside the cluster and uses the public address
 * (issuerUri). This <b>pod</b> stands inside and reaches Keycloak through its
 * cluster-internal Service (internalIssuerUri), which also works when the
 * public host name cannot be resolved inside the cluster.</p>
 *
 * @param issuerUri         issuer exactly as written in the tokens (public address of the realm)
 * @param internalIssuerUri address of the same realm inside the cluster (may be empty)
 * @param clientId          the client registered in Keycloak
 * @param clientSecret      the client secret (from a Kubernetes Secret, never from a file in Git)
 * @param clientSecretFile  alternative: a file that holds the secret
 * @param scopes            scopes to ask for
 * @param redirectUri       address Keycloak sends the browser back to after sign-in
 */
@ConfigurationProperties(prefix = "app.oidc")
public record OidcProperties(String issuerUri, String internalIssuerUri, String clientId, String clientSecret,
        String clientSecretFile, List<String> scopes, String redirectUri) {

    /** Realm address for the browser. */
    public String publicBase() {
        return stripSlash(issuerUri);
    }

    /** Realm address for calls made by this pod. */
    public String internalBase() {
        return (internalIssuerUri == null || internalIssuerUri.isBlank()) ? publicBase() : stripSlash(internalIssuerUri);
    }

    /**
     * Where Keycloak sends the browser back to. The default is built from the
     * address the browser used, so it follows the host name of the gateway.
     */
    public String resolvedRedirectUri() {
        return (redirectUri == null || redirectUri.isBlank()) ? "{baseUrl}/login/oauth2/code/{registrationId}" : redirectUri;
    }

    /** The client secret, from the file if one is configured. Stops the start when there is none. */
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
                    + "APP_OIDC_CLIENT_SECRET_FILE. In Kubernetes the Helm chart reads it from the Secret java-web-client-oidc "
                    + "(create it with create-keycloak-client-secret --client java-web-client).");
        }
        return clientSecret;
    }

    /** Never print the secret, not even in a debug log. */
    @Override
    public String toString() {
        return "OidcProperties[issuerUri=" + issuerUri + ", internalIssuerUri=" + internalIssuerUri + ", clientId="
                + clientId + ", clientSecret=***, scopes=" + scopes + "]";
    }

    private static String stripSlash(String value) {
        return value.endsWith("/") ? value.substring(0, value.length() - 1) : value;
    }
}
