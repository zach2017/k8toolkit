package com.example.toolkit.apiserver;

import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.hasItem;
import static org.hamcrest.Matchers.startsWith;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.jwt;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.List;

import com.example.toolkit.apiserver.security.KeycloakAuthoritiesConverter;

import org.junit.jupiter.api.Test;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.RequestPostProcessor;

/**
 * Checks the table "who may do what" from the outside, request by request.
 * The tokens are made up by the test helper {@code jwt()}; the real converter
 * of the application turns their roles into authorities.
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class ApiSecurityTests {

    private static final String MILK = "{\"name\": \"Butter\", \"price\": 2.79, \"quantity\": 12}";

    @Autowired
    private MockMvc mvc;

    private static RequestPostProcessor tokenWithRoles(String... roles) {
        return jwt()
            .jwt(token -> token.claim("roles", List.of(roles)).claim("scope", "openid profile email")
                .claim("preferred_username", roles.length > 0 ? roles[0] : "nobody"))
            .authorities(new KeycloakAuthoritiesConverter("java-api-server"));
    }

    @Test
    void helloIsPublic() throws Exception {
        mvc.perform(get("/api/hello")).andExpect(status().isOk()).andExpect(jsonPath("$.application").value("java-api-server"));
    }

    @Test
    void withoutTokenTheAnswerIs401AsJsonAndNotALoginPage() throws Exception {
        mvc.perform(get("/api/products"))
            .andExpect(status().isUnauthorized())
            .andExpect(header().string("WWW-Authenticate", startsWith("Bearer")))
            .andExpect(jsonPath("$.error").value("unauthorized"));
    }

    @Test
    void unknownAddressesAreNotRevealed() throws Exception {
        mvc.perform(get("/api/secret-backdoor")).andExpect(status().isUnauthorized());
        mvc.perform(get("/api/secret-backdoor").with(tokenWithRoles("admin"))).andExpect(status().isForbidden());
    }

    @Test
    void viewerMayReadProductsButNotTheInventory() throws Exception {
        mvc.perform(get("/api/products").with(tokenWithRoles("viewer")))
            .andExpect(status().isOk()).andExpect(jsonPath("$[*].name", hasItem("Milk")));
        mvc.perform(get("/api/prices").with(tokenWithRoles("viewer"))).andExpect(status().isOk());
        mvc.perform(get("/api/inventory").with(tokenWithRoles("viewer")))
            .andExpect(status().isForbidden()).andExpect(jsonPath("$.error").value("forbidden"));
    }

    @Test
    void userMayReadTheInventoryButNotChangeProducts() throws Exception {
        mvc.perform(get("/api/inventory").with(tokenWithRoles("user")))
            .andExpect(status().isOk()).andExpect(jsonPath("$.products").isNumber());
        mvc.perform(post("/api/products").with(tokenWithRoles("user")).contentType(MediaType.APPLICATION_JSON).content(MILK))
            .andExpect(status().isForbidden());
    }

    @Test
    void developerMayCreateAndUpdateButNotDelete() throws Exception {
        mvc.perform(post("/api/products").with(tokenWithRoles("developer", "user"))
                .contentType(MediaType.APPLICATION_JSON).content(MILK))
            .andExpect(status().isCreated())
            .andExpect(header().string("Location", containsString("/api/products/")))
            .andExpect(jsonPath("$.name").value("Butter"));
        mvc.perform(put("/api/products/2").with(tokenWithRoles("developer"))
                .contentType(MediaType.APPLICATION_JSON).content("{\"name\": \"Bread\", \"price\": 2.35, \"quantity\": 45}"))
            .andExpect(status().isOk()).andExpect(jsonPath("$.price").value(2.35));
        mvc.perform(delete("/api/products/2").with(tokenWithRoles("developer"))).andExpect(status().isForbidden());
    }

    @Test
    void adminMayDeleteAndSeeTheAdministrationStatus() throws Exception {
        mvc.perform(delete("/api/products/3").with(tokenWithRoles("admin"))).andExpect(status().isNoContent());
        mvc.perform(get("/api/products/3").with(tokenWithRoles("admin"))).andExpect(status().isNotFound());
        mvc.perform(get("/api/admin/status").with(tokenWithRoles("admin")))
            .andExpect(status().isOk()).andExpect(jsonPath("$.status").value("running"));
        mvc.perform(get("/api/admin/status").with(tokenWithRoles("developer"))).andExpect(status().isForbidden());
    }

    @Test
    void serviceReaderMayReadProductsOnly() throws Exception {
        mvc.perform(get("/api/products").with(tokenWithRoles("service-reader"))).andExpect(status().isOk());
        mvc.perform(get("/api/inventory").with(tokenWithRoles("service-reader"))).andExpect(status().isForbidden());
    }

    @Test
    void profileNeedsTheProfileScope() throws Exception {
        mvc.perform(get("/api/profile").with(tokenWithRoles("user")))
            .andExpect(status().isOk()).andExpect(jsonPath("$.roles", hasItem("user")));
        mvc.perform(get("/api/profile").with(jwt().jwt(token -> token.claim("scope", "openid"))
                .authorities(new KeycloakAuthoritiesConverter("java-api-server"))))
            .andExpect(status().isForbidden());
    }

    @Test
    void identityShowsTheCallerButNeverTheToken() throws Exception {
        mvc.perform(get("/api/security/identity").with(tokenWithRoles("developer"))
                .header("X-Forwarded-Client-Cert",
                        "By=spiffe://cluster.local/ns/demo/sa/java-api-server;Hash=abc;URI=spiffe://cluster.local/ns/demo/sa/java-web-client"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.permissions", hasItem("products:write")))
            .andExpect(jsonPath("$.meshPeer").value("spiffe://cluster.local/ns/demo/sa/java-web-client"))
            .andExpect(jsonPath("$.token").doesNotExist());
    }

    @Test
    void invalidProductsAreRefusedWithAnExplanation() throws Exception {
        mvc.perform(post("/api/products").with(tokenWithRoles("developer"))
                .contentType(MediaType.APPLICATION_JSON).content("{\"name\": \"\", \"price\": -1, \"quantity\": 5}"))
            .andExpect(status().isBadRequest())
            .andExpect(jsonPath("$.errors").isArray());
        mvc.perform(post("/api/products").with(tokenWithRoles("developer"))
                .contentType(MediaType.APPLICATION_JSON).content("not json"))
            .andExpect(status().isBadRequest());
        mvc.perform(get("/api/products/abc").with(tokenWithRoles("viewer"))).andExpect(status().isBadRequest());
    }
}
