module ring_pads(
    input clk, reset, input [47:0] pair_word, input pair_valid,
    input [23:0] pair_index, input [31:0] ctl_word, input ctl_valid,
    output ctl_ready, output reg [31:0] reply_word,
    output reg reply_valid,input reply_ready,
    output reg [47:0] wave_word, output reg wave_valid,input wave_ready
);
    reg [47:0] before[0:127],after[0:127];
    reg [47:0] sample,last0,last1;
    reg [23:0] selected;
    reg wr;
    assign ctl_ready=reply_ready || !reply_valid;
    always @(posedge clk) begin
         if(reset) begin
             selected<=0; sample<=0; wr<=0; reply_word<=0; reply_valid<=0;
             wave_word<=0; wave_valid<=0;
         end else begin
             wr<=pair_valid;
             if(pair_valid) begin
                 selected<=pair_index; sample<=pair_word;
             end
             if(ctl_valid && ctl_ready) begin
                 reply_valid<=1; reply_word<=ctl_word^{8'h0,selected};
             end else if(reply_ready) reply_valid<=0;
             if(wave_ready || !wave_valid) begin
                 wave_valid<=!wr;
                 wave_word<=last0 ^ last1;
             end
         end
         if(wr && !selected[7]) before[selected[6:0]]<=sample;
         else last0<=before[selected[6:0]];
         if(wr && selected[7]) after[selected[6:0]]<=sample;
         else last1<=after[selected[6:0]];
    end
endmodule
