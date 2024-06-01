`include "../include/rv32i-defines.v"
`include "../include/sail-core-defines.v"


/*
	Not all instructions are fed to the ALU. As a result, the alu_ctl
	field is only unique across the instructions that are actually
	fed to the ALU.
*/
module Alu(
		input 				clk,
		input 				clk_main,
		input	 				alu_stall_type,
		input 				dc__alu_stalled,
		input 				proc_stalled,
		input [6:0]		alu_ctl,
		input [31:0]		A,
		input [31:0]		B,

		output [31:0]	result,
		output reg			branch_active, // Whether the branch's required condition was satisfied.
		output reg			alu_stall,
	);

	initial begin
		// result = 32'b0;
		branch_active = 1'b0;
		alu_stall = 0;
	end

	reg [31:0]		result1 = 0;
	reg [31:0]		result2 = 0;

	Mux2to1 result_mux(
		.input0(result1),
		.input1(result2),
		.select(alu_stall_type),
		.out(result)
	);

	// wire [31:0] out_add;
	// wire [31:0] out_sub;
	// wire [31:0] out_srl;
	// wire [31:0] out_sra;
	// wire [31:0] out_sll;

	// Adder adder(
	// 	.clk(clk),
	// 	.input1(A),
	// 	.input2(B),
	// 	.out(out_add),
	// );

	// Subtractor subtractor(
	// 	.clk(clk),
	// 	.input1(A),
	// 	.input2(B),
	// 	.out(out_sub),
	// );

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

	always @* begin
		case (alu_ctl[3:0])
			// AND (the fields also match ANDI and LUI)
			`ALUCTL_3to0_AND: result1 = A & B;

			// OR (the fields also match ORI)
			`ALUCTL_3to0_OR: result1 = A | B;

			// ADD (the fields also match AUIPC, all loads, all stores, and ADDI)
			`ALUCTL_3to0_ADD: result1 = A + B;

			// SUBTRACT (the fields also matches all branches)
			`ALUCTL_3to0_SUB: result1 = A - B;

			// SLT (the fields also matches all the other SLT variants)
			`ALUCTL_3to0_SLT: result1 = $signed(A) < $signed(B) ? 32'b1 : 32'b0;

			// SRL (the fields also matches the other SRL variants)
			`ALUCTL_3to0_SRL: result1 = A >> B[4:0];

			// SRA (the fields also matches the other SRA variants)
			`ALUCTL_3to0_SRA: result1 = $signed(A) >>> B[4:0];

			// SLL (the fields also match the other SLL variants)
			`ALUCTL_3to0_SLL: result1 = A << B[4:0];

			// XOR (the fields also match other XOR variants)
			`ALUCTL_3to0_XOR: result1 = A ^ B;

			default: result1 = 0;
		endcase
	end

	reg proc_stalled_lag = 0;
	always @(negedge clk_main) begin
		proc_stalled_lag <= proc_stalled;
	end

	always @(posedge clk_main) begin
		if (alu_stall) begin
			alu_stall <= 0;
			case (alu_ctl[3:0])
				`ALUCTL_3to0_ADD: result2 <= A + B;
				// `ALUCTL_3to0_SRL: result2 <= A >> B[4:0];
				// `ALUCTL_3to0_SRA: result2 <= $signed(A) >>> B[4:0];
				// `ALUCTL_3to0_SLL: result2 <= A << B[4:0];
				// default: result2 <= 0;
				default: result2 <= A + B;
			endcase
		end else if (!proc_stalled_lag) begin
			alu_stall <= dc__alu_stalled;
		end
	end

	always @* begin
		case (alu_ctl[6:4])
			`ALUCTL_6to4_BEQ:	branch_active = (result1 == 0);
			`ALUCTL_6to4_BNE:	branch_active = !(result1 == 0);
			`ALUCTL_6to4_BLT:	branch_active = ($signed(A) < $signed(B));
			`ALUCTL_6to4_BGE:	branch_active = ($signed(A) >= $signed(B));
			`ALUCTL_6to4_BLTU:	branch_active = ($unsigned(A) < $unsigned(B));
			`ALUCTL_6to4_BGEU:	branch_active = ($unsigned(A) >= $unsigned(B));

			default: branch_active = 1'b0;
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
