package com.example.toolkit.home;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.header.writers.ReferrerPolicyHeaderWriter.ReferrerPolicy;

/**
 * Security rules of the landing page.
 *
 * <p>The page and its style sheet, script and icon are public. Everything else
 * is refused: this application has no login and nothing to protect, so the
 * safest rule is "only these few addresses exist".</p>
 */
@Configuration
public class SecurityConfig {

    /** Only load styles, scripts and images that are packaged with this application. */
    static final String CONTENT_SECURITY_POLICY =
            "default-src 'self'; style-src 'self'; script-src 'self'; img-src 'self' data:; "
            + "form-action 'self'; base-uri 'self'; frame-ancestors 'none'";

    @Bean
    SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        http
            .authorizeHttpRequests(requests -> requests
                // The public page and the assets it needs.
                .requestMatchers(HttpMethod.GET, "/", "/css/**", "/js/**", "/favicon.svg", "/error").permitAll()
                // Health probes and metrics (served on the management port).
                .requestMatchers(HttpMethod.GET, "/actuator/health/**", "/actuator/info", "/actuator/prometheus").permitAll()
                .anyRequest().denyAll())
            // No sessions and no cookies: every visitor is anonymous.
            .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .requestCache(cache -> cache.disable())
            .headers(headers -> headers
                .contentSecurityPolicy(csp -> csp.policyDirectives(CONTENT_SECURITY_POLICY))
                .referrerPolicy(referrer -> referrer.policy(ReferrerPolicy.STRICT_ORIGIN_WHEN_CROSS_ORIGIN)));
        return http.build();
    }
}
