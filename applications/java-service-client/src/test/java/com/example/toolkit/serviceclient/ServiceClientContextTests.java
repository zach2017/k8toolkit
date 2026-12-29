package com.example.toolkit.serviceclient;

import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.not;
import static org.mockito.BDDMockito.given;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.example.toolkit.serviceclient.api.CallReport;
import com.example.toolkit.serviceclient.api.GroceryApi;

import org.junit.jupiter.api.Test;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

/** The application starts without Keycloak, and its endpoints report honestly. */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class ServiceClientContextTests {

    @Autowired
    private MockMvc mvc;

    @MockitoBean
    private GroceryApi api;

    @Test
    void aboutListsTheEndpoints() throws Exception {
        mvc.perform(get("/")).andExpect(status().isOk()).andExpect(jsonPath("$.application").value("java-service-client"));
    }

    @Test
    void aWorkingCallIsReportedWith200() throws Exception {
        given(api.get("/api/products")).willReturn(new CallReport(true, "GET http://api/api/products", 200, 1, 12, "[]", null, null));
        mvc.perform(get("/call/products")).andExpect(status().isOk()).andExpect(jsonPath("$.ok").value(true));
    }

    @Test
    void aRefusedCallIsReportedWith502AndAHint() throws Exception {
        given(api.get("/api/inventory")).willReturn(new CallReport(false, "GET http://api/api/inventory", 403, 1, 9, null,
                "forbidden", "The token is valid, but the service account lacks the role for this request."));
        mvc.perform(get("/call/inventory"))
            .andExpect(status().isBadGateway())
            .andExpect(jsonPath("$.status").value(403))
            .andExpect(jsonPath("$.hint").value(containsString("role")));
    }

    @Test
    void noAnswerIsReportedWith504() throws Exception {
        given(api.get("/api/hello")).willReturn(new CallReport(false, "GET http://api/api/hello", 0, 3, 6100, null, "no_answer", "check"));
        mvc.perform(get("/call/hello")).andExpect(status().isGatewayTimeout());
    }

    @Test
    void tokenStatusNeverShowsAToken() throws Exception {
        mvc.perform(get("/token/status"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.cached").value(false))
            .andExpect(content().string(not(containsString("test-only-not-a-real-secret"))));
    }

    @Test
    void everythingElseIsRefused() throws Exception {
        mvc.perform(get("/internal")).andExpect(status().isForbidden());
        mvc.perform(post("/call/products")).andExpect(status().isForbidden());
    }
}
