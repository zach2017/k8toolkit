package com.example.toolkit.admin.web;

import java.util.List;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.oauth2.core.oidc.user.OidcUser;
import org.springframework.web.bind.annotation.ControllerAdvice;
import org.springframework.web.bind.annotation.ModelAttribute;

/** Gives every page the facts the top bar needs. */
@ControllerAdvice
public class UiAdvice {

    /**
     * @param signedIn       somebody is signed in
     * @param username       the Keycloak user name
     * @param roles          realm roles, without prefix
     * @param admin          has the role admin
     * @param sessionSeconds length of the session in seconds (0 when not signed in)
     * @param homeUrl        address of the public landing page
     * @param webClientUrl   address of the web application
     */
    public record Ui(boolean signedIn, String username, List<String> roles, boolean admin, int sessionSeconds,
            String homeUrl, String webClientUrl) {
    }

    private final String homeUrl;
    private final String webClientUrl;

    public UiAdvice(@Value("${app.links.home-url}") String homeUrl,
            @Value("${app.links.web-client-url}") String webClientUrl) {
        this.homeUrl = homeUrl;
        this.webClientUrl = webClientUrl;
    }

    @ModelAttribute("ui")
    public Ui ui(Authentication authentication, HttpServletRequest request) {
        if (authentication == null || !authentication.isAuthenticated()) {
            return new Ui(false, null, List.of(), false, 0, homeUrl, webClientUrl);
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
        HttpSession session = request.getSession(false);
        int seconds = session == null ? 0 : session.getMaxInactiveInterval();
        return new Ui(true, username, roles, roles.contains("admin"), seconds, homeUrl, webClientUrl);
    }
}
