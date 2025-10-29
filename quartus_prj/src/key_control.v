module key_control
(
	input wire				sys_clk		,
	input	wire				sys_rst_n	,
	input wire  [1:0]		key			, //一个控制波形，一个控制频率
	
	output reg	[3:0]		wave_select	,
	output reg	[31:0] 	f_ctrl
);

//parameter define
parameter   sin_wave    =   4'b0001,    //正弦波
            squ_wave    =   4'b0010,    //方波
            tri_wave    =   4'b0100,    //三角波
            saw_wave    =   4'b1000;    //锯齿波

parameter   fre_1Hz    	=   32'd86,   
            fre_100Hz   =   32'd8590,   
            fre_1KHz    =   32'd85899,    
            fre_10KHz   =   32'd858993,
				fre_50KHz   =   32'd4294967, 
				fre_100KHz  =   32'd8589934, 
				fre_1MHz    =   32'd85899346, 
				fre_10MHz   =   32'd858993459;
				
				
parameter   CNT_MAX =   20'd999_999;    //计数器计数最大值

//wire define
wire            key1    ;   //按键1，控制选择频率
wire            key0    ;   //按键0,控制选择波形


//reg define
//波形选择寄存器
reg [1:0] key0_cnt; // 00:0001，01:0010，10:0100，11:1000，
//频率选择寄存器
reg [2:0] key1_cnt; // 0:1Hz，1:100Hz，2:1KHz，3:10KHz,4:50KHz,5:100KHz,6:1MHz,7:10MHz,

//波形选择寄存器
always @(posedge sys_clk or negedge sys_rst_n)
	begin
		if(sys_rst_n == 1'b0)
			key0_cnt <= 2'b00;
		else if(key0 == 1'b1)
			key0_cnt <=  key0_cnt + 2'b01;
		else 
			key0_cnt <= key0_cnt;
	end

//波形选择寄存器映射到正确的波形	
always @(posedge sys_clk or negedge sys_rst_n)
	begin
		if(sys_rst_n == 1'b0)
			wave_select <= sin_wave;	//正弦波
		else if(key0_cnt == 2'b00)
			wave_select <= sin_wave;	//正弦波
		else if(key0_cnt == 2'b01)		
			wave_select <= squ_wave;	//方波
		else if(key0_cnt == 2'b10)
			wave_select <= tri_wave;	//三角波
		else if(key0_cnt == 2'b11)
			wave_select <= saw_wave;	//锯齿波
		else
			wave_select <= wave_select;
	end
	
	
	
//频率选择寄存器
always @(posedge sys_clk or negedge sys_rst_n)
	begin
		if(sys_rst_n == 1'b0)
			key1_cnt <= 3'd0;
		else if(key1 == 1'b1)
			key1_cnt <=  key1_cnt + 3'd1;
		else 
			key1_cnt <= key1_cnt;
	end

//频率选择寄存器映射到正确的频率字	
always @(posedge sys_clk or negedge sys_rst_n)
	begin
		if(sys_rst_n == 1'b0)
			f_ctrl <= fre_1KHz;	
		else if(key1_cnt == 3'd0)
			f_ctrl <= fre_1Hz;	
		else if(key1_cnt == 3'd1)		
			f_ctrl <= fre_100Hz;	
		else if(key1_cnt == 3'd2)
			f_ctrl <= fre_1KHz;	
		else if(key1_cnt == 3'd3)
			f_ctrl <= fre_10KHz;	
		else if(key1_cnt == 3'd4)
			f_ctrl <= fre_50KHz;	
		else if(key1_cnt == 3'd5)
			f_ctrl <= fre_100KHz;	
		else if(key1_cnt == 3'd6)
			f_ctrl <= fre_1MHz;	
		else if(key1_cnt == 3'd7)
			f_ctrl <= fre_10MHz;	
		else
			f_ctrl <= f_ctrl;
	end	
	
	
//------------- key_fifter_inst0 --------------
key_filter 
#(
    .CNT_MAX      (CNT_MAX  )       //计数器计数最大值
)
key_filter_inst0
(
    .sys_clk      (sys_clk  )   ,   //系统时钟50Mhz
    .sys_rst_n    (sys_rst_n)   ,   //全局复位
    .key_in       (key[0]   )   ,   //按键输入信号

    .key_flag     (key0     )       //按键消抖后标志信号
);
//------------- key_fifter_inst1 --------------
key_filter 
#(
    .CNT_MAX      (CNT_MAX  )       //计数器计数最大值
)
key_filter_inst1
(
    .sys_clk      (sys_clk  )   ,   //系统时钟50Mhz
    .sys_rst_n    (sys_rst_n)   ,   //全局复位
    .key_in       (key[1]   )   ,   //按键输入信号

    .key_flag     (key1     )       //按键消抖后标志信号
);



endmodule
