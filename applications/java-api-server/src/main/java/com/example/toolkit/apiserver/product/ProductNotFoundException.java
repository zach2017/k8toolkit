package com.example.toolkit.apiserver.product;

/** Thrown when a product number does not exist. Becomes HTTP 404. */
public class ProductNotFoundException extends RuntimeException {

    private static final long serialVersionUID = 1L;

    public ProductNotFoundException(long id) {
        super("There is no product with the number " + id + ".");
    }
}
