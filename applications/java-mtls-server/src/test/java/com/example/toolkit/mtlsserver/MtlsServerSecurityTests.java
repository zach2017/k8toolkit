package com.example.toolkit.mtlsserver;

import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.x509;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

/**
 * The second check: is the name in the client certificate on the guest list?
 *
 * <p>The first check - is the certificate signed by the trusted CA - happens
 * in the TLS handshake of the real server and is tested against a running
 * application with the toolkit scripts test-java-mtls and
 * test-invalid-certificate. Here the test helper {@code x509()} hands a
 * certificate to Spring Security as the TLS layer would.</p>
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class MtlsServerSecurityTests {

    @Autowired
    private MockMvc mvc;

    @Test
    void aCertificateOnTheGuestListIsAccepted() throws Exception {
        mvc.perform(get("/api/secure/hello").with(x509("certificates/known-client.crt")))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.client").value("java-mtls-client"))
            .andExpect(jsonPath("$.subject").exists())
            .andExpect(jsonPath("$.validUntil").exists());
    }

    @Test
    void aCertificateWithAnotherNameIsRefused() throws Exception {
        mvc.perform(get("/api/secure/hello").with(x509("certificates/unknown-client.crt")))
            .andExpect(status().isForbidden());
    }

    @Test
    void withoutACertificateNothingIsServed() throws Exception {
        mvc.perform(get("/api/secure/hello")).andExpect(status().isForbidden());
    }

    @Test
    void onlyTheDemonstrationEndpointExists() throws Exception {
        mvc.perform(get("/api/other").with(x509("certificates/known-client.crt"))).andExpect(status().isForbidden());
        mvc.perform(post("/api/secure/hello").with(x509("certificates/known-client.crt"))).andExpect(status().isForbidden());
    }
}
