module wavecache(
    input  wire         clk_33m,
    input  wire         rst_n,
    input  wire         rdram_flag,         // 启动信号
    input  wire [7:0]   rdram_data,         // RAM读入数据
    input  wire [8:0]   wave_address,       // 外部访问波形地址

    output reg          rdram_done,         // 读取完成信号
    output reg  [8:0]   rdram_address,      // RAM读取地址输出
    output reg  [7:0]   wave_data           // 输出给外部的波形数据
);

parameter DATA_DEPTH = 512;

reg [7:0] wave_mem [0:DATA_DEPTH-1];

// 状态定义
localparam IDLE  = 3'b001,
           READ  = 3'b010,
           DONE  = 3'b100;

reg [3:0] state, next_state;


always @(posedge clk_33m or negedge rst_n) begin
    if (!rst_n)
        state <= IDLE;
    else
        state <= next_state;
end

// 状态机：下一个状态判断逻辑
always @(*) begin
    next_state = state;
    case (state)
        IDLE: begin
            if (rdram_flag)
                next_state = READ;
        end

        READ: begin
            if (rdram_address == DATA_DEPTH-1)
                next_state = DONE;
        end
        DONE: begin
            if (!rdram_flag)
                next_state = IDLE;
        end
    endcase
end

// 数据通路逻辑（与状态机分离）
always @(posedge clk_33m or negedge rst_n) begin
    if (!rst_n) begin
        rdram_address <= 9'd0;
        rdram_done    <= 1'b0;
    end
    else begin
        case (state)
            IDLE: begin
                rdram_done    <= 1'b0;
                rdram_address <= 9'd0;
            end

            READ: begin
                // 存储数据
                wave_mem[rdram_address] <= rdram_data;
                // 地址递增
                rdram_address <= rdram_address + 1'b1;
            end
            DONE: begin
                rdram_done <= 1'b1;
            end
        endcase
    end
end

// 异步输出逻辑：随wave_address变化立即输出
always @(*) begin
    wave_data = wave_mem[wave_address];
end

endmodule
