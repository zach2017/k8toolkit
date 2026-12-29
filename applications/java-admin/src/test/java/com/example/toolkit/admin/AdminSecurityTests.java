package com.example.toolkit.admin;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.containsString;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.BDDMockito.given;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.oidcLogin;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.forwardedUrl;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.redirectedUrlPattern;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.List;
import java.util.Map;

import com.example.toolkit.admin.api.ApiClient;
import com.example.toolkit.admin.health.HealthChecker;
import com.example.toolkit.admin.security.LoginConfig;
import com.example.toolkit.admin.security.SecurityEvents;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.client.registration.ClientRegistrationRepository;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.RequestPostProcessor;

/** Only administrators get in; refused attempts are recorded. */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class AdminSecurityTests {

    @Autowired
    private MockMvc mvc;

    @Autowired
    private ClientRegistrationRepository registrations;

    @Autowired
    private SecurityEvents events;

    @MockitoBean
    private ApiClient api;

    @MockitoBean
    private HealthChecker health;

    @BeforeEach
    void emptyTheVisitorBook() {
        events.clear();
    }

    private RequestPostProcessor signedIn(String username, String... roles) {
        SimpleGrantedAuthority[] authorities = java.util.Arrays.stream(roles)
            .map(role -> new SimpleGrantedAuthority("ROLE_" + role)).toArray(SimpleGrantedAuthority[]::new);
        return oidcLogin()
            .clientRegistration(registrations.findByRegistrationId(LoginConfig.REGISTRATION_ID))
            .idToken(token -> token.claim("preferred_username", username).claim("groups", List.of("administrators")))
            .authorities(authorities);
    }

    @Test
    void startPageIsPublic() throws Exception {
        mvc.perform(get("/")).andExpect(status().isOk()).andExpect(content().string(containsString("Sign in as administrator")));
    }

    @Test
    void anonymousVisitorsAreSentToKeycloak() throws Exception {
        mvc.perform(get("/dashboard")).andExpect(status().is3xxRedirection())
            .andExpect(redirectedUrlPattern("**/oauth2/authorization/keycloak"));
        mvc.perform(get("/events")).andExpect(status().is3xxRedirection());
    }

    @Test
    void aSignedInUserWithoutTheAdminRoleIsRefusedAndRecorded() throws Exception {
        mvc.perform(get("/events").with(signedIn("user1", "user")))
            .andExpect(status().isForbidden())
            .andExpect(forwardedUrl("/access-denied"));
        assertThat(events.recent()).anySatisfy(event -> {
            assertThat(event.type()).isEqualTo(SecurityEvents.Type.ACCESS_DENIED);
            assertThat(event.detail()).isEqualTo("GET /events");
        });
    }

    @Test
    void anAdministratorSeesHealthAndApiStatus() throws Exception {
        given(health.check()).willReturn(List.of(
                new HealthChecker.HealthLine("java-api-server", "http://java-api-server:8081/actuator/health", "UP", true),
                new HealthChecker.HealthLine("java-home", "http://java-home:8081/actuator/health", "NO ANSWER", false)));
        given(api.adminStatus(anyString())).willReturn(new ApiClient.Answer(true, Map.of("status", "running"), null));
        mvc.perform(get("/dashboard").with(signedIn("admin", "admin", "developer", "user")))
            .andExpect(status().isOk())
            .andExpect(content().string(containsString("java-api-server")))
            .andExpect(content().string(containsString("NO ANSWER")))
            .andExpect(content().string(containsString("running")));
    }

    @Test
    void apiRefusalsAreShownAsText() throws Exception {
        given(api.identity(anyString())).willReturn(new ApiClient.Answer(false, Map.of(),
                "The API refused the request (403): the token does not carry the role admin."));
        mvc.perform(get("/identity").with(signedIn("admin", "admin")))
            .andExpect(status().isOk())
            .andExpect(content().string(containsString("The API refused the request (403)")));
    }

    @Test
    void theRestrictedActionNeedsTheRoleAndACsrfToken() throws Exception {
        events.record(SecurityEvents.Type.SIGN_IN, "admin", "signed in with Keycloak");
        // administrator, but no CSRF token: refused
        mvc.perform(post("/events/clear").with(signedIn("admin", "admin"))).andExpect(status().isForbidden());
        // CSRF token, but not an administrator: refused
        mvc.perform(post("/events/clear").with(signedIn("developer", "developer")).with(csrf())).andExpect(status().isForbidden());
        // both: done, and the action itself is recorded
        mvc.perform(post("/events/clear").with(signedIn("admin", "admin")).with(csrf()))
            .andExpect(status().is3xxRedirection());
        assertThat(events.recent()).hasSize(1);
        assertThat(events.recent().get(0).type()).isEqualTo(SecurityEvents.Type.EVENTS_CLEARED);
    }

    @Test
    void namesWithLineBreaksCannotForgeLogLines() {
        events.record(SecurityEvents.Type.ACCESS_DENIED, "mallory\nsecurity-event type=SIGN_IN user=admin", "GET /events");
        assertThat(events.recent().get(0).user()).doesNotContain("\n");
    }
}
