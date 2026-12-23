`timescale 1ns/1ps
module dense_layer_tb;
    reg clk=0,reset=1,start=0;
    reg [31:0] inputs [0:23];
    reg [95:0] w1 [0:0], b1 [0:0], sums [0:23];
    reg [7:0] shift [0:0];
    reg [23:0] hidden [0:23];
    wire busy,done;
    wire [95:0] actual_sums;
    wire [23:0] actual_hidden;
    integer i,cycles,fd;
    dense_layer dut(clk,reset,start,inputs[i],w1[0],b1[0],shift[0][4:0],busy,done,actual_sums,actual_hidden);
    always #5 clk=~clk;
    initial #30000 $fatal(1,"timeout");
    initial begin
        $dumpfile("waveforms/dense_layer.vcd"); $dumpvars(0,dense_layer_tb);
        $readmemh("weights/inputs.mem",inputs);
        $readmemh("weights/w1.mem",w1);
        $readmemh("weights/b1.mem",b1);
        $readmemh("weights/shift.mem",shift);
        $readmemh("weights/sums.mem",sums);
        $readmemh("weights/hidden.mem",hidden);
        
        i=0;
        @(negedge clk); reset=0; start=1;
        @(negedge clk); start=0;
        repeat(3) @(negedge clk);
        reset=1;
        @(negedge clk);
        if(busy!==0 || done!==0) $fatal(1,"reset");
        reset=0;
        for(i=0;i<24;i=i+1) begin
            start=1;
            @(negedge clk); start=0; cycles=0;
            while(done!==1) begin
                if(busy!==1) $fatal(1,"busy dropped");
                start=(cycles==2); // ignored during computation
                @(negedge clk); cycles=cycles+1;
            end
            if(busy!==0 || actual_sums!==sums[i] || actual_hidden!==hidden[i]
                || ^actual_sums===1'bx || ^actual_hidden===1'bx)
                $fatal(1,"sample %d sums %h vs %h hidden %h vs %h",i,actual_sums,sums[i],actual_hidden,hidden[i]);
            
            @(negedge clk);
            if(done!==0) $fatal(1,"done held");
        end
        
        $display("PASS dense_layer 24 cycles=%d",cycles); $finish;
    end
endmodule
