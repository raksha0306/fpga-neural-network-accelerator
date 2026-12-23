`timescale 1ns/1ps
// Caller keeps operands stable until done. Lane zero is least significant.
module neuron #(parameter N=4)(
    input clk,reset,start, input [8*N-1:0] features,weights,
    input signed [31:0] bias, output reg busy,done,
    output reg signed [31:0] value);
    reg [2:0] index;
    wire signed [7:0] a = features[index*8 +: 8];
    wire signed [7:0] b = weights[index*8 +: 8];
    wire signed [31:0] acc;
    wire accept = start && !busy;
    mac unit(clk,reset || accept,busy && index < N,a,b,acc);
    always @(posedge clk) begin
        done <= 0;
        if (reset) begin
            busy <= 0;
            index <= 0;
            value <= 0;
        end else if (accept) begin
            busy <= 1;
            index <= 0;
        end else if (busy) begin
            // Wait one edge so the last product is visible in acc.
            if (index == N) begin
                value <= acc + bias;
                busy <= 0;
                done <= 1;
            end
            else index <= index + 1;
        end
    end
endmodule
