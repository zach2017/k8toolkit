package com.example.toolkit.home;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * Settings of the landing page (prefix {@code app.home} in application.yaml).
 *
 * @param webClientUrl      public address of java-web-client
 * @param apiUrl            public address of java-api-server
 * @param adminUrl          public address of java-admin
 * @param keycloakUrl       public address of Keycloak
 * @param realm             Keycloak realm of the demonstration
 * @param showGatewayUser   show the user name that a sign-in proxy at the gateway passes on
 * @param gatewayUserHeader request header that carries this user name
 */
@ConfigurationProperties(prefix = "app.home")
public record HomeProperties(
        String webClientUrl,
        String apiUrl,
        String adminUrl,
        String keycloakUrl,
        String realm,
        boolean showGatewayUser,
        String gatewayUserHeader) {

    /** Address of the page where a user manages the own Keycloak account. */
    public String accountUrl() {
        return keycloakUrl + "/realms/" + realm + "/account";
    }
}
