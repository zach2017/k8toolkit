package com.example.toolkit.home;

import static org.hamcrest.Matchers.containsString;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

/** The landing page is public, everything else is refused. */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class HomePageTests {

    @Autowired
    private MockMvc mvc;

    @Test
    void homePageIsPublicAndOffersSignIn() throws Exception {
        mvc.perform(get("/"))
            .andExpect(status().isOk())
            .andExpect(content().string(containsString("Sign in")))
            .andExpect(content().string(containsString("https://app.demo.local/profile")));
    }

    @Test
    void stylesAndScriptsArePublic() throws Exception {
        mvc.perform(get("/css/toolkit.css")).andExpect(status().isOk());
        mvc.perform(get("/js/toolkit.js")).andExpect(status().isOk());
        mvc.perform(get("/favicon.svg")).andExpect(status().isOk());
    }

    @Test
    void unknownAddressesAreRefused() throws Exception {
        mvc.perform(get("/internal/settings")).andExpect(status().isForbidden());
    }

    @Test
    void changingRequestsAreRefused() throws Exception {
        mvc.perform(post("/")).andExpect(status().isForbidden());
    }

    @Test
    void pageOnlyAllowsPackagedStylesAndScripts() throws Exception {
        mvc.perform(get("/"))
            .andExpect(header().string("Content-Security-Policy", containsString("default-src 'self'")))
            .andExpect(header().string("X-Frame-Options", "DENY"));
    }

    @Test
    void gatewayUserHeaderIsIgnoredUnlessSwitchedOn() throws Exception {
        mvc.perform(get("/").header("X-Auth-Request-Preferred-Username", "mallory"))
            .andExpect(status().isOk())
            .andExpect(content().string(org.hamcrest.Matchers.not(containsString("mallory"))));
    }
}
