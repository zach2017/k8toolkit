package com.example.toolkit.apiserver.product;

import java.math.BigDecimal;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/**
 * What a caller sends to create or change a product. Every field is checked
 * before it is used: never trust input, even from a signed-in user.
 */
public record ProductRequest(
        @NotBlank @Size(max = 80) String name,
        @NotNull @DecimalMin("0.00") @Digits(integer = 6, fraction = 2) BigDecimal price,
        @NotNull @Min(0) @Max(1_000_000) Integer quantity) {
}
