`timescale 1ns/1ps
module relu(input signed [31:0] x, output signed [31:0] y);
    assign y = x[31] ? 32'sd0 : x;
endmodule

// Input has already passed through ReLU. Shift is in 0..30.
module requant(input [31:0] x, input [4:0] shift, output [7:0] y);
    wire [32:0] half_step = shift == 0 ? 0 : (33'd1 << (shift-1));
    wire [32:0] rounded = ({1'b0,x} + half_step) >> shift;
    assign y = rounded > 127 ? 8'd127 : rounded[7:0];
endmodule
