package com.example.toolkit.webclient;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

/**
 * java-web-client: a web application people sign in to.
 *
 * <p>Think of a school with a front office. The application is a classroom:
 * it does not check passports itself. It sends you to the front office
 * (Keycloak), which knows you and hands you a hall pass (tokens). With the
 * pass the classroom lets you in, and the pass also opens the library next
 * door (the API) - you do not have to show your passport again.</p>
 */
@SpringBootApplication
@ConfigurationPropertiesScan
public class WebClientApplication {

    public static void main(String[] args) {
        SpringApplication.run(WebClientApplication.class, args);
    }
}
