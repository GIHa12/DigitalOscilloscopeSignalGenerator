module frequency_measure(
	 input           clk         ,
    input           rst_n       ,
    input           en          ,
    input   [7:0]   adc_data    ,
    input           adc_done    ,
	 
    output  [31:0]  fx          ,
    output          done               
);

parameter F24MHz = 32'd24_000_000;

parameter IDLE = 6'b00_0001;
parameter STATE1 = 6'b00_0010;
parameter STATE2 = 6'b00_0100;
parameter STATE3 = 6'b00_1000;
parameter STATE4 = 6'b01_0000;
parameter DONE = 6'b10_0000;

reg [5:0]   state_curr;
reg [5:0]   state_next;

wire        adc_digtal;
reg [31:0]  cnt_adc_digtal;
wire [31:0] div_b;

wire        div_en;
wire        div_done_w;
wire        bcd_done;

always@(posedge clk or negedge rst_n)
begin
    if(!rst_n)	begin
        state_curr <= IDLE;
    end
    else	begin
        state_curr <= state_next;
    end
end

always@(*)
begin
    if(!rst_n)	begin
        state_next <= IDLE;
    end
    else	begin
        case (state_curr)
            IDLE : state_next <= (adc_done)?STATE1:IDLE;				  //TODO:后续再改为使用en使能
            STATE1 : state_next <= (!adc_digtal)?STATE2:STATE1;     //检测到<0
            STATE2 : state_next <= (adc_digtal)?STATE3:STATE2;      //检测到首次从<0转到>0的时候
            STATE3 : state_next <= (!adc_digtal)?STATE4:STATE3;     //state3状态下统计高电平(>0)的持续时间
            STATE4 : state_next <= (bcd_done)?DONE:STATE4;
            DONE : state_next <= IDLE;
            default: state_next <= IDLE;
        endcase
    end
end

assign adc_digtal = (adc_data[7])?1'b1:1'b0;  //目前通过简单的中值判断高低电平>128（伪零点?）

//state3阶段持续检测高电平持续时间
always@(posedge clk or negedge rst_n)
begin
    if(!rst_n)	begin
        cnt_adc_digtal <= 32'd0;
    end
    else if(state_curr == STATE3 && adc_digtal)	begin
        cnt_adc_digtal <= cnt_adc_digtal + 1'b1;
    end
    else if (state_curr == STATE1)begin
        cnt_adc_digtal <= 32'd0;
    end
    else begin
        cnt_adc_digtal <= cnt_adc_digtal;
    end
end

//假设高电平半周持续时间和低电平半周持续时间相等，因此此处乘以二
assign div_b = (cnt_adc_digtal << 1);   

assign div_en = (state_curr == STATE4)?1'b1:1'b0;//第四个状态下使能计算信号频率
wire [31:0] shang;
reg [31:0] temp;
wire [31:0] bcd_code;

always@(posedge clk)begin
    temp <= (div_done_w)?shang:temp;
end


//信号频率为：f = 24MHz/(2*cnt_adc_digtal)
div32 	u_div32(
.clk				(clk		),
.rst_n			(rst_n		),
.start			(div_en     ),
.a					(F24MHz     ),
.b 				(div_b   ),
.done				(div_done_w	),
.yshang			(shang      ),
.yyushu			()
);

bin_to_bcd u_bin_to_bcd(
    .clk        (clk        ),
    .rst_n      (rst_n      ),
    .en         (div_done_w ),
    .bin_code   (temp       ),
    .done       (bcd_done   ),
    .bcd_code   (bcd_code   )
);

assign done = (state_curr == DONE)? 1'b1:1'b0;

assign fx = bcd_code; //只有四位？


endmodule
