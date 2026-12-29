package com.example.toolkit.apiserver.web;

import java.lang.management.ManagementFactory;
import java.time.Duration;
import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import com.example.toolkit.apiserver.product.ProductStore;

import org.springframework.core.env.Environment;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** Greeting, profile, administration status and "who am I" endpoints. */
@RestController
@RequestMapping("/api")
public class InfoController {

    /** The SPIFFE identity inside Envoy's X-Forwarded-Client-Cert header. */
    private static final Pattern MESH_URI = Pattern.compile("(?:^|;)URI=([^;,]+)");

    private final ProductStore store;
    private final Environment environment;

    public InfoController(ProductStore store, Environment environment) {
        this.store = store;
        this.environment = environment;
    }

    /** Public: proves that the API is reachable. Shows nothing confidential. */
    @GetMapping("/hello")
    public Map<String, Object> hello() {
        Map<String, Object> answer = new LinkedHashMap<>();
        answer.put("message", "Hello from the grocery store API.");
        answer.put("application", "java-api-server");
        answer.put("time", Instant.now().toString());
        answer.put("hint", "Everything else under /api needs an access token.");
        return answer;
    }

    /** The signed-in person or program, as described by the token. */
    @GetMapping("/profile")
    public Map<String, Object> profile(JwtAuthenticationToken authentication) {
        Jwt token = authentication.getToken();
        Map<String, Object> answer = new LinkedHashMap<>();
        answer.put("username", username(token));
        answer.put("name", token.getClaimAsString("name"));
        answer.put("email", token.getClaimAsString("email"));
        answer.put("roles", withPrefix(authentication, "ROLE_"));
        answer.put("groups", token.getClaimAsStringList("groups"));
        return answer;
    }

    /** Administrators only. */
    @GetMapping("/admin/status")
    public Map<String, Object> adminStatus() {
        Runtime runtime = Runtime.getRuntime();
        Map<String, Object> answer = new LinkedHashMap<>();
        answer.put("application", "java-api-server");
        answer.put("status", "running");
        answer.put("uptime", Duration.ofMillis(ManagementFactory.getRuntimeMXBean().getUptime()).toString());
        answer.put("javaVersion", Runtime.version().toString());
        answer.put("profiles", List.of(environment.getActiveProfiles()));
        answer.put("products", store.all().size());
        answer.put("memoryUsedMegabytes", (runtime.totalMemory() - runtime.freeMemory()) / (1024 * 1024));
        answer.put("memoryLimitMegabytes", runtime.maxMemory() / (1024 * 1024));
        return answer;
    }

    /**
     * Who is calling? Shows what the token says and - inside the service
     * mesh - which workload opened the connection. The token itself is never
     * returned.
     */
    @GetMapping("/security/identity")
    public Map<String, Object> identity(JwtAuthenticationToken authentication,
            @RequestHeader(name = "X-Forwarded-Client-Cert", required = false) String forwardedClientCert) {
        Jwt token = authentication.getToken();
        Map<String, Object> answer = new LinkedHashMap<>();
        answer.put("username", username(token));
        answer.put("subject", token.getSubject());
        answer.put("issuer", token.getIssuer() == null ? null : token.getIssuer().toString());
        answer.put("audience", token.getAudience());
        answer.put("client", token.getClaimAsString("azp"));
        answer.put("issuedAt", token.getIssuedAt() == null ? null : token.getIssuedAt().toString());
        answer.put("expiresAt", token.getExpiresAt() == null ? null : token.getExpiresAt().toString());
        answer.put("roles", withPrefix(authentication, "ROLE_"));
        answer.put("permissions", withPrefix(authentication, "PERM_"));
        answer.put("scopes", withPrefix(authentication, "SCOPE_"));
        // Set by the Istio sidecar after a mutual TLS handshake. Outside a mesh
        // with STRICT mutual TLS this header proves nothing, so it is only shown.
        answer.put("meshPeer", meshPeer(forwardedClientCert));
        return answer;
    }

    static String meshPeer(String forwardedClientCert) {
        if (forwardedClientCert == null || forwardedClientCert.isBlank()) {
            return null;
        }
        // Several proxies append their entry; the last one is the direct caller.
        String[] entries = forwardedClientCert.split(",");
        Matcher matcher = MESH_URI.matcher(entries[entries.length - 1].strip());
        return matcher.find() ? matcher.group(1) : null;
    }

    private static String username(Jwt token) {
        String name = token.getClaimAsString("preferred_username");
        return name != null ? name : token.getSubject();
    }

    private static List<String> withPrefix(JwtAuthenticationToken authentication, String prefix) {
        return authentication.getAuthorities().stream()
            .map(GrantedAuthority::getAuthority)
            .filter(authority -> authority.startsWith(prefix))
            .map(authority -> authority.substring(prefix.length()))
            .sorted()
            .toList();
    }
}
