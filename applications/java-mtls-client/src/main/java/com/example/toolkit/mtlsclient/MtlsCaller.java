package com.example.toolkit.mtlsclient;

import java.io.IOException;
import java.net.InetAddress;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.security.GeneralSecurityException;

import javax.net.ssl.KeyManager;
import javax.net.ssl.SSLContext;
import javax.net.ssl.SSLException;
import javax.net.ssl.TrustManager;

import org.springframework.boot.ssl.SslBundle;
import org.springframework.boot.ssl.SslBundles;
import org.springframework.stereotype.Component;

/**
 * Makes the HTTPS calls.
 *
 * <p>The certificates come from the Spring Boot SSL bundle "mtls" (see
 * application.yaml): a key store with the client's own certificate and
 * private key, and a trust store with the CA that signed the server
 * certificate. From them a Java {@link SSLContext} is built and given to the
 * JDK HTTP client.</p>
 *
 * <p>The JDK HTTP client always checks that the server certificate is signed
 * by a trusted CA and that it was issued for the host name in the address.
 * This class never switches those checks off. The "controlled failures" work
 * the other way round: they take something AWAY (the client certificate, the
 * trust in the demonstration CA, the right host name) and show that the
 * connection is then refused.</p>
 */
@Component
public class MtlsCaller {

    /** The demonstrations. */
    public enum Mode {
        /** Client certificate + trusted server + right host name: must work. */
        MUTUAL(true),
        /** No client certificate: the server must refuse. */
        NO_CLIENT_CERTIFICATE(false),
        /** The client trusts only the public CAs of the JDK, not the demonstration CA: the client must refuse. */
        UNTRUSTED_SERVER(false),
        /** The server is called by its IP address, which is not in its certificate: the client must refuse. */
        WRONG_HOST_NAME(false);

        private final boolean expectSuccess;

        Mode(boolean expectSuccess) {
            this.expectSuccess = expectSuccess;
        }

        public boolean expectSuccess() {
            return expectSuccess;
        }
    }

    static final String BUNDLE = "mtls";
    private static final String PATH = "/api/secure/hello";

    private final SslBundles bundles;
    private final MtlsClientProperties properties;

    public MtlsCaller(SslBundles bundles, MtlsClientProperties properties) {
        this.bundles = bundles;
        this.properties = properties;
    }

    public CallReport call(Mode mode) {
        long started = System.nanoTime();
        String target = properties.serverUrl() + PATH;
        try {
            URI server = URI.create(properties.serverUrl());
            if (mode == Mode.WRONG_HOST_NAME) {
                server = byAddress(server);
            }
            target = server + PATH;
            HttpClient client = HttpClient.newBuilder()
                .sslContext(sslContext(mode))
                .connectTimeout(properties.connectTimeout())
                .version(HttpClient.Version.HTTP_1_1)
                .build();
            HttpRequest request = HttpRequest.newBuilder(URI.create(target))
                .timeout(properties.readTimeout())
                .header("Accept", "application/json")
                .GET()
                .build();
            HttpResponse<String> response = client.send(request, HttpResponse.BodyHandlers.ofString());
            return answered(mode, target, response.statusCode(), response.body(), millisSince(started));
        }
        catch (InterruptedException exception) {
            Thread.currentThread().interrupt();
            return failed(mode, target, exception, millisSince(started));
        }
        catch (IOException | GeneralSecurityException | RuntimeException exception) {
            return failed(mode, target, exception, millisSince(started));
        }
    }

    /**
     * The Java SSL context for a demonstration.
     * Key managers = "what I show" (my certificate and key).
     * Trust managers = "whom I believe" (the CAs I accept).
     */
    private SSLContext sslContext(Mode mode) throws GeneralSecurityException {
        SslBundle bundle = bundles.getBundle(BUNDLE);
        KeyManager[] myCertificate = bundle.getManagers().getKeyManagers();
        TrustManager[] demonstrationCa = bundle.getManagers().getTrustManagers();
        SSLContext context = SSLContext.getInstance("TLS");
        switch (mode) {
            // Show nothing.
            case NO_CLIENT_CERTIFICATE -> context.init(null, demonstrationCa, null);
            // null = the JDK's built-in list of public CAs. The demonstration CA is not on it.
            case UNTRUSTED_SERVER -> context.init(myCertificate, null, null);
            default -> context.init(myCertificate, demonstrationCa, null);
        }
        return context;
    }

