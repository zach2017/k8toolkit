package com.example.toolkit.apiserver.product;

import java.math.BigDecimal;

/**
 * One product on the shelf.
 *
 * @param id       number of the product
 * @param name     name, for example "Milk"
 * @param price    price of one piece
 * @param quantity pieces in stock
 */
public record Product(long id, String name, BigDecimal price, int quantity) {
}
