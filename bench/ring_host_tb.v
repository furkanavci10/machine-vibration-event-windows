`timescale 1ns/1ps
module ring_host_tb;
    reg clk=0,reset=1,valid=0,reply=0,link=1;
    reg [31:0] data=0,reply_word=0;
    wire seen,ready;
    wire [31:0] digest;
    wire [2:0] index;
    reg [31:0] cmds[0:55], replies[0:55], cap[0:7];
    integer t=0,idx=0,i,mode,drop=0,old_open=-1,tail=-1,local_disk=-1;
    integer orig=-1,recover=-1,cancel=-1,receipt=-1,reused=-1,reqs=0;
    bridge_probe dut(clk,reset,valid,ready,data,seen,digest,index);
    always #7.57 clk=~clk;
    always @(posedge clk) begin
        t=t+1;
        if(seen) reqs=reqs+1;
        if(reply && !link) drop=drop+1;
        if(reply && link) begin
            cap[idx]=reply_word;
            idx=idx+1;
            if(idx==8) begin
                if(cap[1]!==6 || cap[0][11:8]!==3) $finish_and_return(2);
                case(cap[2])
                  201: if(cap[3]==32'h6601270a && cap[4]==32'h864) old_open=t;
                  202: if(cap[3]==32'h6601270a && cap[4]==31 && cap[0][15]) tail=t;
                  203: if(cap[3]==32'h6601270a && cap[5]==202 && local_disk>tail) orig=t;
                  204: if(cap[3]==32'h6601270a && cap[5]==203) recover=t;
                  205: if(cap[3]==32'h6601270b && cap[0][7:0]==8'h86) cancel=t;
                  206: if(cap[3]==32'h6601270a && cap[5]==203) receipt=t;
                  207: if(cap[3]==32'h6601270c && cap[4]==32'h964) reused=t;
                  default: $finish_and_return(3);
                endcase
                idx=0;
            end
        end
    end
    task command;
        input integer n;
        integer k;
        begin
            for(k=0;k<8;k=k+1) begin
                @(negedge clk); valid=1; data=cmds[8*n+k];
            end
            @(negedge clk); valid=0;
        end
    endtask
    task response;
        input integer n;
        integer k;
        begin
            for(k=0;k<8;k=k+1) begin
                @(negedge clk); reply=1; reply_word=replies[8*n+k];
            end
            @(negedge clk); reply=0;
        end
    endtask
    initial begin
        if(!$value$plusargs("host=%d",mode)) $finish_and_return(1);
        $readmemh("build/ring-host.mem",cmds);
        $readmemh("data/ring-replies.mem",replies);
        repeat(3) @(negedge clk); reset=0;
        for(i=0;i<7;i=i+1) begin
            if(i==2) begin
                repeat(5) @(negedge clk); local_disk=t;
            end
            command(i);
            if(mode==2 && i==2) link=0;
            response(i);
            if(mode==2 && i==2) begin
                if(drop!=8 || orig!=-1) $finish_and_return(4);
                repeat(12) @(negedge clk); link=1;
            end
        end
        if(reqs!=7 || !(old_open<tail && tail<local_disk && local_disk<recover &&
             recover<cancel && cancel<receipt && receipt<reused) ||
           (mode==1 ? (orig<=local_disk || drop!=0) : orig!=-1)) $finish_and_return(5);
        $display("ring host case=%0d opened=%0d block_last=%0d local_durable=%0d dropped_reply_words=%0d commit_reply=%0d old_commit_requery=%0d other_cancel=%0d receipt_ack=%0d same_low_new=%0d",
            mode,old_open,tail,local_disk,drop,orig,recover,cancel,receipt,reused);
        $finish;
    end
endmodule