    /** The same server, addressed by IP. Server certificates of the demonstration contain DNS names only. */
    private static URI byAddress(URI server) throws IOException {
        String address = InetAddress.getByName(server.getHost()).getHostAddress();
        String host = address.contains(":") ? "[" + address + "]" : address;
        int port = server.getPort() > 0 ? server.getPort() : 443;
        return URI.create("https://" + host + ":" + port);
    }

    static CallReport answered(Mode mode, String target, int status, String body, long millis) {
        boolean success = status >= 200 && status < 300;
        if (mode.expectSuccess()) {
            String explanation = success
                    ? "Mutual TLS worked: the server proved its identity, accepted the client certificate and answered."
                    : (status == 403
                        ? "The TLS handshake worked, but the server does not have this certificate name on its guest list (APP_MTLS_ALLOWED_CLIENTS)."
                        : "The TLS handshake worked, but the server answered with status " + status + ".");
            return new CallReport(mode.name(), target, true, true, success, status, millis, body, null, explanation);
        }
        // A controlled failure that got an answer: the protection did NOT work.
        return new CallReport(mode.name(), target, false, true, false, status, millis, null, null,
                "PROBLEM: this call should have been refused, but an HTTP answer arrived. " + switch (mode) {
                    case NO_CLIENT_CERTIFICATE -> "The server does not insist on a client certificate (server.ssl.client-auth must be 'need').";
                    case UNTRUSTED_SERVER -> "The server certificate is signed by a public CA, or the JDK trust store contains the demonstration CA.";
                    case WRONG_HOST_NAME -> "The server certificate contains the IP address as a name, so this is not a wrong name here.";
                    default -> "";
                });
    }

    static CallReport failed(Mode mode, String target, Exception exception, long millis) {
        String error = exception.getClass().getSimpleName() + ": " + String.valueOf(exception.getMessage());
        boolean tls = isTlsRefusal(exception);
        if (mode.expectSuccess()) {
            return new CallReport(mode.name(), target, true, false, false, 0, millis, null, error, tls
                    ? "The TLS handshake failed. Check: the client certificate and key belong together and are signed by the CA "
                        + "the server trusts; the CA file is the one that signed the SERVER certificate; the host name in the "
                        + "address is in the server certificate; nothing has expired (validate-certificate-chain, verify-certificate-san)."
                    : "The server could not be reached. Check that java-mtls-server is running, the address and the port "
                        + "(get-java-application-status --name java-mtls-server), and that the certificate files exist.");
        }
        return new CallReport(mode.name(), target, false, false, tls, 0, millis, null, error, tls
                ? "Refused, as it must be. " + switch (mode) {
                    case NO_CLIENT_CERTIFICATE -> "Without a client certificate the server ends the handshake.";
                    case UNTRUSTED_SERVER -> "A client that does not trust the demonstration CA does not accept the server certificate.";
                    case WRONG_HOST_NAME -> "The server certificate was not issued for this address, so the client stops (host name verification).";
                    default -> "";
                }
                : "The call failed, but not clearly because of TLS, so this demonstration proves nothing. "
                    + "Check that the server is reachable first (run the normal call).");
    }

    /**
     * Is this exception a refusal by the TLS layer? With TLS 1.3 a server that
     * misses the client certificate may simply close the connection right
     * after the handshake; the HTTP client then reports that no bytes arrived.
     */
    static boolean isTlsRefusal(Throwable exception) {
        for (Throwable cause = exception; cause != null; cause = cause.getCause()) {
            if (cause instanceof SSLException || cause instanceof java.security.cert.CertificateException) {
                return true;
            }
            String message = cause.getMessage();
            if (cause instanceof IOException && message != null
                    && (message.contains("received no bytes") || message.contains("Connection reset")
                        || message.contains("closed"))) {
                return true;
            }
            if (cause.getCause() == cause) {
                break;
            }
        }
        return false;
    }

    private static long millisSince(long startedNanos) {
        return (System.nanoTime() - startedNanos) / 1_000_000;
    }
}
