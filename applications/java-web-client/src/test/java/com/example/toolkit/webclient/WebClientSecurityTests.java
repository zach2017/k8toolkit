package com.example.toolkit.webclient;

import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.not;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.BDDMockito.given;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.oidcLogin;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.redirectedUrlPattern;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.math.BigDecimal;
import java.util.List;

import com.example.toolkit.webclient.api.ApiClient;
import com.example.toolkit.webclient.api.ApiResult;
import com.example.toolkit.webclient.api.Product;
import com.example.toolkit.webclient.security.LoginConfig;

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

/** Pages, sign-in redirect, role-dependent menu and logout. No Keycloak and no API are needed. */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class WebClientSecurityTests {

    @Autowired
    private MockMvc mvc;

    @Autowired
    private ClientRegistrationRepository registrations;

    @MockitoBean
    private ApiClient api;

    /** A signed-in user with the given realm roles, as if Keycloak had just sent them back. */
    private RequestPostProcessor signedIn(String username, String... roles) {
        SimpleGrantedAuthority[] authorities = java.util.Arrays.stream(roles)
            .map(role -> new SimpleGrantedAuthority("ROLE_" + role)).toArray(SimpleGrantedAuthority[]::new);
        return oidcLogin()
            .clientRegistration(registrations.findByRegistrationId(LoginConfig.REGISTRATION_ID))
            .idToken(token -> token.claim("preferred_username", username).claim("name", "Test Person")
                .claim("email", username + "@demo.local").claim("groups", List.of("users")))
            .authorities(authorities);
    }

    @Test
    void startPageIsPublic() throws Exception {
        mvc.perform(get("/")).andExpect(status().isOk()).andExpect(content().string(containsString("Sign in with Keycloak")));
        mvc.perform(get("/css/toolkit.css")).andExpect(status().isOk());
    }

    @Test
    void otherPagesSendAnonymousVisitorsToKeycloak() throws Exception {
        mvc.perform(get("/profile")).andExpect(status().is3xxRedirection())
            .andExpect(redirectedUrlPattern("**/oauth2/authorization/keycloak"));
        mvc.perform(get("/products")).andExpect(status().is3xxRedirection());
    }

    @Test
    void signInUsesTheAuthorizationCodeFlowWithPkce() throws Exception {
        mvc.perform(get("/oauth2/authorization/keycloak"))
            .andExpect(status().is3xxRedirection())
            // The browser is sent to the PUBLIC Keycloak address ...
            .andExpect(header().string("Location", containsString("https://keycloak.test/realms/demorealm/protocol/openid-connect/auth")))
            .andExpect(header().string("Location", containsString("response_type=code")))
            .andExpect(header().string("Location", containsString("client_id=java-web-client")))
            // ... with a PKCE challenge and without any secret.
            .andExpect(header().string("Location", containsString("code_challenge=")))
            .andExpect(header().string("Location", containsString("code_challenge_method=S256")))
            .andExpect(header().string("Location", not(containsString("client_secret"))));
    }

    @Test
    void profileShowsUserRolesAndGroups() throws Exception {
        mvc.perform(get("/profile").with(signedIn("user1", "user")))
            .andExpect(status().isOk())
            .andExpect(content().string(containsString("user1")))
            .andExpect(content().string(containsString("user1@demo.local")))
            .andExpect(content().string(containsString("users")));
    }

    @Test
    void menuAndFormsDependOnTheRoles() throws Exception {
        given(api.products(anyString())).willReturn(ApiResult.success(200,
                List.of(new Product(1, "Milk", new BigDecimal("3.49"), 20))));
        // viewer: sees the list, no form, no delete button
        mvc.perform(get("/products").with(signedIn("viewer", "viewer")))
            .andExpect(status().isOk())
            .andExpect(content().string(containsString("Milk")))
            .andExpect(content().string(not(containsString("Add a product"))))
            .andExpect(content().string(not(containsString("/delete"))));
        // developer: also the form
        mvc.perform(get("/products").with(signedIn("developer", "developer", "user")))
            .andExpect(content().string(containsString("Add a product")))
            .andExpect(content().string(not(containsString("/delete"))));
        // admin: also the delete button and the administration link
        mvc.perform(get("/products").with(signedIn("admin", "admin", "developer", "user")))
            .andExpect(content().string(containsString("/products/1/delete")))
            .andExpect(content().string(containsString("Administration")));
    }

    @Test
    void aUserWithoutAStoreRoleGetsTheAccessDeniedPage() throws Exception {
        mvc.perform(get("/products").with(signedIn("guest")))
            .andExpect(status().isForbidden());
    }

    @Test
    void apiRefusalsAreShownAsText() throws Exception {
        given(api.products(anyString())).willReturn(ApiResult.failure(403, "The API refused the request (403): your roles do not allow it."));
        mvc.perform(get("/products").with(signedIn("user1", "user")))
            .andExpect(status().isOk())
            .andExpect(content().string(containsString("The API refused the request (403)")));
    }

    @Test
    void formsNeedACsrfToken() throws Exception {
        mvc.perform(post("/products").with(signedIn("developer", "developer"))
                .param("name", "Butter").param("price", "2.79").param("quantity", "12"))
            .andExpect(status().isForbidden());
        given(api.create(anyString(), anyString(), org.mockito.ArgumentMatchers.any(), org.mockito.ArgumentMatchers.anyInt()))
            .willReturn(ApiResult.success(201, new Product(4, "Butter", new BigDecimal("2.79"), 12)));
        mvc.perform(post("/products").with(signedIn("developer", "developer")).with(csrf())
                .param("name", "Butter").param("price", "2.79").param("quantity", "12"))
            .andExpect(status().is3xxRedirection())
            .andExpect(redirectedUrlPattern("**/products"));
    }

    @Test
    void logoutAlsoEndsTheKeycloakSession() throws Exception {
        mvc.perform(post("/logout").with(signedIn("user1", "user")).with(csrf()))
            .andExpect(status().is3xxRedirection())
            .andExpect(header().string("Location", containsString("https://keycloak.test/realms/demorealm/protocol/openid-connect/logout")))
            .andExpect(header().string("Location", containsString("post_logout_redirect_uri=")));
    }
}
