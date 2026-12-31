import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;

import java.io.IOException;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.Executors;

/**
 * School Store - a tiny web app for the Kubernetes lab.
 *
 * Every time someone visits, it answers with ONE line that tells you:
 *   - today's special          (comes from a ConfigMap)
 *   - which app version        (v17, v21 or v25)
 *   - which Java it runs on    (17, 21 or 25)
 *   - which pod answered       (the cashier)
 *   - which node the pod is on (the classroom)
 *
 * The code is the same for Java 17, 21 and 25. Only the image changes.
 */
public class SchoolStore {

    public static void main(String[] args) throws IOException {
        String javaFull = Runtime.version().toString();
        int javaMajor = Runtime.version().feature();

        // "java SchoolStore --check" is a quick taste test used while the
        // image is built. If the web server parts are missing, the build
        // fails right away instead of the app crashing later in the cluster.
        if (args.length > 0 && args[0].equals("--check")) {
            HttpServer.create().stop(0);
            System.out.println("Self-check passed on Java " + javaFull);
            return;
        }

        int port = Integer.parseInt(env("PORT", "8080"));
        String special = env("TODAYS_SPECIAL", "Apples");
        String version = env("APP_VERSION", "dev");
        String pod = env("HOSTNAME", "unknown-pod");
        String node = env("NODE_NAME", "unknown-node");

        String answer = "Welcome to the School Store!"
                + " | special=" + special
                + " | version=" + version
                + " | java=" + javaMajor + " (" + javaFull + ")"
                + " | pod=" + pod
                + " | node=" + node
                + "\n";

        HttpServer server = HttpServer.create(new InetSocketAddress(port), 0);
        server.createContext("/healthz", exchange -> send(exchange, "ok\n"));
        server.createContext("/", exchange -> send(exchange, answer));
        server.setExecutor(Executors.newFixedThreadPool(8));

        // When Kubernetes says "time to stop", serve the shoppers already
        // in line, then close - like a cashier finishing the last customers
        // before turning off the lane light.
        Runtime.getRuntime().addShutdownHook(new Thread(() -> {
            System.out.println("Closing the store nicely...");
            server.stop(3);
        }));

        server.start();
        System.out.println("School Store " + version + " is open on port " + port
                + " (Java " + javaFull + ")");
    }

    private static void send(HttpExchange exchange, String text) throws IOException {
        byte[] body = text.getBytes(StandardCharsets.UTF_8);
        exchange.getResponseHeaders().set("Content-Type", "text/plain; charset=utf-8");
        exchange.sendResponseHeaders(200, body.length);
        try (OutputStream out = exchange.getResponseBody()) {
            out.write(body);
        }
    }

    private static String env(String name, String fallback) {
        String value = System.getenv(name);
        return (value == null || value.isEmpty()) ? fallback : value;
    }
}
