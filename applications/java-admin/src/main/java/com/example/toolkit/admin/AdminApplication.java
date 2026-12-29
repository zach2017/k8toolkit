package com.example.toolkit.admin;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

/**
 * java-admin: pages for administrators only.
 *
 * <p>Think of the staff room of a school. The door has the same lock as every
 * classroom (sign in at Keycloak), but only a pass that says "admin" opens it.
 * Everybody else is told politely that the room is not for them - and the
 * attempt is written into the visitor book (the security events).</p>
 */
@SpringBootApplication
@ConfigurationPropertiesScan
public class AdminApplication {

    public static void main(String[] args) {
        SpringApplication.run(AdminApplication.class, args);
    }
}
