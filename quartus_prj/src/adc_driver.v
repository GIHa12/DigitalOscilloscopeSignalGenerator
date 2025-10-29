module adc_driver(
    input		wire				clk24Mhz,
    input		wire				sys_rst_n,
    input		wire	[7:0]		adc_dat,
    
    output 		reg				adc_clk,
    output 		reg				adc_done,
    output		reg	[7:0]		adc_data
);

reg clk_div; // 2 分频产生 adc 时钟（clk24Mhz / 2）
always @(posedge clk24Mhz or negedge sys_rst_n) begin
    if (!sys_rst_n) begin
        clk_div   <= 1'b1;
        adc_clk   <= 1'b0;
        adc_done  <= 1'b0;
        adc_data  <= 8'd0;
    end else begin
        // 在 clk_div==1 的相位把并行数据锁存，且产生单周期 adc_done 脉冲
        if (clk_div) begin
            adc_data <= adc_dat;
            adc_done <= 1'b1;
        end else begin
            adc_done <= 1'b0;
        end
        // 翻转分频器并更新输出时钟（输出跟随 clk_div 的上一周期状态）
        clk_div <= ~clk_div;
        adc_clk <= clk_div;
    end
end

endmodule
