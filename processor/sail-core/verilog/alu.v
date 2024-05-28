`include "../include/rv32i-defines.v"
`include "../include/sail-core-defines.v"


/*
	Not all instructions are fed to the ALU. As a result, the alu_ctl
	field is only unique across the instructions that are actually
	fed to the ALU.
*/
module Alu(
		input 				clk,
		input [6:0]		alu_ctl,
		input [31:0]		A,
		input [31:0]		B,

		output reg [31:0]	result,
		output reg			branch_enable,
	);

	initial begin
		result = 32'b0;
		branch_enable = 1'b0;
	end

	wire [31:0] out_add;
	wire [31:0] out_sub;
	wire [31:0] out_and;
	wire [31:0] out_or;
	wire [31:0] out_slt;
	wire [31:0] out_srl;
	wire [31:0] out_sra;
	wire [31:0] out_sll;
	wire [31:0] out_xor;
	wire [31:0] out_csrrc;

	Adder adder(
		.input1(A),
		.input2(B),
		.out(out_add),
		.clk(clk)
	);

	Subtractor subtractor(
		.input1(A),
		.input2(B),
		.out(out_sub),
		.clk(clk)
	);

	Alu_op_srl op_srl(
		.A(A),
		.B(B[4:0]),
		.out(out_srl)
	);

	Alu_op_sra op_sra(
		.A(A),
		.B(B[4:0]),
		.out(out_sra)
	);

	Alu_op_sll op_sll(
		.A(A),
		.B(B[4:0]),
		.out(out_sll)
	);

	assign out_and = A & B;
	assign out_or = A | B;
	assign out_slt = $signed(A) < $signed(B) ? 32'b1 : 32'b0;
	assign out_xor = A ^ B;
	assign out_csrrc = (~A) & B;

	always @* begin
		case (alu_ctl[3:0])
			// AND (the fields also match ANDI and LUI)
			`kSAIL_MICROARCHITECTURE_ALUCTL_3to0_AND: result = out_and;

			// OR (the fields also match ORI)
			`kSAIL_MICROARCHITECTURE_ALUCTL_3to0_OR: result = out_or;

			// ADD (the fields also match AUIPC, all loads, all stores, and ADDI)
			`kSAIL_MICROARCHITECTURE_ALUCTL_3to0_ADD: result = out_add;

			// SUBTRACT (the fields also matches all branches)
			`kSAIL_MICROARCHITECTURE_ALUCTL_3to0_SUB: result = out_sub;

			// SLT (the fields also matches all the other SLT variants)
			`kSAIL_MICROARCHITECTURE_ALUCTL_3to0_SLT: result = out_slt;

			// SRL (the fields also matches the other SRL variants)
			`kSAIL_MICROARCHITECTURE_ALUCTL_3to0_SRL: result = out_srl;

			// SRA (the fields also matches the other SRA variants)
			`kSAIL_MICROARCHITECTURE_ALUCTL_3to0_SRA: result = out_sra;

			// SLL (the fields also match the other SLL variants)
			`kSAIL_MICROARCHITECTURE_ALUCTL_3to0_SLL: result = out_sll;

			// XOR (the fields also match other XOR variants)
			`kSAIL_MICROARCHITECTURE_ALUCTL_3to0_XOR: result = out_xor;

			// CSRRW  only
			`kSAIL_MICROARCHITECTURE_ALUCTL_3to0_CSRRW: result = A;

			// CSRRS only
			`kSAIL_MICROARCHITECTURE_ALUCTL_3to0_CSRRS: result = out_or;

			// CSRRC only
			`kSAIL_MICROARCHITECTURE_ALUCTL_3to0_CSRRC: result = out_csrrc;

			// Should never happen.
			default: result = 0;
		endcase
	end

	always @* begin
		case (alu_ctl[6:4])
			`kSAIL_MICROARCHITECTURE_ALUCTL_6to4_BEQ:	branch_enable = (result == 0);
			`kSAIL_MICROARCHITECTURE_ALUCTL_6to4_BNE:	branch_enable = !(result == 0);
			`kSAIL_MICROARCHITECTURE_ALUCTL_6to4_BLT:	branch_enable = ($signed(A) < $signed(B));
			`kSAIL_MICROARCHITECTURE_ALUCTL_6to4_BGE:	branch_enable = ($signed(A) >= $signed(B));
			`kSAIL_MICROARCHITECTURE_ALUCTL_6to4_BLTU:	branch_enable = ($unsigned(A) < $unsigned(B));
			`kSAIL_MICROARCHITECTURE_ALUCTL_6to4_BGEU:	branch_enable = ($unsigned(A) >= $unsigned(B));

			default: branch_enable = 1'b0;
		endcase
	end
endmodule

module Alu_op_srl(
		input [31:0]	A, input [4:0]	B,
		output [31:0] out,
	);
	assign out = A >> B;
endmodule
module Alu_op_sra(
		input [31:0]	A, input [4:0]	B,
		output [31:0] out,
	);
	assign out = $signed(A) >>> B;
endmodule
module Alu_op_sll(
		input [31:0]	A, input [4:0]	B,
		output [31:0] out,
	);
	assign out = A << B;
endmodule
