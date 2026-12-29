package com.example.toolkit.webclient.api;

import java.math.BigDecimal;

/** A product as the API returns it. */
public record Product(long id, String name, BigDecimal price, int quantity) {
}
