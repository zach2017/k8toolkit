package com.example.toolkit.serviceclient;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

/**
 * java-service-client: a program that signs in by itself.
 *
 * <p>No person, no browser, no password prompt. Think of the delivery truck
 * of a grocery store: the driver does not queue at the customer entrance. The
 * truck has its own delivery pass (client id and client secret), shows it at
 * the office (Keycloak), gets a day ticket (access token) and uses the goods
 * entrance (the API). When the ticket runs out, the truck simply fetches a
 * new one.</p>
 */
@SpringBootApplication
@ConfigurationPropertiesScan
public class ServiceClientApplication {

    public static void main(String[] args) {
        SpringApplication.run(ServiceClientApplication.class, args);
    }
}
