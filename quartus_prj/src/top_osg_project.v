module top_osg_project(
	 input   wire          	sys_clk     ,  //输入工作时钟,频率50MHz
    input   wire          	sys_rst_n   ,  //输入复位信号,低电平有效
	
    output  wire	[15:0]  	rgb565_tft  ,  //输出像素信息
    output  wire          	hsync       ,  //输出行同步信号
    output  wire          	vsync       ,  //输出场同步信号
    output  wire          	tft_clk     ,  //输出TFT时钟信号
    output  wire          	tft_de      ,  //输出TFT使能信号
    output  wire          	tft_bl      ,  //输出背光信号
		
	 input	wire 	[7:0]	 	adc_dat		,	// ADC采样数据	
	 output 	wire			 	adc_clk		,	//ADC驱动时钟
	 
	 input   wire  [1:0]   key         ,   //DAC控制输入2位按键
    output  wire          dac_clk     ,   //输出DAC模块时钟
    output  wire  [7:0]   dac_data        //输出DAC模块波形数据
);


//wire  define
wire		[3:0]   wave_select ;   //波形选择
wire 		[31:0] 	f_ctrl;			//频率选择
//dac_clka:DAC模块时钟
assign  dac_clk  = ~sys_clk;

//-------------------------- dds_inst -----------------------------
dds     dds_inst
(
    .sys_clk        (sys_clk    ),   //系统时钟,50MHz
    .sys_rst_n      (sys_rst_n  ),   //复位信号,低电平有效
    .wave_select    (wave_select),   //输出波形选择
	 .f_ctrl	    (f_ctrl),
	  
    .data_out       (dac_data   )    //波形输出
);

//----------------------- key_control_inst ------------------------
key_control key_control_inst
(
    .sys_clk        (sys_clk    ),   //系统时钟,50MHz
    .sys_rst_n      (sys_rst_n  ),   //复位信号,低电平有效
    .key            (key        ),   //输入4位按键

    .wave_select    (wave_select),    //输出波形选择
	 .f_ctrl	    (f_ctrl)
 );


//wire  define
wire 				clk_24m;
wire            	tft_clk_33m  ;  //TFT工作时钟,频率33MHz
wire            	locked      ;   //PLL locked信号
wire            	rst_n       ;   //TFT模块复位信号
wire    [10:0]  	pix_x       ;   //TFT有效显示区域X轴坐标
wire    [10:0]  	pix_y       ;   //TFT有效显示区域Y轴坐标
wire    [15:0]  	pix_data    ;   //TFT像素点色彩信息

 //rst_n:TFT模块复位信号
assign  rst_n = (sys_rst_n & locked);

//------------- pll_inst -------------
pll pll_inst
(
    .areset     (~sys_rst_n ),  //输入复位信号,高电平有效,1bit
    .inclk0     (sys_clk    ),  //输入50MHz晶振时钟,1bit
    .c0         (tft_clk_33m),  //输出TFT工作时钟,频率33Mhz,1bit
	 .c1		(clk_24m    ),
    .locked     (locked     )   //输出pll locked信号,1bit
);

 
//------------- tft_ctrl_inst -------------
tft_ctrl    tft_ctrl_inst
(
    .tft_clk_33m (tft_clk_33m),   //输入时钟,频率33MHz
    .sys_rst_n   (rst_n     ),   //系统复位,低电平有效
    .pix_data    (pix_data  ),   //待显示数据

    .pix_x       (pix_x     ),   //输出TFT有效显示区域像素点X轴坐标
    .pix_y       (pix_y     ),   //输出TFT有效显示区域像素点Y轴坐标
    .rgb565_tft  (rgb565_tft),   //TFT显示数据
    .hsync       (hsync     ),   //TFT行同步信号
    .vsync       (vsync     ),   //TFT场同步信号
    .tft_clk     (tft_clk   ),   //TFT像素时钟
    .tft_de      (tft_de    ),   //TFT数据使能
    .tft_bl      (tft_bl    )    //TFT背光信号

);


//------------- adc_driver_inst -------------
wire adc_done;
wire [7:0] adc_data;

adc_driver adc_driver_inst(
    .clk24Mhz		(clk_24m		)	,
    .sys_rst_n		(sys_rst_n	)	,
    .adc_dat		(adc_dat		)	,
    
    .adc_clk		(adc_clk		)	,
    .adc_done		(adc_done	)	,
    .adc_data		(adc_data	)
);

//------------- ram_inst -------------
wire [8:0] wraddr,rdaddr;
wire wrena,rdena;
wire [7:0] rdram_data; 

ram ram_inst(
	.rdaddress  (rdaddr), 	    //读地址
	.rdclock    (tft_clk_33m),	//读驱动时钟
	.rden       (rdena),		//读使能
	.q          (rdram_data),	//读取到的数据
	
	.wraddress  (wraddr),	    //写地址
	.wrclock    (clk_24m),		//写时钟
	.wren       (wrena),		//写使能
	.data       (adc_data)		//写入的数据
);

//------------- frequency_measure_inst -------------
wire fre_cal_en;
wire [31:0] fx;
wire fre_cal_done;
frequency_measure frequency_measure_inst(
	 .clk         (clk_24m)		,
    .rst_n       (sys_rst_n)	,
    .en          ()				,
    .adc_data    (adc_data)	,
    .adc_done    (adc_done)	,
	 
    .fx          (fx			)	,	//输出转为bcd码的fx
    .done        (fre_cal_done)      
);


//------------- freq_display_inst -------------
//wire [31:0] freq_bcd;
//assign freq_bcd = 32'b0001_0010_0011_0100_0101_0110_0111_1000;

freq_display freq_display_inst(
    .clk(tft_clk_33m),
    .rst_n(rst_n),
    .pix_x(pix_x),
    .pix_y(pix_y),
    .freq_bcd(fx),    // 7位BCD频率信息,万，千，百，十，个，0.1，0.01，0.001
	 
    .pixel_data(pix_data)   // RGB565输出
);


endmodule
