package com.example.toolkit.serviceclient;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withStatus;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

import java.time.Duration;
import java.time.Instant;
import java.util.Set;

import com.example.toolkit.serviceclient.api.CallReport;
import com.example.toolkit.serviceclient.api.GroceryApi;
import com.example.toolkit.serviceclient.security.TokenSource;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.oauth2.core.OAuth2AuthorizationException;
import org.springframework.security.oauth2.core.OAuth2Error;
import org.springframework.test.web.client.ExpectedCount;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;

/**
 * Retry rules and error reports, tested against a fake API. No Spring context,
 * no Keycloak: the token source is a mock.
 */
class GroceryApiTests {

    private static final String BASE = "http://java-api-server:8080";

    private TokenSource tokens;
    private MockRestServiceServer server;
    private GroceryApi api;

    @BeforeEach
    void setUp() {
        tokens = mock(TokenSource.class);
        given(tokens.current()).willReturn(new TokenSource.Token("token-one", Instant.now().plusSeconds(300), Set.of("profile")));
        RestClient.Builder builder = RestClient.builder();
        server = MockRestServiceServer.bindTo(builder).build();
        api = new GroceryApi(builder, tokens, BASE, 3, Duration.ofMillis(1));
    }

    @Test
    void aWorkingCallSendsTheTokenAndReportsOneAttempt() {
        server.expect(requestTo(BASE + "/api/products"))
            .andExpect(header("Authorization", "Bearer token-one"))
            .andRespond(withSuccess("[{\"id\":1,\"name\":\"Milk\"}]", MediaType.APPLICATION_JSON));
        CallReport report = api.get("/api/products");
        assertThat(report.ok()).isTrue();
        assertThat(report.attempts()).isEqualTo(1);
        assertThat(report.data()).isNotNull();
        server.verify();
    }

    @Test
    void serverErrorsAreRetriedUntilTheLimit() {
        server.expect(ExpectedCount.times(3), requestTo(BASE + "/api/products"))
            .andRespond(withStatus(HttpStatus.SERVICE_UNAVAILABLE));
        CallReport report = api.get("/api/products");
        assertThat(report.ok()).isFalse();
        assertThat(report.status()).isEqualTo(503);
        assertThat(report.attempts()).isEqualTo(3);
        assertThat(report.error()).isEqualTo("server_error");
        server.verify();
    }

    @Test
    void aServerErrorFollowedBySuccessIsReportedAsSuccessWithTwoAttempts() {
        server.expect(ExpectedCount.once(), requestTo(BASE + "/api/products")).andRespond(withStatus(HttpStatus.BAD_GATEWAY));
        server.expect(ExpectedCount.once(), requestTo(BASE + "/api/products"))
            .andRespond(withSuccess("[]", MediaType.APPLICATION_JSON));
        CallReport report = api.get("/api/products");
        assertThat(report.ok()).isTrue();
        assertThat(report.attempts()).isEqualTo(2);
    }

    @Test
    void forbiddenIsNotRetried() {
        server.expect(ExpectedCount.once(), requestTo(BASE + "/api/inventory")).andRespond(withStatus(HttpStatus.FORBIDDEN));
        CallReport report = api.get("/api/inventory");
        assertThat(report.ok()).isFalse();
        assertThat(report.status()).isEqualTo(403);
        assertThat(report.attempts()).isEqualTo(1);
        assertThat(report.error()).isEqualTo("forbidden");
        assertThat(report.hint()).contains("role");
        verify(tokens, never()).forget();
        server.verify();
    }

    @Test
    void afterA401TheTokenIsRenewedExactlyOnce() {
        server.expect(ExpectedCount.times(2), requestTo(BASE + "/api/products")).andRespond(withStatus(HttpStatus.UNAUTHORIZED));
        CallReport report = api.get("/api/products");
        assertThat(report.ok()).isFalse();
        assertThat(report.status()).isEqualTo(401);
        assertThat(report.attempts()).isEqualTo(2);
        verify(tokens, times(1)).forget();
        verify(tokens, times(2)).current();
        server.verify();
    }

    @Test
    void aRefusedTokenRequestIsReportedWithoutCallingTheApi() {
        given(tokens.current()).willThrow(new OAuth2AuthorizationException(new OAuth2Error("invalid_client")));
        CallReport report = api.get("/api/products");
        assertThat(report.ok()).isFalse();
        assertThat(report.error()).isEqualTo("token_request_failed:invalid_client");
        assertThat(report.attempts()).isEqualTo(1);
        server.verify();
    }

    @Test
    void reportsNeverContainTheToken() {
        server.expect(requestTo(BASE + "/api/products")).andRespond(withStatus(HttpStatus.FORBIDDEN));
        CallReport report = api.get("/api/products");
        assertThat(report.toString()).doesNotContain("token-one");
        assertThat(tokens.current().toString()).doesNotContain("token-one");
    }
}
