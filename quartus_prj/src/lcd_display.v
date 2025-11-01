module lcd_display (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [15:0] pix_x,
    input  wire [15:0] pix_y,
    input  wire [31:0] freq_bcd,    // 7位BCD频率信息,万，千，百，十，个，0.1，0.01，0.001
	input  wire        refresh_cache_flag,
    input  wire [7:0]  rdcache_data,

    output reg  [8:0]  rdcache_addr,
    output reg  [15:0] pixel_data   // RGB565输出
);

parameter   H_VALID =   11'd800 ,   //行有效数据
            V_VALID =   11'd480 ;   //场有效数据

parameter   RED     =   16'hF800,   //红色
            ORANGE  =   16'hFC00,   //橙色
            YELLOW  =    16'hFFE0,   //黄色
            GREEN   =   16'h07E0,   //绿色
            CYAN    =   16'h07FF,   //青色
            BLUE    =   16'h001F,   //蓝色
            PURPPLE =   16'hF81F,   //紫色 
            BLACK   =   16'h0000,   //黑色
            WHITE   =   16'hFFFF,   //白色
            GRAY    =   16'hD69A;   //灰色
parameter   CHAR_Y_BEGIN    = 16'd10,
            CHAR_Y_END      = 16'd26,
            CHAR_X_BEGIN    = 16'd0,
            CHAR_X_END      = 16'd192;


parameter   WAVE_X_BEGIN    = 16'd144,
            WAVE_X_END      = 16'd656,
            WAVE_Y_BEGIN    = 16'd132,
            WAVE_Y_END      = 16'd388;

parameter   RAM_DEPTH = 512;

wire [15:0] font_row_data;
reg  [3:0]  char_id;
reg  [3:0]  x_in_char, y_in_char;
reg  [3:0]  show_char;
reg  [15:0] temp;

// 判定是否在显示区域
always @(*) begin
    if (pix_y >= CHAR_Y_BEGIN && pix_y < CHAR_Y_END && pix_x >= CHAR_X_BEGIN && pix_x < CHAR_X_END) begin
        temp       = pix_x - CHAR_X_BEGIN;
        char_id    = temp[7:4]; 		//相当于pix_x / 16
        x_in_char  = temp[3:0];			//相当于pix_x % 16
        y_in_char  = pix_y[3:0] - CHAR_Y_BEGIN;
    end else begin
        char_id    = 4'd15;  // 无效
    end
end

// 选择显示字符
always @(*) begin
    case (char_id)
        0: show_char = freq_bcd[31:28]; // 万位
        1: show_char = freq_bcd[27:24]; // 千位
        2: show_char = freq_bcd[23:20]; // 百位
        3: show_char = freq_bcd[19:16]; // 十位
        4: show_char = freq_bcd[15:12]; // 个位
        5: show_char = 4'd13;           // '.'
        6: show_char = freq_bcd[11:8]; 	// 0.1
        7: show_char = freq_bcd[7:4]; 	// 0.01
        8: show_char = freq_bcd[3:0]; 	// 0.001
        9: show_char = 4'd10;           // 'K'
        10: show_char = 4'd11;          // 'H'
        11: show_char = 4'd12;          // 'z'
        default: show_char = 4'd15;
    endcase
end

// 从字模ROM读取
char_rom char_rom_inst (
    .char  (show_char),
    .row   (y_in_char),
    .Q  (font_row_data)   // 每bit表示一个像素
);

// 输出像素
always @(posedge clk or negedge rst_n) begin
    if(!rst_n)begin
        pixel_data <= GRAY;       // 其他区域黑
    end else begin
        if (pix_y >= CHAR_Y_BEGIN && pix_y < CHAR_Y_END && pix_x >= CHAR_X_BEGIN && pix_x < CHAR_X_END) begin   //显示字符
            if (font_row_data[15 - x_in_char])
                pixel_data <= WHITE;   // 白色字符
            else
                pixel_data <= BLACK;   
        end else if(pix_y >= WAVE_Y_BEGIN && pix_y < WAVE_Y_END && pix_x >= WAVE_X_BEGIN && pix_x < WAVE_X_END && refresh_cache_flag == 1'b0) begin   //显示波形
            temp    = (pix_x - WAVE_X_BEGIN);
            rdcache_addr  = temp[8:0];
            temp    = (8'b1111_1111-(pix_y - WAVE_Y_BEGIN));
            //================ 加入方格线 =================
            if (( (pix_x - WAVE_X_BEGIN) % 64 == 0 ) || 
                ( (pix_y - WAVE_Y_BEGIN) % 32 == 0 )) begin
                pixel_data <= WHITE; 
            end
            //================ 绘制波形 =================
            else if (temp[7:0] == rdcache_data) begin
                pixel_data <= GREEN;      // 波形线（白色）
            end   
            else
                pixel_data = BLACK;       // 其他区域黑
        end else begin
            pixel_data <= BLACK;       // 其他区域黑
        end

    end
end



endmodule
