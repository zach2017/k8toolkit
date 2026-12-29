package com.example.toolkit.webclient.security;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.core.authority.mapping.GrantedAuthoritiesMapper;
import org.springframework.security.oauth2.client.oidc.web.logout.OidcClientInitiatedLogoutSuccessHandler;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.header.writers.ReferrerPolicyHeaderWriter.ReferrerPolicy;

/**
 * Which page needs what.
 *
 * <ul>
 *   <li>the start page, styles, scripts and the error pages: everybody</li>
 *   <li>the products page: a signed-in user with one of the store roles</li>
 *   <li>every other page: any signed-in user</li>
 * </ul>
 * <p>These rules only decide which PAGES are shown. The API checks the access
 * token again for every call: hiding a button is not security.</p>
 */
@Configuration
public class SecurityConfig {

    static final String CONTENT_SECURITY_POLICY =
            "default-src 'self'; style-src 'self'; script-src 'self'; img-src 'self' data:; "
            + "form-action 'self'; base-uri 'self'; frame-ancestors 'none'";

    @Bean
    SecurityFilterChain securityFilterChain(HttpSecurity http, GrantedAuthoritiesMapper userAuthoritiesMapper,
            OidcClientInitiatedLogoutSuccessHandler oidcLogoutSuccessHandler) throws Exception {
        http
            .authorizeHttpRequests(requests -> requests
                .requestMatchers(HttpMethod.GET, "/", "/css/**", "/js/**", "/favicon.svg").permitAll()
                .requestMatchers("/error", "/access-denied").permitAll()
                .requestMatchers(HttpMethod.GET, "/actuator/health/**", "/actuator/info", "/actuator/prometheus").permitAll()
                .requestMatchers("/products/**").hasAnyRole("viewer", "user", "developer", "admin")
                .anyRequest().authenticated())
            .oauth2Login(login -> login
                // No extra "choose a provider" page: go straight to Keycloak.
                .loginPage("/oauth2/authorization/" + LoginConfig.REGISTRATION_ID)
                .userInfoEndpoint(userInfo -> userInfo.userAuthoritiesMapper(userAuthoritiesMapper))
                .failureUrl("/?signin=failed"))
            .logout(logout -> logout
                .logoutSuccessHandler(oidcLogoutSuccessHandler)
                .invalidateHttpSession(true)
                .clearAuthentication(true)
                .deleteCookies("JSESSIONID"))
            .exceptionHandling(handling -> handling.accessDeniedPage("/access-denied"))
            // A request with an old or unknown session cookie starts over at the start page.
            .sessionManagement(session -> session.invalidSessionUrl("/?session=expired"))
            .headers(headers -> headers
                .contentSecurityPolicy(csp -> csp.policyDirectives(CONTENT_SECURITY_POLICY))
                .referrerPolicy(referrer -> referrer.policy(ReferrerPolicy.STRICT_ORIGIN_WHEN_CROSS_ORIGIN)));
        // CSRF protection stays switched on (the default): every form carries a token.
        return http.build();
    }
}
