package com.example.toolkit.admin.web;

import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Map;

import com.example.toolkit.admin.api.ApiClient;
import com.example.toolkit.admin.health.HealthChecker;
import com.example.toolkit.admin.security.LoginConfig;
import com.example.toolkit.admin.security.SecurityEvents;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.client.OAuth2AuthorizedClient;
import org.springframework.security.oauth2.client.annotation.RegisteredOAuth2AuthorizedClient;
import org.springframework.security.oauth2.core.oidc.user.OidcUser;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseBody;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

/**
 * The administration pages. Who may open them is decided in
 * {@code SecurityConfig} (role admin); the methods here only show things.
 */
@Controller
public class AdminController {

    /** One row of the events table, with the time already written as text. */
    public record EventRow(String time, String type, String user, String detail) {
    }

    private static final DateTimeFormatter TIME =
            DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss 'UTC'").withZone(ZoneOffset.UTC);

    private final HealthChecker health;
    private final ApiClient api;
    private final SecurityEvents events;

    public AdminController(HealthChecker health, ApiClient api, SecurityEvents events) {
        this.health = health;
        this.api = api;
        this.events = events;
    }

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

    /** Health of the applications and the administration status of the API. */
    @GetMapping("/dashboard")
    public String dashboard(@RegisteredOAuth2AuthorizedClient(LoginConfig.REGISTRATION_ID) OAuth2AuthorizedClient client,
            Model model) {
        ApiClient.Answer status = api.adminStatus(client.getAccessToken().getTokenValue());
        model.addAttribute("health", health.check());
        model.addAttribute("apiOk", status.ok());
        model.addAttribute("apiMessage", status.message());
        model.addAttribute("apiStatus", status.data());
        return "dashboard";
    }

    /** Who am I, according to the ID token here and according to the API. */
    @GetMapping("/identity")
    public String identity(@AuthenticationPrincipal OidcUser user,
            @RegisteredOAuth2AuthorizedClient(LoginConfig.REGISTRATION_ID) OAuth2AuthorizedClient client, Model model) {
        ApiClient.Answer answer = api.identity(client.getAccessToken().getTokenValue());
        model.addAttribute("fullName", user.getFullName());
        model.addAttribute("email", user.getEmail());
        model.addAttribute("groups", LoginConfig.strings(user.getClaims().get("groups")));
        model.addAttribute("apiOk", answer.ok());
        model.addAttribute("apiMessage", answer.message());
        model.addAttribute("permissions", LoginConfig.strings(answer.data().get("permissions")));
        model.addAttribute("scopes", LoginConfig.strings(answer.data().get("scopes")));
        model.addAttribute("audience", LoginConfig.strings(answer.data().get("audience")));
        model.addAttribute("meshPeer", answer.data().get("meshPeer"));
        model.addAttribute("tokenExpiresAt", answer.data().get("expiresAt"));
        return "identity";
    }

    /** The visitor book. */
    @GetMapping("/events")
    public String events(Model model) {
        List<EventRow> rows = events.recent().stream()
            .map(event -> new EventRow(TIME.format(event.time()), event.type().name(), event.user(), event.detail()))
            .toList();
        model.addAttribute("events", rows);
        return "events";
    }

    /** A restricted action: only an administrator may empty the list, and only with a CSRF token. */
    @PostMapping("/events/clear")
    public String clearEvents(HttpServletRequest request, RedirectAttributes redirect) {
        events.clear();
        events.record(SecurityEvents.Type.EVENTS_CLEARED, request.getRemoteUser(), "the event list was emptied");
        redirect.addFlashAttribute("flashText", "The event list was emptied. This action was recorded as a new event.");
        return "redirect:/events";
    }

    @GetMapping("/session/keepalive")
    @ResponseBody
    public Map<String, Object> keepAlive(HttpServletRequest request) {
        HttpSession session = request.getSession(false);
        return Map.of("status", "ok", "seconds", session == null ? 0 : session.getMaxInactiveInterval());
    }

    /** Shown when a signed-in user without the role admin opens a page. */
    @RequestMapping("/access-denied")
    public String accessDenied(HttpServletResponse response) {
        response.setStatus(HttpServletResponse.SC_FORBIDDEN);
        return "access-denied";
    }
}
