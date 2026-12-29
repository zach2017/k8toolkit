package com.example.toolkit.admin.security;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.mapping.GrantedAuthoritiesMapper;
import org.springframework.security.oauth2.client.oidc.web.logout.OidcClientInitiatedLogoutSuccessHandler;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.SavedRequestAwareAuthenticationSuccessHandler;
import org.springframework.security.web.authentication.SimpleUrlAuthenticationFailureHandler;
import org.springframework.security.web.header.writers.ReferrerPolicyHeaderWriter.ReferrerPolicy;

/**
 * Administrators only.
 *
 * <p>The start page, the styles and the error pages are public. Every other
 * page needs a sign-in AND the role {@code admin}. Signing in is not enough:
 * a user without the role sees the "access denied" page (HTTP 403), and the
 * attempt is recorded as a security event.</p>
 */
@Configuration
public class SecurityConfig {

    static final String CONTENT_SECURITY_POLICY =
            "default-src 'self'; style-src 'self'; script-src 'self'; img-src 'self' data:; "
            + "form-action 'self'; base-uri 'self'; frame-ancestors 'none'";

    @Bean
    SecurityFilterChain securityFilterChain(HttpSecurity http, GrantedAuthoritiesMapper userAuthoritiesMapper,
            OidcClientInitiatedLogoutSuccessHandler oidcLogoutSuccessHandler, SecurityEvents events) throws Exception {

        SavedRequestAwareAuthenticationSuccessHandler afterSignIn = new SavedRequestAwareAuthenticationSuccessHandler();
        afterSignIn.setDefaultTargetUrl("/dashboard");
        SimpleUrlAuthenticationFailureHandler afterFailure = new SimpleUrlAuthenticationFailureHandler("/?signin=failed");

        http
            .authorizeHttpRequests(requests -> requests
                .requestMatchers(HttpMethod.GET, "/", "/css/**", "/js/**", "/favicon.svg").permitAll()
                .requestMatchers("/error", "/access-denied").permitAll()
                .requestMatchers(HttpMethod.GET, "/actuator/health/**", "/actuator/info", "/actuator/prometheus").permitAll()
                .anyRequest().hasRole("admin"))
            .oauth2Login(login -> login
                .loginPage("/oauth2/authorization/" + LoginConfig.REGISTRATION_ID)
                .userInfoEndpoint(userInfo -> userInfo.userAuthoritiesMapper(userAuthoritiesMapper))
                .successHandler((request, response, authentication) -> {
                    events.record(SecurityEvents.Type.SIGN_IN, authentication.getName(), "signed in with Keycloak");
                    afterSignIn.onAuthenticationSuccess(request, response, authentication);
                })
                .failureHandler((request, response, exception) -> {
                    // The reason goes to the log only; the page shows a fixed text.
                    events.record(SecurityEvents.Type.SIGN_IN_FAILED, "unknown", exception.getClass().getSimpleName());
                    afterFailure.onAuthenticationFailure(request, response, exception);
                }))
            .logout(logout -> logout
                .addLogoutHandler((request, response, authentication) ->
                    events.record(SecurityEvents.Type.SIGN_OUT, nameOf(authentication), "signed out"))
                .logoutSuccessHandler(oidcLogoutSuccessHandler)
                .invalidateHttpSession(true)
                .clearAuthentication(true)
                .deleteCookies("JSESSIONID"))
            .exceptionHandling(handling -> handling
                .accessDeniedHandler((request, response, exception) -> {
                    events.record(SecurityEvents.Type.ACCESS_DENIED, request.getRemoteUser(),
                            request.getMethod() + " " + request.getRequestURI());
                    response.setStatus(403);
                    request.getRequestDispatcher("/access-denied").forward(request, response);
                }))
            .sessionManagement(session -> session.invalidSessionUrl("/?session=expired"))
            .headers(headers -> headers
                .contentSecurityPolicy(csp -> csp.policyDirectives(CONTENT_SECURITY_POLICY))
                .referrerPolicy(referrer -> referrer.policy(ReferrerPolicy.STRICT_ORIGIN_WHEN_CROSS_ORIGIN)));
        // CSRF protection stays switched on (the default): every form carries a token.
        return http.build();
    }

    private static String nameOf(Authentication authentication) {
        return authentication == null ? "unknown" : authentication.getName();
    }
}
