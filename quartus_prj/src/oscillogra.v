module oscillogra(
	 input   wire            clk_33m,
    input   wire            clk_24m,
    input   wire            sys_rst_n,
    input   wire            adc_done,           //ADC采样一次完成标志
    input   wire            fre_cal_done,      //测量频率
    input   wire            refresh_cache_done,          

    input   wire [7:0]      adc_data,
    input   wire [1:0]      trigger_mode,
    input   wire [7:0]      trigger_level,

    output  reg  [8:0]      wraddr,
    output  reg             wrena,
    output  reg             rdena,              //ram读使能
    output  reg             refresh_cache_flag,      //lcd显示使能
    output  wire            en_fre,             //使能计算频率
    output  reg             trigger_detected,   //触发检测标志
    output  reg             trigger_armed       //触发使能标志
);
/*
IDLE -> 
WRRAM:采样512个数据写入RAM中 ->
FRE_T:计算频率->
DELAY->
REFRESHCACHE:将RAM中的数据写入CACHE->
DONE:结束
*/
parameter IDLE          = 6'b0000_01;
parameter WRRAM         = 6'b0000_10;
parameter FRE_T         = 6'b0001_00;
parameter DELAY         = 6'b0010_00;
parameter REFRESHCACHE  = 6'b0100_00;
parameter DONE          = 6'b1000_00;

parameter RAM_DEPTH = 512;

reg   [5:0] state_curr,state_next;

reg         wrram_flag,wrram_flag_r0,wrram_flag_r1;
reg         adc_done_r,adc_done_r0;
wire        adc_done_pluse;
wire        wr_ram_fin;  
reg         refresh_cache_fin;

reg         wr_ram_fin_r0,wr_ram_fin_r1;          

//Trigger相关寄存器
reg     [7:0]   adc_data_r, adc_data_r1;    // ADC数据缓存
reg             trigger_condition_met;      // 触发条件满足标志
reg     [9:0]   trigger_addr;              // 触发地址
reg             trigger_waiting;           // 等待触发状态


/*状态机转换逻辑*/
always @(posedge clk_33m or negedge sys_rst_n) begin
    if(!sys_rst_n)begin
        state_curr <= IDLE;
    end else begin
        state_curr <= state_next;
    end
end

always @(*) begin
    if(!sys_rst_n) begin
        state_next <= IDLE;
    end else begin
        case(state_curr) 
            IDLE:           state_next <= WRRAM;
            WRRAM:          state_next <= wr_ram_fin_r1?FRE_T:WRRAM;
            FRE_T:          state_next <= fre_cal_done?DELAY:FRE_T;
            DELAY:          state_next <= REFRESHCACHE;
            REFRESHCACHE:   state_next <= refresh_cache_done?DONE:REFRESHCACHE;
            DONE:           state_next <= IDLE;
            default:        state_next <= IDLE;
        endcase
    end
end

//脉宽延展，从33MHz到24MHz
reg wrram_or;
always @(posedge clk_33m or negedge sys_rst_n) begin
    if(!sys_rst_n)
        wrram_flag <= 1'b0;
    else if(state_curr == WRRAM)    
        wrram_flag <= 1'b1;
    else
        wrram_flag <= 1'b0;
end

always @(posedge clk_33m or negedge sys_rst_n) begin
    if(!sys_rst_n) begin
        wrram_flag_r0 <= 1'b0;
        wrram_flag_r1 <= 1'b0;
    end
    else begin
        wrram_flag_r0 <= wrram_flag;
        wrram_flag_r1 <= wrram_flag_r0;
    end
end

always @(posedge clk_33m or negedge sys_rst_n) begin
    if(!sys_rst_n) begin
        wrram_or <= 1'b0;
    end
    else begin
        wrram_or <= (wrram_flag | wrram_flag_r0 | wrram_flag_r1);
    end
end

//双级触发器消除亚稳态
reg wrram_sync,wrram_sync_r0,wrram_sync_r1;

always @(posedge clk_24m or negedge sys_rst_n) begin
    if(!sys_rst_n) begin
        wrram_sync <= 1'b0;
        wrram_sync_r0 <= 1'b0;
        wrram_sync_r1 <= 1'b0;
    end
    else begin
        wrram_sync <= wrram_or;
        wrram_sync_r0 <= wrram_sync;
        wrram_sync_r1 <= wrram_sync_r0;
    end
end

/*将ADC采集到的数据写入RAM中,使能信号wrena高电平有效*/
always@(posedge clk_24m or negedge sys_rst_n)
begin
    if(!sys_rst_n)	begin
        wrena <= 1'b0;
    end
    else if(wrram_sync_r1)	begin
        wrena <= 1'b1;
    end
    else begin
        wrena <= 1'b0;
    end
end

/*双级寄存器缓存*/
always@(posedge clk_24m or negedge sys_rst_n)begin 
    if(!sys_rst_n)begin
        adc_done_r0 <= 1'b0;
        adc_done_r <= 1'b0;
    end
    else begin
        adc_done_r0 <= adc_done;
        adc_done_r <= adc_done_r0;
    end
