package com.example.toolkit.apiserver.security;

import java.util.List;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtClaimNames;
import org.springframework.security.oauth2.jwt.JwtClaimValidator;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtValidators;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationConverter;
import org.springframework.security.web.SecurityFilterChain;

/**
 * Security rules of the API.
 *
 * <p>Every request is checked twice:</p>
 * <ol>
 *   <li><b>Is the token genuine?</b> {@link #jwtDecoder} checks the signature
 *       with Keycloak's public keys, the issuer, the audience and the
 *       expiration time.</li>
 *   <li><b>Does it allow this request?</b> {@link #securityFilterChain}
 *       compares the roles and scopes in the token with the rule of the
 *       address.</li>
 * </ol>
 * <p>The service mesh (Istio) can check tokens too, before a request even
 * reaches the pod. This application still checks them itself: two locks are
 * better than one, and the API stays safe when it runs without a mesh.</p>
 */
@Configuration
public class SecurityConfig {

    @Bean
    SecurityFilterChain securityFilterChain(HttpSecurity http, JwtAuthenticationConverter jwtAuthenticationConverter,
            JsonSecurityErrors errors) throws Exception {
        http
            .authorizeHttpRequests(requests -> requests
                // Health probes and metrics (management port, not routed from outside).
                .requestMatchers(HttpMethod.GET, "/actuator/health/**", "/actuator/info", "/actuator/prometheus").permitAll()
                // One public greeting, useful for connection tests.
                .requestMatchers(HttpMethod.GET, "/api/hello").permitAll()
                // Operation                                                       Needs
                .requestMatchers(HttpMethod.GET, "/api/profile").hasAuthority("SCOPE_profile")
                .requestMatchers(HttpMethod.GET, "/api/products", "/api/products/*", "/api/prices")
                    .hasAuthority(Permissions.PRODUCTS_READ)                    // user or viewer
                .requestMatchers(HttpMethod.GET, "/api/inventory")
                    .hasAuthority(Permissions.INVENTORY_READ)                   // user or developer
                .requestMatchers(HttpMethod.POST, "/api/products")
                    .hasAuthority(Permissions.PRODUCTS_WRITE)                   // developer
                .requestMatchers(HttpMethod.PUT, "/api/products/*")
                    .hasAuthority(Permissions.PRODUCTS_WRITE)                   // developer
                .requestMatchers(HttpMethod.DELETE, "/api/products/*")
                    .hasAuthority(Permissions.PRODUCTS_DELETE)                  // admin
                .requestMatchers(HttpMethod.GET, "/api/admin/**")
                    .hasAuthority(Permissions.ADMIN_READ)                       // admin
                .requestMatchers(HttpMethod.GET, "/api/security/identity").authenticated()
                // Anything not listed above does not exist for callers.
                .anyRequest().denyAll())
            .oauth2ResourceServer(oauth2 -> oauth2
                .jwt(jwt -> jwt.jwtAuthenticationConverter(jwtAuthenticationConverter))
                .authenticationEntryPoint(errors)
                .accessDeniedHandler(errors))
            .exceptionHandling(handling -> handling
                .authenticationEntryPoint(errors)
                .accessDeniedHandler(errors))
            // Tokens travel in the Authorization header of every request. There
            // is no session and no cookie, so there is nothing a forged form
            // (CSRF) could ride on.
            .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .csrf(csrf -> csrf.disable())
            .requestCache(cache -> cache.disable());
        return http.build();
    }

    /** Turns the roles and scopes of a token into Spring Security authorities. */
    @Bean
    JwtAuthenticationConverter jwtAuthenticationConverter(OidcProperties oidc) {
        JwtAuthenticationConverter converter = new JwtAuthenticationConverter();
        converter.setJwtGrantedAuthoritiesConverter(new KeycloakAuthoritiesConverter(oidc.audience()));
        return converter;
    }

    /**
     * Checks that a token is genuine. The signing keys are downloaded from
     * Keycloak when the first token arrives (and again when Keycloak rotates
     * them), so the application starts even while Keycloak is still starting.
     */
    @Bean
    JwtDecoder jwtDecoder(OidcProperties oidc) {
        NimbusJwtDecoder decoder = NimbusJwtDecoder.withJwkSetUri(oidc.resolvedJwkSetUri()).build();
        decoder.setJwtValidator(tokenValidator(oidc.issuerUri(), oidc.audience()));
        return decoder;
    }

    /**
     * The checks every token must pass after its signature was verified:
     * not expired and not used too early (60 seconds of clock difference are
     * tolerated), issued by our realm, and meant for this API.
     */
    static OAuth2TokenValidator<Jwt> tokenValidator(String issuer, String audience) {
        OAuth2TokenValidator<Jwt> timeAndIssuer = JwtValidators.createDefaultWithIssuer(issuer);
        OAuth2TokenValidator<Jwt> audienceCheck = new JwtClaimValidator<List<String>>(JwtClaimNames.AUD,
                audiences -> audiences != null && audiences.contains(audience));
        return new DelegatingOAuth2TokenValidator<>(List.of(timeAndIssuer, audienceCheck));
    }
}
