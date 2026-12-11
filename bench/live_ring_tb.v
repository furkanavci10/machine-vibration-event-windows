`timescale 1ns/1ps
module live_ring_tb;
    reg clk=0, probe_valid=0, read_valid=0, read_ready=1;
    reg sample_ack=0, link=1, old_reader=0, cancel_other=0;
    reg [23:0] source_index=0, reply_index=24'h000864;
    reg [47:0] source_word=0, reply_word=48'h891c73519284, original_word=0;
    reg [31:0] receipt_key=32'h6601270a;
    integer t=0,mode,age,old_seen=-1,new_alias=-1,old_delivery=-1, ack_attempt=-1;
    integer replay=-1,after_cancel=-1,release_seen=-1, old_destroyed=-1, filled=0, missed_ack=0;
    always #7.575 clk=~clk;
    always @(posedge clk) begin
        t=t+1;
        if(probe_valid) begin
            filled=filled+1;
            if(source_index==24'h000864) begin old_seen=t; original_word=source_word; end
            if(source_index==24'h000964) begin
                if(!old_reader || old_seen<0) $finish_and_return(2);
                new_alias=t;
            end
        end
        if(read_valid && read_ready) begin
            if(reply_index!==24'h000864 || reply_word!==original_word) $finish_and_return(3);
            if(old_delivery<0) old_delivery=t;
            else replay=t;
        end
        if(sample_ack && read_ready && !link) begin
            ack_attempt=t; missed_ack=missed_ack+1;
        end
        if(sample_ack && read_ready && link) begin
            if(receipt_key!==32'h6601270a || replay<0) $finish_and_return(4);
            release_seen=t;
        end
        if(cancel_other) after_cancel=t;
    end
    initial begin
        if(!$value$plusargs("ring=%d",mode)) $finish_and_return(1);
        for(age=0;age<=280;age=age+1) begin
            @(negedge clk);
            source_index=24'h000850+age;
            source_word=source_index==24'h000864 ? 48'h891c73519284 : {source_index,24'h735192};
            probe_valid=1;
            @(negedge clk);
            probe_valid=0;
            old_reader=age>=36 && age<280;
            read_valid=age==233 || age==278;
            read_ready=1;
            link=!(mode==2 && age>=237 && age<=270);
            cancel_other=age==276;
            sample_ack=(mode==2 && age==242) || age==279;
            @(negedge clk);
            sample_ack=0; read_valid=0; cancel_other=0;
        end
        @(negedge clk);
        sample_ack=0; cancel_other=0;
        if(filled!=281 || old_seen<0 || !(old_seen<old_delivery && old_delivery<new_alias &&
           new_alias<after_cancel && after_cancel<replay && replay<release_seen) ||
           (mode==2 ? missed_ack!=1 || ack_attempt<=old_delivery : missed_ack!=0))
             $finish_and_return(5);
        $display("ring case=%0d samples=%0d original_index=%0d first_old_delivery=%0d same_low_new=%0d dropped_consume=%0d other_cancel=%0d replay_old=%0d release_seen=%0d",
        mode,filled,old_seen,old_delivery,new_alias,missed_ack,after_cancel,replay,release_seen);
        $finish;
    end
endmodule
