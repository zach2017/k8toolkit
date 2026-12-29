package com.example.toolkit.apiserver.security;

import java.util.Collection;
import java.util.Map;
import java.util.Set;
import java.util.TreeSet;

/**
 * The explicit table "which role may do what".
 *
 * <p>Nothing is inherited by magic. The administrator can do what a developer
 * can do because the row "admin" lists those permissions, not because of a
 * hidden rule. Read this table to know exactly who may do what.</p>
 *
 * <pre>
 * role            read products  read stock  write products  delete products  administration
 * viewer               yes
 * user                 yes           yes
 * developer            yes           yes          yes
 * admin                yes           yes          yes             yes              yes
 * service-reader       yes
 * service-writer       yes                        yes
 * </pre>
 */
public final class Permissions {

    public static final String PRODUCTS_READ = "PERM_products:read";
    public static final String INVENTORY_READ = "PERM_inventory:read";
    public static final String PRODUCTS_WRITE = "PERM_products:write";
    public static final String PRODUCTS_DELETE = "PERM_products:delete";
    public static final String ADMIN_READ = "PERM_admin:read";

    private static final Map<String, Set<String>> BY_ROLE = Map.of(
            "viewer", Set.of(PRODUCTS_READ),
            "user", Set.of(PRODUCTS_READ, INVENTORY_READ),
            "developer", Set.of(PRODUCTS_READ, INVENTORY_READ, PRODUCTS_WRITE),
            "admin", Set.of(PRODUCTS_READ, INVENTORY_READ, PRODUCTS_WRITE, PRODUCTS_DELETE, ADMIN_READ),
            "service-reader", Set.of(PRODUCTS_READ),
            "service-writer", Set.of(PRODUCTS_READ, PRODUCTS_WRITE));

    private Permissions() {
    }

    /** All permissions the given roles add up to. Unknown roles give nothing. */
    public static Set<String> forRoles(Collection<String> roles) {
        Set<String> permissions = new TreeSet<>();
        for (String role : roles) {
            permissions.addAll(BY_ROLE.getOrDefault(role, Set.of()));
        }
        return permissions;
    }
}
