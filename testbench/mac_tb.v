`timescale 1ns/1ps
module mac_tb;
    reg clk=0,reset,enable;
    reg signed [7:0] a,b;
    wire signed [31:0] acc;
    mac dut(clk,reset,enable,a,b,acc);
    always #5 clk=~clk;
    task check;
        input r,e;
        input signed [7:0] x,y;
        input signed [31:0] expected;
        begin
            reset=r; enable=e; a=x; b=y;
            @(posedge clk); #1;
            if(acc !== expected) $fatal(1,"acc=%d expected=%d",acc,expected);
        end
    endtask
    initial begin
        $dumpfile("waveforms/mac.vcd"); $dumpvars(0,mac_tb);
        check(1,1,3,4,0);
        check(0,1,3,4,12);
        check(0,1,-2,5,2);
        check(0,1,0,7,2);
        check(0,0,9,9,2);
        check(0,1,-128,-128,16386);
        check(0,1,-128,127,130);
        check(0,1,127,127,16259);
        check(1,0,0,0,0);
        $display("PASS mac 9"); $finish;
    end
endmodule
