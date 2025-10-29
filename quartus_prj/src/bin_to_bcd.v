module bin_to_bcd
(
	input							clk		,
	input							rst_n	,	//系统复位，低有效
	input							en		,
	input		[31:0]			bin_code,	//需要进行BCD转码的二进制数据
	output	reg				done	,
	output	reg	[31:0]	bcd_code	//转码后的BCD码型数据输出
);



reg	[67:0]	shift_reg; 
reg  				en_bcd;
reg  	[6:0]		cnt_bcd_shift;

always@(posedge clk or negedge rst_n)
begin
	if(!rst_n)	begin
		en_bcd <= 1'b0;
	end
	else if(en)	begin
		en_bcd <= 1'b1;
	end
	else if(cnt_bcd_shift == 'd32) begin
		en_bcd <= 1'b0;
	end
	else 
		en_bcd <= en_bcd;
end

always@(posedge clk or negedge rst_n)
begin
	if(!rst_n)	begin
		cnt_bcd_shift <= 'd0;
	end
	else if(en_bcd)	begin
		cnt_bcd_shift <= cnt_bcd_shift + 1;
	end
	else begin
		cnt_bcd_shift <= 'd0;
	end
end

always@(posedge clk or negedge rst_n)begin
	
	if(!rst_n) begin
		bcd_code = 0; 
		shift_reg = 'd0;
	end
	else if(en_bcd && cnt_bcd_shift=='b0)
		shift_reg = {36'h0,bin_code};
	else if(en_bcd) begin 
		// repeat(32) begin //循环32次  
			//BCD码各位数据作满5加3操作，
				
			if (shift_reg[35:32] >= 5) 
				shift_reg[35:32] = shift_reg[35:32] + 2'b11;
			if (shift_reg[39:36] >= 5) 
				shift_reg[39:36] = shift_reg[39:36] + 2'b11;
			if (shift_reg[43:40] >= 5) 
				shift_reg[43:40] = shift_reg[43:40] + 2'b11;
			if (shift_reg[47:44] >= 5) 
				shift_reg[47:44] = shift_reg[47:44] + 2'b11;
			if (shift_reg[51:48] >= 5) 
				shift_reg[51:48] = shift_reg[51:48] + 2'b11;
			if (shift_reg[55:52] >= 5) 
				shift_reg[55:52] = shift_reg[55:52] + 2'b11;
			if (shift_reg[59:56] >= 5) 
				shift_reg[59:56] = shift_reg[59:56] + 2'b11;
			if (shift_reg[63:60] >= 5) 
				shift_reg[63:60] = shift_reg[63:60] + 2'b11;
			if (shift_reg[67:64] >= 5) 
				shift_reg[67:64] = shift_reg[67:64] + 2'b11;	
			shift_reg = shift_reg << 1;	
		
		// end
		// bcd_code = shift_reg[63:32];   
	end  
	else if(!en_bcd)
		bcd_code = shift_reg[63:32];   
end

always@(posedge clk)begin
	if(cnt_bcd_shift == 'd32)
		done <= 1'b1;
	else 
		done <= 1'b0;
end

endmodule
