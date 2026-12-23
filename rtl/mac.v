`timescale 1ns/1ps
module mac(input clk, reset, enable, input signed [7:0] a,b,
           output reg signed [31:0] acc);
    // Keep both sign bits through multiplication and addition.
    wire signed [15:0] product = a * b;
    wire signed [31:0] extended_product = {{16{product[15]}},product};
    always @(posedge clk)
        if (reset) acc <= 0;
        else if (enable) acc <= acc + extended_product;
endmodule
