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
	 
	 input   wire  [1:0]   	key         ,   //DAC控制输入2位按键
    output  wire          	dac_clk     ,   //输出DAC模块时钟
    output  wire  [7:0]   	dac_data        //输出DAC模块波形数据
);

//TODO:添加可调电阻改变频率的功能
//TODO:添加示波器中的不同触发模式（上升沿触发，过零点触发），目前只有自动模式
wire 					clk_24m		;
wire            	tft_clk_33m ;  //TFT工作时钟,频率33MHz
wire            	locked      ;   //PLL locked信号
wire            	rst_n       ;   //TFT模块复位信号
//dac_clka:DAC模块时钟
assign  dac_clk  = ~sys_clk;


//------------- pll_inst -------------
/*
系统频率50MHz->33MHz驱动LCD，24MHz驱动ADC，50MHz驱动DAC
*/
pll pll_inst
(
    .areset     (~sys_rst_n ),  //输入复位信号,高电平有效,1bit
    .inclk0     (sys_clk    ),  //输入50MHz晶振时钟,1bit
    .c0         (tft_clk_33m),  //输出TFT工作时钟,频率33Mhz,1bit
	 .c1			 (clk_24m    ),
    .locked     (locked     )   //输出pll locked信号,1bit
);


//wire  define
wire		[3:0]   	wave_select ;   //波形选择
wire 		[31:0] 	f_ctrl;			//频率选择
//----------------------- key_control_inst ------------------------
/*
key1:波形切换，正弦波，方波，三角波，锯齿波
key2:频率切换，1Hz，100Hz，1KHz，10KHz,50KHz,100KHz,1MHz,10MHz,
*/
key_control key_control_inst
(
    .sys_clk        (sys_clk    ),   //系统时钟,50MHz
    .sys_rst_n      (sys_rst_n  ),   //复位信号,低电平有效
    .key            (key        ),   //输入4位按键

    .wave_select    (wave_select),   //波形选择
	 .f_ctrl	    	  (f_ctrl	  )	 //波形频率选择
 );

//-------------------------- dds_inst -----------------------------
dds     dds_inst
(
    .sys_clk        (sys_clk    ),   //系统时钟,50MHz
    .sys_rst_n      (sys_rst_n  ),   //复位信号,低电平有效
    .wave_select    (wave_select),   //输出波形选择
	 .f_ctrl	    	  (f_ctrl	  ),
	  
    .data_out       (dac_data   )    //波形输出
);


wire    [10:0]  	pix_x       ;   //TFT有效显示区域X轴坐标
wire    [10:0]  	pix_y       ;   //TFT有效显示区域Y轴坐标
wire    [15:0]  	pix_data    ;   //TFT像素点色彩信息

//rst_n:TFT模块复位信号
assign  rst_n = (sys_rst_n & locked);

//------------- tft_ctrl_inst -------------
/*
从左到右扫描列，从上到下扫描行
*/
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


wire adc_done;
wire [7:0] adc_data;
//------------- adc_driver_inst -------------
adc_driver adc_driver_inst(
    .clk24Mhz		(clk_24m		), 
    .sys_rst_n		(sys_rst_n	),
    .adc_dat		(adc_dat		),
    
    .adc_clk		(adc_clk		),
    .adc_done		(adc_done	),
    .adc_data		(adc_data	)
);


wire [8:0] wrram_addr,rdram_addr,rdcache_addr;
wire wrena,rdena;
wire [7:0] rdram_data,rdcache_data; 
wire fre_cal_en;
wire [31:0] fx;
wire en_fre,fre_cal_done;
wire refresh_cache_flag, refresh_cache_done;

//------------- ram_inst -------------
ram ram_inst(
	.rdaddress  (rdram_addr		), 	//读地址
	.rdclock    (tft_clk_33m	),		//读驱动时钟,33MHz
	.rden       (rdena			),		//读使能
	.q          (rdram_data		),		//读取到的数据
	
	.wraddress  (wrram_addr		),	   //写地址
	.wrclock    (clk_24m			),		//写时钟24MHz
	.wren       (wrena			),		//写使能
	.data       (adc_data		)		//写入的数据
);

//------------- oscillogra_inst 示波器-------------
oscillogra oscillogra_inst(
	 .clk_33m           	(tft_clk_33m			),
    .clk_24m            (clk_24m					),
    .sys_rst_n          (sys_rst_n				),
    .adc_done           (adc_done				),      //ADC采样一次完成标志
    .fre_cal_done       (fre_cal_done			),      //测量频率
    .refresh_cache_done (refresh_cache_done	),
    .adc_data           (adc_data				),
    .trigger_mode       (2'b00					),
    .trigger_level      (8'b1000_0000			),

    .wraddr             (wrram_addr				),
    .wrena              (wrena					),
    .rdena              (rdena					),    //ram读使能
    .refresh_cache_flag (refresh_cache_flag	),
    .en_fre             (en_fre					),    //使能计算频率
    .trigger_detected   (),                 			//触发检测标志
    .trigger_armed      ()                  			//触发使能标志
);

//------------- wavecache_inst 波形缓存-------------
wavecache wavecache_inst(
    .clk_33m        (tft_clk_33m					),
    .rst_n          (sys_rst_n					),
    .rdram_flag     (refresh_cache_flag		),    // 启动信号
    .rdram_data     (rdram_data					),    // RAM读入数据
    .wave_address   (rdcache_addr				),    // 外部访问波形地址

    .rdram_done     (refresh_cache_done		),    // 读取完成信号
    .rdram_address  (rdram_addr					),    // RAM读取地址输出
    .wave_data      (rdcache_data				)     // 输出给外部的波形数据
);

//------------- frequency_measure_inst 频率测量-------------
frequency_measure frequency_measure_inst(
	.clk          (clk_24m			),
    .rst_n       (sys_rst_n		),
    .en          (adc_done			),
    .adc_data    (adc_data			),
    .adc_done    (adc_done			),
	 
    .fx          (fx					),  //输出转为bcd码的fx
    .done        (fre_cal_done	)      
);

//------------- lcd_display_inst LCD显示频率和波形-------------
lcd_display lcd_display_inst(
    .clk						(tft_clk_33m			),
    .rst_n					(rst_n					),
    .pix_x					(pix_x					),
    .pix_y					(pix_y					),
    .freq_bcd				(fx						),  // 7位BCD频率信息,万，千，百，十，个，0.1，0.01，0.001
	.refresh_cache_flag	(refresh_cache_flag	),
    .rdcache_data			(rdcache_data			),
    .rdcache_addr			(rdcache_addr			),
    .pixel_data			(pix_data				)   // RGB565输出
);




endmodule
