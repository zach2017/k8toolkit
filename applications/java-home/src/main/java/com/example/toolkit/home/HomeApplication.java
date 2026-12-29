package com.example.toolkit.home;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

/**
 * java-home: the public front door of the demonstration.
 *
 * <p>Think of the entrance hall of a school: everybody may walk in and read the
 * signs. The signs point to the rooms that need a pass (the other
 * applications). Nothing secret is kept in the hall itself.</p>
 */
@SpringBootApplication
@ConfigurationPropertiesScan
public class HomeApplication {

    public static void main(String[] args) {
        SpringApplication.run(HomeApplication.class, args);
    }
}
