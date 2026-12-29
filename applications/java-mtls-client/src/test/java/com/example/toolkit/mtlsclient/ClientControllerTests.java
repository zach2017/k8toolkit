package com.example.toolkit.mtlsclient;

import static org.mockito.BDDMockito.given;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

/** The endpoints answer 200 when the outcome is the expected one and 502 when it is not. */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class ClientControllerTests {

    private static final String TARGET = "https://java-mtls-server:8443/api/secure/hello";

    @Autowired
    private MockMvc mvc;

    @MockitoBean
    private MtlsCaller caller;

    @Test
    void aboutListsTheDemonstrations() throws Exception {
        mvc.perform(get("/")).andExpect(status().isOk()).andExpect(jsonPath("$.application").value("java-mtls-client"));
    }

    @Test
    void aWorkingMutualTlsCallGives200() throws Exception {
        given(caller.call(MtlsCaller.Mode.MUTUAL)).willReturn(MtlsCaller.answered(MtlsCaller.Mode.MUTUAL, TARGET, 200, "{}", 7));
        mvc.perform(get("/call")).andExpect(status().isOk()).andExpect(jsonPath("$.asExpected").value(true));
    }

    @Test
    void aRefusedControlledFailureGives200BecauseRefusalIsTheGoal() throws Exception {
        given(caller.call(MtlsCaller.Mode.NO_CLIENT_CERTIFICATE)).willReturn(MtlsCaller.failed(
                MtlsCaller.Mode.NO_CLIENT_CERTIFICATE, TARGET, new javax.net.ssl.SSLHandshakeException("certificate_required"), 7));
        mvc.perform(get("/call/no-client-certificate"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.connected").value(false))
            .andExpect(jsonPath("$.asExpected").value(true));
    }

    @Test
    void aControlledFailureThatGetsThroughGives502() throws Exception {
        given(caller.call(MtlsCaller.Mode.UNTRUSTED_SERVER)).willReturn(
                MtlsCaller.answered(MtlsCaller.Mode.UNTRUSTED_SERVER, TARGET, 200, "{}", 7));
        mvc.perform(get("/call/untrusted-server")).andExpect(status().isBadGateway());
    }

    @Test
    void theSummaryIs502WhenAnyDemonstrationIsNotAsExpected() throws Exception {
        given(caller.call(MtlsCaller.Mode.MUTUAL)).willReturn(MtlsCaller.answered(MtlsCaller.Mode.MUTUAL, TARGET, 200, "{}", 7));
        for (MtlsCaller.Mode mode : new MtlsCaller.Mode[] {MtlsCaller.Mode.NO_CLIENT_CERTIFICATE, MtlsCaller.Mode.WRONG_HOST_NAME}) {
            given(caller.call(mode)).willReturn(MtlsCaller.failed(mode, TARGET, new javax.net.ssl.SSLHandshakeException("refused"), 7));
        }
        given(caller.call(MtlsCaller.Mode.UNTRUSTED_SERVER)).willReturn(
                MtlsCaller.answered(MtlsCaller.Mode.UNTRUSTED_SERVER, TARGET, 200, "{}", 7));
        mvc.perform(get("/call/all"))
            .andExpect(status().isBadGateway())
            .andExpect(jsonPath("$.allAsExpected").value(false))
            .andExpect(jsonPath("$.reports.length()").value(4));
    }
}
