`timescale 1ns/1ps
// One neuron reused across M rows. Hold the buses stable while busy.
module dense_layer #(parameter N=4,M=3)(
    input clk,reset,start, input [8*N-1:0] features,
    input [8*N*M-1:0] weights, input [32*M-1:0] biases,
    input [4:0] shift, output reg busy,done,
    output reg [32*M-1:0] sums, output reg [8*M-1:0] activated);
    reg [1:0] row;
    reg launch;
    wire complete, working;
    wire signed [31:0] value,positive;
    wire [7:0] scaled;
    neuron #(N) engine(clk,reset,launch,features,
        weights[row*N*8 +: N*8],biases[row*32 +: 32],working,complete,value);
    relu activation(value,positive);
    requant scaler(positive,shift,scaled);
    always @(posedge clk) begin
        launch <= 0;
        done <= 0;
        if(reset) begin
            row <= 0;
            busy <= 0;
            sums <= 0;
            activated <= 0;
        end else if(start && !busy) begin
            busy <= 1;
            row <= 0;
            launch <= 1;
        end else if(busy && complete) begin
            sums[row*32 +: 32] <= value;
            activated[row*8 +: 8] <= scaled;
            if(row == M-1) begin
                done <= 1;
                busy <= 0;
            end else begin
                row <= row + 1;
                launch <= 1;
            end
        end
    end
endmodule
