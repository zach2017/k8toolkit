package com.example.toolkit.mtlsserver;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.core.userdetails.User;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.preauth.x509.SubjectX500PrincipalExtractor;

/**
 * Who may call, decided by the client certificate.
 *
 * <p>The TLS layer (server.ssl.client-auth=need in application.yaml) has
 * already refused callers without a certificate from the trusted CA before a
 * request gets here. Spring Security then reads the common name (CN) from the
 * certificate and looks it up in the guest list. A genuine certificate with a
 * name that is not on the list gets HTTP 403.</p>
 */
@Configuration
public class SecurityConfig {

    /** The role every accepted client certificate receives. */
    static final String CLIENT_ROLE = "MTLS_CLIENT";

    @Bean
    SecurityFilterChain securityFilterChain(HttpSecurity http, UserDetailsService certificateGuestList) throws Exception {
        http
            .authorizeHttpRequests(requests -> requests
                // Health probes and metrics: plain HTTP on the management port, no certificate.
                .requestMatchers(HttpMethod.GET, "/actuator/health/**", "/actuator/info", "/actuator/prometheus").permitAll()
                .requestMatchers("/error").permitAll()
                .requestMatchers(HttpMethod.GET, "/api/secure/**").hasRole(CLIENT_ROLE)
                .anyRequest().denyAll())
            .x509(x509 -> x509
                // Takes the CN from the subject of the certificate ...
                .x509PrincipalExtractor(new SubjectX500PrincipalExtractor())
                // ... and asks the guest list about it.
                .userDetailsService(certificateGuestList))
            // The certificate is shown again with every connection: no session, no cookie,
            // and therefore nothing a forged form (CSRF) could ride on.
            .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .csrf(csrf -> csrf.disable())
            .requestCache(cache -> cache.disable());
        return http.build();
    }

    /** The guest list. Certificates are the only credentials: there are no passwords. */
    @Bean
    UserDetailsService certificateGuestList(MtlsProperties properties) {
        return commonName -> {
            if (!properties.allows(commonName)) {
                throw new UsernameNotFoundException("The client certificate name is not on the guest list.");
            }
            return User.withUsername(commonName).password("").roles(CLIENT_ROLE).build();
        };
    }
}
