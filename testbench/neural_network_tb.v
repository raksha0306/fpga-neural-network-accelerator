`timescale 1ns/1ps
module neural_network_tb;
    reg clk=0,reset=1,start=0;
    reg [31:0] inputs [0:23];
    reg [95:0] w1 [0:0], b1 [0:0], sums [0:23];
    reg [7:0] shift [0:0];
    reg [23:0] hidden [0:23];
    wire busy,done;
    wire [95:0] actual_sums;
    wire [23:0] actual_hidden;
    integer i,cycles,fd;
    reg [47:0] w2 [0:0];
    reg [63:0] b2 [0:0], logits [0:23];
    reg [7:0] classes [0:23];
    wire [63:0] actual;
    wire prediction;
    neural_network dut(clk,reset,start,inputs[i],w1[0],b1[0],w2[0],b2[0],
        shift[0][4:0],busy,done,actual_sums,actual_hidden,actual,prediction);
    always #5 clk=~clk;
    initial #30000 $fatal(1,"timeout");
    initial begin
        $dumpfile("waveforms/neural_network.vcd"); $dumpvars(0,neural_network_tb);
        $readmemh("weights/inputs.mem",inputs);
        $readmemh("weights/w1.mem",w1);
        $readmemh("weights/b1.mem",b1);
        $readmemh("weights/shift.mem",shift);
        $readmemh("weights/sums.mem",sums);
        $readmemh("weights/hidden.mem",hidden);
        $readmemh("weights/w2.mem",w2);
        $readmemh("weights/b2.mem",b2);
        $readmemh("weights/logits.mem",logits);
        $readmemh("weights/classes.mem",classes);
        fd=$fopen("results/rtl.csv","w");
        if(!fd) $fatal(1,"cannot create CSV");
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
            if(actual!==logits[i] || prediction!==classes[i][0] || ^actual===1'bx)
                $fatal(1,"sample %d logits %h vs %h",i,actual,logits[i]);
            $fdisplay(fd,"%0d,%0d,%0d,%0d,%0d",i,$signed(actual[31:0]),
                $signed(actual[63:32]),prediction,cycles);
            @(negedge clk);
            if(done!==0) $fatal(1,"done held");
        end
        $fclose(fd);
        $display("PASS neural_network 24 cycles=%d",cycles); $finish;
    end
endmodule
