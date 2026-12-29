package com.example.toolkit.apiserver.security;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.Instant;
import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.Test;

import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;
import org.springframework.security.oauth2.jwt.Jwt;

/**
 * The checks a token must pass after its signature was verified: issuer,
 * audience and time. And how roles are read from a Keycloak token.
 */
class TokenValidationTests {

    private static final String ISSUER = "https://keycloak.demo.local/realms/demorealm";
    private static final String AUDIENCE = "java-api-server";

    private final OAuth2TokenValidator<Jwt> validator = SecurityConfig.tokenValidator(ISSUER, AUDIENCE);

    private static Jwt.Builder token() {
        Instant now = Instant.now();
        return Jwt.withTokenValue("test-token")
            .header("alg", "RS256")
            .issuer(ISSUER)
            .audience(List.of(AUDIENCE, "account"))
            .subject("user-1")
            .issuedAt(now.minusSeconds(30))
            .expiresAt(now.plusSeconds(300));
    }

    @Test
    void aTokenFromOurRealmForThisApiIsAccepted() {
        assertThat(validator.validate(token().build()).hasErrors()).isFalse();
    }

    @Test
    void aTokenFromAnotherIssuerIsRefused() {
        Jwt other = token().issuer("https://evil.example/realms/demorealm").build();
        assertThat(validator.validate(other).hasErrors()).isTrue();
    }

    @Test
    void aTokenForAnotherApiIsRefused() {
        Jwt other = token().audience(List.of("another-api")).build();
        assertThat(validator.validate(other).hasErrors()).isTrue();
    }

    @Test
    void aTokenWithoutAudienceIsRefused() {
        Jwt none = token().claims(claims -> claims.remove("aud")).build();
        assertThat(validator.validate(none).hasErrors()).isTrue();
    }

    @Test
    void anExpiredTokenIsRefused() {
        Instant now = Instant.now();
        Jwt expired = token().issuedAt(now.minusSeconds(900)).expiresAt(now.minusSeconds(600)).build();
        assertThat(validator.validate(expired).hasErrors()).isTrue();
    }

    @Test
    void rolesAreReadFromAllThreePlaces() {
        Jwt jwt = token()
            .claim("roles", List.of("user"))
            .claim("realm_access", Map.of("roles", List.of("developer")))
            .claim("resource_access", Map.of(AUDIENCE, Map.of("roles", List.of("orders-read")),
                    "another-api", Map.of("roles", List.of("admin"))))
            .claim("scope", "openid profile")
            .build();
        List<String> authorities = new KeycloakAuthoritiesConverter(AUDIENCE).convert(jwt).stream()
            .map(GrantedAuthority::getAuthority).toList();
        assertThat(authorities).contains("ROLE_user", "ROLE_developer", "ROLE_orders-read",
                Permissions.PRODUCTS_READ, Permissions.INVENTORY_READ, Permissions.PRODUCTS_WRITE,
                "SCOPE_openid", "SCOPE_profile");
        // A role of ANOTHER API must not count here.
        assertThat(authorities).doesNotContain("ROLE_admin", Permissions.PRODUCTS_DELETE, Permissions.ADMIN_READ);
    }

    @Test
    void theAdministratorGetsTheLowerPermissionsFromTheExplicitTable() {
        assertThat(Permissions.forRoles(List.of("admin"))).containsExactlyInAnyOrder(Permissions.PRODUCTS_READ,
                Permissions.INVENTORY_READ, Permissions.PRODUCTS_WRITE, Permissions.PRODUCTS_DELETE, Permissions.ADMIN_READ);
        assertThat(Permissions.forRoles(List.of("viewer"))).containsExactly(Permissions.PRODUCTS_READ);
        assertThat(Permissions.forRoles(List.of("unknown-role"))).isEmpty();
    }
}
