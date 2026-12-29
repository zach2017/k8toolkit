package com.example.toolkit.apiserver.security;

import java.util.Collection;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

import org.springframework.core.convert.converter.Converter;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.Jwt;

/**
 * Reads roles and scopes from a Keycloak access token.
 *
 * <p>Keycloak writes roles in up to three places. All are read:</p>
 * <ul>
 *   <li>{@code roles} - the flat list added by the realm of this toolkit</li>
 *   <li>{@code realm_access.roles} - Keycloak's standard place for realm roles</li>
 *   <li>{@code resource_access.<this API>.roles} - roles that belong to this API only</li>
 * </ul>
 * <p>Result: {@code ROLE_<role>} for every role, {@code PERM_<permission>} for
 * everything those roles allow (see {@link Permissions}) and
 * {@code SCOPE_<scope>} for every scope.</p>
 */
public class KeycloakAuthoritiesConverter implements Converter<Jwt, Collection<GrantedAuthority>> {

    private final String apiClientId;

    public KeycloakAuthoritiesConverter(String apiClientId) {
        this.apiClientId = apiClientId;
    }

    @Override
    public Collection<GrantedAuthority> convert(Jwt jwt) {
        Set<String> roles = rolesOf(jwt);
        Set<GrantedAuthority> authorities = new LinkedHashSet<>();
        for (String role : roles) {
            authorities.add(new SimpleGrantedAuthority("ROLE_" + role));
        }
        for (String permission : Permissions.forRoles(roles)) {
            authorities.add(new SimpleGrantedAuthority(permission));
        }
        String scope = jwt.getClaimAsString("scope");
        if (scope != null) {
            for (String item : scope.split(" ")) {
                if (!item.isBlank()) {
                    authorities.add(new SimpleGrantedAuthority("SCOPE_" + item));
                }
            }
        }
        return authorities;
    }

    /** Role names without any prefix, in the order they were found. */
    public Set<String> rolesOf(Jwt jwt) {
        Set<String> roles = new LinkedHashSet<>();
        roles.addAll(strings(jwt.getClaims().get("roles")));
        if (jwt.getClaims().get("realm_access") instanceof Map<?, ?> realmAccess) {
            roles.addAll(strings(realmAccess.get("roles")));
        }
        if (jwt.getClaims().get("resource_access") instanceof Map<?, ?> clients
                && clients.get(apiClientId) instanceof Map<?, ?> own) {
            roles.addAll(strings(own.get("roles")));
        }
        return roles;
    }

    private static List<String> strings(Object value) {
        if (value instanceof Collection<?> items) {
            return items.stream().filter(String.class::isInstance).map(String.class::cast).toList();
        }
        return List.of();
    }
}
