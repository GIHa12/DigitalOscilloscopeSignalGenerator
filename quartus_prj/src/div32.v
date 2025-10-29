module div32(
    input clk,rst_n,
    input start,
    input [31:0] a, 
    input [31:0] b,
    output done,
    output [31:0] yshang,
    output [31:0] yyushu
); 

//使用迭代二进制长除法实现32位的除法器
reg[63:0] temp_a;
reg[63:0] temp_b;
reg[5:0] cnt;

reg start_last;
wire start_flag_w;

reg [3:0]   state_c;
parameter IDLE = 4'b1111;
parameter INIT = 4'b0001;
parameter CAL1 = 4'b0010;
parameter CAL2 = 4'b0100;
parameter DONE = 4'b1000;
 
always@(posedge clk or negedge rst_n)
begin
    if(!rst_n)	begin
        start_last <= 1'b0;
    end
    else	begin
        start_last <= start;
    end
end

assign start_flag_w = (~start_last)&(start);

always@(posedge clk or negedge rst_n)
begin
    if(!rst_n)	begin
        state_c <= IDLE;
    end
    else	begin
        case (state_c)
            IDLE :  state_c <= (start_flag_w)?INIT:IDLE;
            INIT :  state_c <= CAL1;
            CAL1 :  state_c <= CAL2;
            CAL2 :  state_c <= (cnt == 6'd31)?DONE:CAL1;  //CAL1和CAL2交叉计算
            DONE :  state_c <= IDLE;
            default: state_c <= IDLE;
        endcase
    end
end
//------------------------------------------------
always @(posedge clk or negedge rst_n)begin
    if(!rst_n) cnt <= 6'd0;
    else if (state_c == INIT) cnt <= 6'd0;
    else if (state_c == CAL2) cnt <= cnt + 1;
    else    cnt <= cnt;
end
//------------------------------------------------    
assign done = (state_c == DONE)?1'b1:1'b0;
//------------------------------------------------
always @ (posedge clk or negedge rst_n)begin
    if(!rst_n) begin
        temp_a <= 64'h0;
        temp_b <= 64'h0;
    end
    else begin
        case (state_c)
            IDLE:  begin
                temp_a <= 64'h0;
                temp_b <= 64'h0;
            end
            INIT:   begin
                temp_a <= {32'h00000000,a}; //除数
                temp_b <= {b,32'h00000000}; //被除数
            end
            CAL1:   begin
                temp_a <= temp_a << 1;
            end
            CAL2:   begin
                if (temp_a[63:32] > temp_b[63:32]) begin  //copilot建议改为>=
                    temp_a <= temp_a -temp_b + 1;
                end
                else temp_a <= temp_a;
            end
            default: begin
                temp_a <= temp_a;
                temp_b <= temp_b;
            end
        endcase
    end
end
 
assign yshang = temp_a[31:0];       //前32位为商
assign yyushu = temp_a[63:32];      //后32位为余数
endmodule
