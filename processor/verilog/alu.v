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
		output [31:0]	out_add,

		output reg [31:0]	result,
		output reg			branch_active, // Whether the branch's required condition was satisfied.
	);

	initial begin
		result = 32'b0;
		branch_active = 1'b0;
	end

	wire [31:0] out_add;
	wire [31:0] out_sub;
	// wire [31:0] out_srl;
	// wire [31:0] out_sra;
	// wire [31:0] out_sll;

	Adder adder(
		.clk(clk),
		.input1(A),
		.input2(B),
		.out(out_add),
	);

	Subtractor subtractor(
		.clk(clk),
		.input1(A),
		.input2(B),
		.out(out_sub),
	);

	// Alu_op_srl op_srl(
	// 	.A(A),
	// 	.B(B[4:0]),
	// 	.out(out_srl)
	// );

	// Alu_op_sra op_sra(
	// 	.A(A),
	// 	.B(B[4:0]),
	// 	.out(out_sra)
	// );

	// Alu_op_sll op_sll(
	// 	.A(A),
	// 	.B(B[4:0]),
	// 	.out(out_sll)
	// );

	// wire abc1 = A[31] == 0 && B[31] == 1;
	// wire abc2 = A[31] == 1 && B[31] == 0;
	// wire is_ltu = (abc1) || (out_sub[31] && !(abc2));
	// wire is_lts = (abc2) || (out_sub[31] && !(abc1));

	// wire is_ltu = (A[31] == 0 && B[31] == 1) || (out_sub[31] && !(A[31] == 1 && B[31] == 0));
	// wire is_lts = (A[31] == 1 && B[31] == 0) || (out_sub[31] && !(A[31] == 0 && B[31] == 1));

	// wire is_ltu = (A[31] == 0 && B[31] == 1) || ((A[31] == 1 && B[31] == 0) ? 0 : out_sub[31]);
	// wire is_lts = (A[31] == 1 && B[31] == 0) || ((A[31] == 0 && B[31] == 1) ? 0 : out_sub[31]);

	reg is_ltu;
	always @* begin
		case ({A[31], B[31]})
			2'b01: is_ltu = 1;
			2'b10: is_ltu = 0;
			default: is_ltu = out_sub[31];
		endcase
	end
	reg is_lts;
	always @* begin
		case ({A[31], B[31]})
			2'b01: is_lts = 0;
			2'b10: is_lts = 1;
			default: is_lts = out_sub[31];
		endcase
	end

	always @(posedge clk) begin
		case (alu_ctl[3:0])
			// AND (the fields also match ANDI and LUI)
			`ALUCTL_3to0_AND: result <= A & B;

			// OR (the fields also match ORI)
			`ALUCTL_3to0_OR: result <= A | B;

			// ADD (the fields also match AUIPC, all loads, all stores, and ADDI)
			`ALUCTL_3to0_ADD: result <= out_add;

			// SUBTRACT (the fields also matches all branches)
			`ALUCTL_3to0_SUB: result <= out_sub;

			// SLT (the fields also matches all the other SLT variants)
			`ALUCTL_3to0_SLT: result <= is_lts;

			// SRL (the fields also matches the other SRL variants)
			`ALUCTL_3to0_SRL: result <= A >> B[4:0];

			// SRA (the fields also matches the other SRA variants)
			`ALUCTL_3to0_SRA: result <= $signed(A) >>> B[4:0];

			// SLL (the fields also match the other SLL variants)
			`ALUCTL_3to0_SLL: result <= A << B[4:0];

			// XOR (the fields also match other XOR variants)
			`ALUCTL_3to0_XOR: result <= A ^ B;
		endcase
	end

	always @(posedge clk) begin
		case (alu_ctl[6:4])
			`ALUCTL_6to4_BEQ:	branch_active <= out_sub == 0; // @TODO @Resources: Reuse the subtraction result for the equality checks.
			`ALUCTL_6to4_BNE:	branch_active <= out_sub != 0;
			`ALUCTL_6to4_BLT:	branch_active <= is_lts;
			`ALUCTL_6to4_BGE:	branch_active <= !is_lts;
			`ALUCTL_6to4_BLTU:	branch_active <= is_ltu;
			`ALUCTL_6to4_BGEU:	branch_active <= !is_ltu;

			default: branch_active <= 1'b0;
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
