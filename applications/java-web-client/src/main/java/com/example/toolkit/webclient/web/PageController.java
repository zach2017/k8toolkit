package com.example.toolkit.webclient.web;

import java.time.Instant;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.Map;

import com.example.toolkit.webclient.security.LoginConfig;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.core.oidc.user.OidcUser;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseBody;

/** Start page, profile, session page and the "access denied" page. */
@Controller
public class PageController {

    private static final DateTimeFormatter TIME =
            DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss 'UTC'").withZone(ZoneOffset.UTC);

    /** Public start page. The two parameters only choose a fixed notice text. */
    @GetMapping("/")
    public String start(@RequestParam(name = "session", required = false) String session,
            @RequestParam(name = "signin", required = false) String signin, Model model) {
        String notice = "";
        if ("expired".equals(session)) {
            notice = "expired";
        }
        else if ("failed".equals(signin)) {
            notice = "failed";
        }
        model.addAttribute("notice", notice);
        return "index";
    }

    /** What Keycloak told us about the signed-in person (from the ID token). */
    @GetMapping("/profile")
    public String profile(@AuthenticationPrincipal OidcUser user, Model model) {
        model.addAttribute("fullName", user.getFullName());
        model.addAttribute("email", user.getEmail());
        model.addAttribute("subject", user.getSubject());
        model.addAttribute("groups", LoginConfig.strings(user.getClaims().get("groups")));
        model.addAttribute("issuer", user.getIssuer() == null ? "" : user.getIssuer().toString());
        return "profile";
    }

    /** The three clocks of a sign-in: this session, the ID token and the Keycloak session. */
    @GetMapping("/session")
    public String session(@AuthenticationPrincipal OidcUser user, HttpServletRequest request, Model model) {
        HttpSession session = request.getSession(false);
        model.addAttribute("signedInAt", format(user.getAuthenticatedAt()));
        model.addAttribute("tokenExpiresAt", format(user.getExpiresAt()));
        model.addAttribute("sessionStartedAt", session == null ? "" : format(Instant.ofEpochMilli(session.getCreationTime())));
        model.addAttribute("sessionMinutes", session == null ? 0 : session.getMaxInactiveInterval() / 60);
        return "session";
    }

    /**
     * Called by the "Stay signed in" button. Any request with the session
     * cookie restarts the inactivity clock; this one does nothing else.
     */
    @GetMapping("/session/keepalive")
    @ResponseBody
    public Map<String, Object> keepAlive(HttpServletRequest request) {
        HttpSession session = request.getSession(false);
        return Map.of("status", "ok", "seconds", session == null ? 0 : session.getMaxInactiveInterval());
    }

    /** Shown when a signed-in user opens a page their roles do not allow. */
    @RequestMapping("/access-denied")
    public String accessDenied(HttpServletResponse response) {
        response.setStatus(HttpServletResponse.SC_FORBIDDEN);
        return "access-denied";
    }

    private static String format(Instant instant) {
        return instant == null ? "not stated" : TIME.format(instant);
    }
}
