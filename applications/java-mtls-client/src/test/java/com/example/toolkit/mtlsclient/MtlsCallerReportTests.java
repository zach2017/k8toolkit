package com.example.toolkit.mtlsclient;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.net.ConnectException;

import javax.net.ssl.SSLHandshakeException;

import org.junit.jupiter.api.Test;

/** How outcomes are judged: what counts as "as expected" for each demonstration. */
class MtlsCallerReportTests {

    private static final String TARGET = "https://java-mtls-server:8443/api/secure/hello";

    @Test
    void theNormalCallIsGoodOnlyWithA2xxAnswer() {
        assertThat(MtlsCaller.answered(MtlsCaller.Mode.MUTUAL, TARGET, 200, "{}", 5).asExpected()).isTrue();
        CallReport forbidden = MtlsCaller.answered(MtlsCaller.Mode.MUTUAL, TARGET, 403, "", 5);
        assertThat(forbidden.asExpected()).isFalse();
        assertThat(forbidden.explanation()).contains("guest list");
    }

    @Test
    void aControlledFailureThatGetsAnAnswerIsAProblem() {
        for (MtlsCaller.Mode mode : MtlsCaller.Mode.values()) {
            if (!mode.expectSuccess()) {
                CallReport report = MtlsCaller.answered(mode, TARGET, 200, "{}", 5);
                assertThat(report.asExpected()).as(mode.name()).isFalse();
                assertThat(report.explanation()).startsWith("PROBLEM");
                // The body of an answer that should never have arrived is not passed on.
                assertThat(report.answer()).isNull();
            }
        }
    }

    @Test
    void aTlsRefusalIsTheExpectedOutcomeOfAControlledFailure() {
        CallReport report = MtlsCaller.failed(MtlsCaller.Mode.WRONG_HOST_NAME, TARGET,
                new SSLHandshakeException("No subject alternative names matching IP address 10.0.0.7 found"), 8);
        assertThat(report.asExpected()).isTrue();
        assertThat(report.connected()).isFalse();
        assertThat(report.explanation()).contains("host name verification");
    }

    @Test
    void aTlsRefusalOfTheNormalCallIsAFailure() {
        CallReport report = MtlsCaller.failed(MtlsCaller.Mode.MUTUAL, TARGET, new SSLHandshakeException("bad_certificate"), 8);
        assertThat(report.asExpected()).isFalse();
        assertThat(report.explanation()).contains("TLS handshake failed");
    }

    @Test
    void anUnreachableServerProvesNothingInAControlledFailure() {
        CallReport report = MtlsCaller.failed(MtlsCaller.Mode.NO_CLIENT_CERTIFICATE, TARGET, new ConnectException("Connection refused"), 3);
        assertThat(report.asExpected()).isFalse();
        assertThat(report.explanation()).contains("proves nothing");
    }

    @Test
    void aConnectionClosedRightAfterTheHandshakeCountsAsATlsRefusal() {
        assertThat(MtlsCaller.isTlsRefusal(new IOException("HTTP/1.1 header parser received no bytes"))).isTrue();
        assertThat(MtlsCaller.isTlsRefusal(new IOException("wrapped", new SSLHandshakeException("certificate_required")))).isTrue();
        assertThat(MtlsCaller.isTlsRefusal(new ConnectException("Connection refused"))).isFalse();
    }
}
