package com.example.toolkit.mtlsclient;

import java.time.Duration;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * Settings of the client (prefix {@code app.mtls}).
 *
 * @param serverUrl      HTTPS address of java-mtls-server; its host name must be in the server certificate
 * @param connectTimeout how long to wait for the connection
 * @param readTimeout    how long to wait for the answer
 */
@ConfigurationProperties(prefix = "app.mtls")
public record MtlsClientProperties(String serverUrl, Duration connectTimeout, Duration readTimeout) {
}
