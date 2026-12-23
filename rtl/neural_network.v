`timescale 1ns/1ps
// Features and parameter buses stay stable from acceptance through done.
module neural_network(input clk,reset,start,input [31:0] features,
    input [95:0] w1,b1,input [47:0] w2,input [63:0] b2,input [4:0] shift,
    output busy,output reg done,output [95:0] sums,output [23:0] hidden,
    output [63:0] logits,output prediction);
    localparam IDLE=0, HIDDEN=1, OUTPUT_LAYER=2;
    reg [1:0] state;
    wire first_done,last_done,first_busy,last_busy;
    wire [15:0] unused;
    assign busy = state != IDLE;
    dense_layer #(4,3) first(clk,reset,start && !busy,features,w1,b1,shift,
        first_busy,first_done,sums,hidden);
    // Only raw signed outputs are used for classification.
    dense_layer #(3,2) last(clk,reset,first_done,hidden,w2,b2,5'd0,
        last_busy,last_done,logits,unused);
    assign prediction = $signed(logits[63:32]) > $signed(logits[31:0]);
    always @(posedge clk) begin
        done <= 0;
        if(reset) state <= IDLE;
        else case(state)
            IDLE: if(start) state <= HIDDEN;
            HIDDEN: if(first_done) state <= OUTPUT_LAYER;
            OUTPUT_LAYER: if(last_done) begin
                done <= 1;
                state <= IDLE;
            end
            default: state <= IDLE;
        endcase
    end
endmodule