end
/*adc采样完成脉冲，检测上升沿*/
assign adc_done_pulse = (!adc_done_r)&(adc_done_r0);

// ADC数据缓存，用于trigger检测
// 在24MHz时钟域缓存ADC数据，为触发检测提供连续的数据流
always@(posedge clk_24m or negedge sys_rst_n)begin 
    if(!sys_rst_n)begin
        adc_data_r <= 8'b0;// 复位时清零当前数据缓存
        adc_data_r1 <= 8'b0;// 复位时清零前一个数据缓存
    end
    else if(adc_done_pulse)begin// 当ADC采样完成时更新缓存
        adc_data_r <= adc_data;// 当前数据缓存更新为最新ADC数据
        adc_data_r1 <= adc_data_r;// 前一个数据缓存更新为之前的当前数据
    end
end

/*RAM写入在址*/
always@(posedge clk_24m or negedge sys_rst_n)
begin
    if(!sys_rst_n)	begin
        wraddr              <= 1'b0;          //复位时清零写入地址
        trigger_waiting     <= 1'b0;//复位时清零等待触发状态
        trigger_detected    <= 1'b0;//复位时清零触发检测标志
        trigger_armed       <= 1'b1;//复位时启用触发功能
    end
    else if(wrram_sync_r1)	begin
        if(wraddr == RAM_DEPTH-1)
            wraddr <= wraddr;
        else begin
            // Trigger检测逻辑
            if(trigger_mode == 2'b00) begin         // 自动模式，直接写入
                wraddr <= (adc_done_pulse)?(wraddr+'b1):wraddr;
            end
            else if(trigger_mode == 2'b01) begin    // 上升沿触发模式
                if(!trigger_waiting) begin
                    // 等待触发条件
                    if(adc_data_r > trigger_level && adc_data_r1 <= trigger_level) begin
                        trigger_waiting <= 1'b1;//设置等待触发状态为真
                        trigger_detected <= 1'b1;//设置触发检测标志
                        wraddr <= 10'b0; // 重置地址开始记录
                    end
                    else begin
                        wraddr <= wraddr;
                    end
                end
                else begin      // 触发后正常记录
                    wraddr <= (adc_done_pulse)?(wraddr+'b1):wraddr;
                end
            end
            else if(trigger_mode == 2'b10) begin    // 过零点触发模式
                if(!trigger_waiting) begin
                    // 等待过零点
                    if((adc_data_r[7] == 1'b0 && adc_data_r1[7] == 1'b1) || 
                       (adc_data_r[7] == 1'b1 && adc_data_r1[7] == 1'b0)) begin
                        trigger_waiting <= 1'b1;
                        trigger_detected <= 1'b1;
                        wraddr <= 10'b0; // 重置地址开始记录
                    end
                    else begin
                        wraddr <= wraddr;
                    end
                end
                else begin
                    // 触发后正常记录
                    wraddr <= (adc_done_pulse)?(wraddr+'b1):wraddr;
                end
            end
            else begin  // 默认自动模式
                wraddr <= (adc_done_pulse)?(wraddr+'b1):wraddr;
            end
        end
    end
    else begin
        wraddr <= 9'b0;
        trigger_waiting <= 1'b0;
        trigger_detected <= 1'b0;
    end
end

/*RAM写入完成,从慢时钟域24MHz到快时钟域33MHz，双级触发器缓存*/
assign wr_ram_fin = (wraddr == RAM_DEPTH-1)?1'b1:1'b0;
always@(posedge clk_33m or negedge sys_rst_n)
begin
    if(!sys_rst_n)	begin
        wr_ram_fin_r0 <= 1'b0;
        wr_ram_fin_r1 <= 1'b0;
    end
    else	begin
        wr_ram_fin_r0 <= wr_ram_fin;
        wr_ram_fin_r1 <= wr_ram_fin_r0;
    end
end

//开始计算频率使能,在写入数据到RAM时，同时开始计算频率
assign en_fre = state_curr[1];

/*读取ram中的数据使能信号，低电平有效*/
always@(posedge clk_33m or negedge sys_rst_n)
begin
    if(!sys_rst_n)	begin
        rdena <= 1'b0;
    end
    else if(state_curr == REFRESHCACHE)	begin
        rdena <= 1'b1;
    end
    else begin
        rdena <= 1'b0;
    end
end

/*LCD显示使能*/
always@(posedge clk_33m or negedge sys_rst_n)
begin
    if(!sys_rst_n)	begin
        refresh_cache_flag <= 1'b0;
    end
    else if(state_curr == REFRESHCACHE)	begin
        refresh_cache_flag <= 1'b1;
    end
    else begin
        refresh_cache_flag <= 1'b0;
    end
end

/*完成缓存更新*/
always@(posedge clk_33m or negedge sys_rst_n)
begin
    if(!sys_rst_n)	begin
        refresh_cache_fin <= 1'b0;
    end
    else if((refresh_cache_done)&&(state_curr == REFRESHCACHE))	begin
        refresh_cache_fin <= 1'b1;
    end
    else if(state_curr == DONE)begin
        refresh_cache_fin <= 1'b0;
    end
    else 
        refresh_cache_fin <= refresh_cache_fin;
end


endmodule

