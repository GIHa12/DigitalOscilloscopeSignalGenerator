module tft_ctrl(
	input 	wire				tft_clk_33m	, //输入时钟，频率33MHz
	input		wire				sys_rst_n	, //系统复位，低电平有效
	input		wire	[15:0]	pix_data		, //
	
	output	wire 	[10:0]	pix_x			, //输出TFT有效显示区域像素点X轴坐标
	output	wire 	[10:0]	pix_y			, //输出TFT有效显示区域像素点Y轴坐标
	output	wire 	[15:0]	rgb565_tft	,
	output	wire				hsync			, //行同步信号
	output	wire				vsync			, //场同步信号
	output	wire				tft_clk		, //TFT像素时钟
	output	wire				tft_de		, //TFT使能信号
	output	wire				tft_bl		  //背光信号
);

//parameter define
parameter H_SYNC    =   11'd1  ,   //行同步
          H_BACK    =   11'd46   ,   //行时序后沿
          H_VALID   =   11'd800  ,   //行有效数据
          H_FRONT   =   11'd210  	,   //行时序前沿
          H_TOTAL   =   11'd1057 ;   //行扫描周期

parameter V_SYNC    =   11'd1    ,   //场同步
          V_BACK    =   11'd23   ,   //场时序后沿
          V_VALID   =   11'd480  ,   //场有效数据
          V_FRONT   =   11'd22   ,   //场时序前沿
          V_TOTAL   =   11'd526  ;   //场扫描周期

			 
wire rgb_valid		; //TFT有效显示区域
wire pix_data_req	; //像素点色彩信息请求信号

reg [10:0] cnt_h	; //行计数器
reg [10:0] cnt_v	; //场计数器


assign tft_clk	= tft_clk_33m;
assign tft_de	= rgb_valid;
assign tft_bl	= sys_rst_n;

//行同步信号计数器
always @(posedge tft_clk_33m or negedge sys_rst_n)
	if(sys_rst_n == 1'b0)
		cnt_h <= 11'd0;
	else if(cnt_h == H_TOTAL - 11'd1)
		cnt_h <= 11'd0;
	else
		cnt_h <= cnt_h + 11'd1;
		
//行同步信号赋值
assign hsync = (cnt_h <= H_SYNC - 11'd1)?1'd1:1'd0;
		
//场同步信号计数器
always @(posedge tft_clk_33m or negedge sys_rst_n)
	if(sys_rst_n == 1'b0)
		cnt_v <= 11'd0;
	else if((cnt_v == V_TOTAL - 11'd1) && (cnt_h == H_TOTAL - 11'd1))
		cnt_v <= 11'd0;
	else if(cnt_h == H_TOTAL - 11'd1)
		cnt_v <= cnt_v + 11'd1;
	else 
		cnt_v <= cnt_v;

//场同步信号赋值		
assign vsync = (cnt_v <= V_SYNC - 11'd1)?1'd1:1'd0;
		
//有效像素点信号赋值	
assign rgb_valid = 	(((cnt_h >= H_SYNC+H_BACK) 
							&& (cnt_h <= H_SYNC+H_BACK+H_VALID)) 
							&& ((cnt_v >= V_SYNC+V_BACK) 
							&& (cnt_v <= V_SYNC+V_BACK+V_VALID)))
							?1'b1:1'b0;  
		
//pix_data_req:像素点色彩信息请求信号,超前rgb_valid信号一个时钟周期，以便下一个点的信息能够获取到
assign pix_data_req = 	(((cnt_h >= H_SYNC+H_BACK - 11'b1) 
							&& (cnt_h <= H_SYNC+H_BACK+H_VALID- 11'b1)) 
							&& ((cnt_v >= V_SYNC+V_BACK) 
							&& (cnt_v <= V_SYNC+V_BACK+V_VALID)))
							?1'b1:1'b0;  		
			
//pix_x,pix_y:VGA有效显示区域像素点坐标
assign  pix_x = (pix_data_req == 1'b1)
                ? (cnt_h - (H_SYNC + H_BACK - 1'b1)) : 11'h3ff;
assign  pix_y = (pix_data_req == 1'b1)
                ? (cnt_v - (V_SYNC + V_BACK )) : 11'h3ff;
			
//rgb_tft:输出像素点色彩信息						
assign rgb565_tft = (rgb_valid == 1'b1) ? pix_data : 16'b0;
	
endmodule
