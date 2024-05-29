module Register_File(
		input		clk,
		input		write,
		input [4:0]	wrAddr,
		input [31:0]	wrData,
		input [4:0]	rdAddrA,
		output [31:0]	rdDataA,
		input [4:0]	rdAddrB,
		output [31:0]	rdDataB,
	);

	reg [31:0] regfile [31:0];

	// Buffer to store address at each positive clock edge.
	reg [4:0]	rdAddrA_buf;
	reg [4:0]	rdAddrB_buf;

	// Registers for forwarding.
	reg [31:0]	regDatA;
	reg [31:0]	regDatB;
	reg [31:0]	wrAddr_buf;
	reg [31:0]	wrData_buf;
	reg				write_buf;

	initial begin
		regfile[0] = 32'b0;
	end

	always @(posedge clk) begin
		if (write == 1'b1 && wrAddr != 5'b0) begin
			regfile[wrAddr] <= wrData;
		end
		wrAddr_buf	<= wrAddr;
		write_buf	<= write;
		wrData_buf	<= wrData;
		rdAddrA_buf	<= rdAddrA;
		rdAddrB_buf	<= rdAddrB;
		regDatA		<= regfile[rdAddrA];
		regDatB		<= regfile[rdAddrB];
	end

	assign	rdDataA = ((wrAddr_buf == rdAddrA_buf) & write_buf & wrAddr_buf != 32'b0) ? wrData_buf : regDatA;
	assign	rdDataB = ((wrAddr_buf == rdAddrB_buf) & write_buf & wrAddr_buf != 32'b0) ? wrData_buf : regDatB;
endmodule

module Csr_File ( // Control and Status Registers (CSRs)
		input clk,
		input write,
		input [11:0] wrAddr_CSR,
		input [31:0] wrVal_CSR,
		input [11:0] rdAddr_CSR,
		output reg[31:0] rdVal_CSR,
	);

	reg [31:0] csr_file [0:2**10-1];

	always @(posedge clk) begin
		if (write) begin
			csr_file[wrAddr_CSR] <= wrVal_CSR;
		end
		rdVal_CSR <= csr_file[rdAddr_CSR];
	end
endmodule