package com.example.toolkit.webclient.web;

import java.util.List;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.oauth2.core.oidc.user.OidcUser;
import org.springframework.web.bind.annotation.ControllerAdvice;
import org.springframework.web.bind.annotation.ModelAttribute;

/** Gives every page the facts the menu needs: who is signed in and which roles they have. */
@ControllerAdvice
public class UiAdvice {

    /**
     * @param signedIn       somebody is signed in
     * @param username       the Keycloak user name
     * @param roles          realm roles, without prefix
     * @param canRead        may see the products menu
     * @param canWrite       may add products
     * @param canDelete      may delete products
     * @param admin          has the role admin
     * @param sessionSeconds length of the session in seconds (0 when not signed in)
     * @param homeUrl        address of the public landing page
     * @param adminUrl       address of the administration application
     */
    public record Ui(boolean signedIn, String username, List<String> roles, boolean canRead, boolean canWrite,
            boolean canDelete, boolean admin, int sessionSeconds, String homeUrl, String adminUrl) {
    }

    private final String homeUrl;
    private final String adminUrl;

    public UiAdvice(@Value("${app.links.home-url}") String homeUrl, @Value("${app.links.admin-url}") String adminUrl) {
        this.homeUrl = homeUrl;
        this.adminUrl = adminUrl;
    }

    @ModelAttribute("ui")
    public Ui ui(Authentication authentication, HttpServletRequest request) {
        if (authentication == null || !authentication.isAuthenticated()) {
            return new Ui(false, null, List.of(), false, false, false, false, 0, homeUrl, adminUrl);
        }
        List<String> roles = authentication.getAuthorities().stream()
            .map(GrantedAuthority::getAuthority)
            .filter(authority -> authority.startsWith("ROLE_"))
            .map(authority -> authority.substring("ROLE_".length()))
            .sorted()
            .toList();
        String username = authentication.getName();
        if (authentication.getPrincipal() instanceof OidcUser user && user.getPreferredUsername() != null) {
            username = user.getPreferredUsername();
        }
        boolean admin = roles.contains("admin");
        boolean developer = roles.contains("developer");
        boolean reader = roles.contains("user") || roles.contains("viewer");
        // Do not create a session just to look at it.
        HttpSession session = request.getSession(false);
        int seconds = session == null ? 0 : session.getMaxInactiveInterval();
        return new Ui(true, username, roles, reader || developer || admin, developer || admin, admin, admin,
                seconds, homeUrl, adminUrl);
    }
}
