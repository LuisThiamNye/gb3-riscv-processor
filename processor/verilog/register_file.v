module Register_File(
		input		clk,
		input		write,
		input [4:0]	rd_index,
		input [31:0]	rd_value,
		input [4:0]	rs1_index,
		output [31:0]	rs1_out,
		input [4:0]	rs2_index,
		output [31:0]	rs2_out,
	);

	reg [31:0] regfile [31:0];

	// Buffer to store address at each positive clock edge.
	reg [4:0]	rs1_index_buf;
	reg [4:0]	rs2_index_buf;

	// Registers for forwarding.
	reg [31:0]	rs1_regfile_value;
	reg [31:0]	rs2_regfile_value;
	reg [31:0]	rd_index_buf;
	reg [31:0]	rd_value_buf;
	reg				write_buf;

	initial begin
		regfile[0] = 32'b0;
	end

	always @(posedge clk) begin
		if (write == 1'b1 && rd_index != 5'b0) begin
			regfile[rd_index] <= rd_value;
		end
		rd_index_buf	<= rd_index;
		write_buf	<= write;
		rd_value_buf	<= rd_value;
		rs1_index_buf	<= rs1_index;
		rs2_index_buf	<= rs2_index;
		rs1_regfile_value		<= regfile[rs1_index];
		rs2_regfile_value		<= regfile[rs2_index];
	end

	assign	rs1_out = ((rd_index_buf == rs1_index_buf) & write_buf & rd_index_buf != 32'b0) ? rd_value_buf : rs1_regfile_value;
	assign	rs2_out = ((rd_index_buf == rs2_index_buf) & write_buf & rd_index_buf != 32'b0) ? rd_value_buf : rs2_regfile_value;
endmodule
