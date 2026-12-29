package com.example.toolkit.webclient.security;

import java.util.Collection;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.authority.mapping.GrantedAuthoritiesMapper;
import org.springframework.security.oauth2.client.oidc.web.logout.OidcClientInitiatedLogoutSuccessHandler;
import org.springframework.security.oauth2.client.registration.ClientRegistration;
import org.springframework.security.oauth2.client.registration.ClientRegistrationRepository;
import org.springframework.security.oauth2.client.registration.InMemoryClientRegistrationRepository;
import org.springframework.security.oauth2.core.AuthorizationGrantType;
import org.springframework.security.oauth2.core.ClientAuthenticationMethod;
import org.springframework.security.oauth2.core.oidc.user.OidcUserAuthority;

/**
 * The connection to Keycloak: OpenID Connect, Authorization Code flow with PKCE.
 *
 * <p>The flow in one breath: the application sends the browser to Keycloak,
 * the person signs in there (this application never sees the password),
 * Keycloak sends the browser back with a one-time code, and this pod swaps the
 * code for tokens in a direct call to Keycloak. PKCE ties the code to the
 * browser session that asked for it, so a stolen code is useless.</p>
 */
@Configuration
public class LoginConfig {

    /** Name of the registration; it is part of the redirect address (/login/oauth2/code/keycloak). */
    public static final String REGISTRATION_ID = "keycloak";

    /**
     * The endpoints are written out instead of being discovered at start, so
     * the application starts even while Keycloak is still starting. The paths
     * are Keycloak's standard paths below the realm.
     */
    @Bean
    ClientRegistrationRepository clientRegistrationRepository(OidcProperties oidc) {
        String browser = oidc.publicBase();
        String pod = oidc.internalBase();
        ClientRegistration keycloak = ClientRegistration.withRegistrationId(REGISTRATION_ID)
            .clientName("Keycloak")
            .clientId(oidc.clientId())
            .clientSecret(oidc.resolvedClientSecret())
            .clientAuthenticationMethod(ClientAuthenticationMethod.CLIENT_SECRET_BASIC)
            .authorizationGrantType(AuthorizationGrantType.AUTHORIZATION_CODE)
            // PKCE: always send a code challenge (S256).
            .clientSettings(ClientRegistration.ClientSettings.builder().requireProofKey(true).build())
            .redirectUri(oidc.resolvedRedirectUri())
            .scope(oidc.scopes())
            // Checked against the "iss" claim of the ID token.
            .issuerUri(browser)
            // Opened by the browser: public address.
            .authorizationUri(browser + "/protocol/openid-connect/auth")
            // Called by this pod: cluster-internal address.
            .tokenUri(pod + "/protocol/openid-connect/token")
            .jwkSetUri(pod + "/protocol/openid-connect/certs")
            .userNameAttributeName("preferred_username")
            // Where the browser is sent to end the Keycloak session at logout.
            .providerConfigurationMetadata(Map.of("end_session_endpoint", browser + "/protocol/openid-connect/logout"))
            .build();
        return new InMemoryClientRegistrationRepository(keycloak);
    }

    /**
     * Logout ends BOTH sessions: the one in this application and the single
     * sign-on session in Keycloak. Otherwise the next click on "Sign in" would
     * silently sign the same person in again.
     */
    @Bean
    OidcClientInitiatedLogoutSuccessHandler oidcLogoutSuccessHandler(ClientRegistrationRepository registrations) {
        OidcClientInitiatedLogoutSuccessHandler handler = new OidcClientInitiatedLogoutSuccessHandler(registrations);
        handler.setPostLogoutRedirectUri("{baseUrl}/");
        return handler;
    }

    /**
     * Adds {@code ROLE_<role>} for every realm role in the "roles" claim of
     * the ID token (the realm of this toolkit writes that claim).
     */
    @Bean
    GrantedAuthoritiesMapper userAuthoritiesMapper() {
        return authorities -> {
            Set<GrantedAuthority> mapped = new LinkedHashSet<>(authorities);
            for (GrantedAuthority authority : authorities) {
                if (authority instanceof OidcUserAuthority oidc) {
                    for (String role : strings(oidc.getIdToken().getClaims().get("roles"))) {
                        mapped.add(new SimpleGrantedAuthority("ROLE_" + role));
                    }
                }
            }
            return mapped;
        };
    }

    public static List<String> strings(Object value) {
        if (value instanceof Collection<?> items) {
            return items.stream().filter(String.class::isInstance).map(String.class::cast).toList();
        }
        return List.of();
    }
}
