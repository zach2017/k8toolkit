package com.example.toolkit.apiserver;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

/**
 * java-api-server: a small grocery store API.
 *
 * <p>The API is the stock room of the store. It has no shop window and no
 * cashier who asks for your name. Whoever knocks must already hold a visitor
 * badge (an access token from Keycloak). The API checks the badge - is it
 * genuine, is it for this store, is it still valid, which doors does it open -
 * and answers or refuses.</p>
 */
@SpringBootApplication
@ConfigurationPropertiesScan
public class ApiServerApplication {

    public static void main(String[] args) {
        SpringApplication.run(ApiServerApplication.class, args);
    }
}
