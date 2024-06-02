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

		output [31:0]	result,
		output			branch_active, // Whether the branch's required condition was satisfied.
		output reg			clk_stall,
	);

	reg [31:0] result1 = 0;
	reg [31:0] result2 = 0;
	reg branch_active1 = 0;
	reg branch_active2 = 0;

	initial begin
		// result = 32'b0;
		// branch_active = 1'b0;
		clk_stall = 0;
	end

	reg extended_op;
	assign result = extended_op ? result2 : result1;
	assign branch_active = extended_op ? branch_active2 : branch_active1;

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

	integer state = 0;

	reg [31:0] A_buf;
	reg [31:0] B_buf;
	reg [6:0] alu_ctl_buf;

	wire extended_op1 = (
		   alu_ctl[3:0] == `ALUCTL_3to0_SLL
		|| alu_ctl[3:0] == `ALUCTL_3to0_SRA
		|| alu_ctl[3:0] == `ALUCTL_3to0_SRL
		|| alu_ctl[3:0] == `ALUCTL_3to0_SLT
		|| alu_ctl[6:4] == `ALUCTL_6to4_BLT
		|| alu_ctl[6:4] == `ALUCTL_6to4_BGE
		|| alu_ctl[6:4] == `ALUCTL_6to4_BLTU
		|| alu_ctl[6:4] == `ALUCTL_6to4_BGEU);

	always @(posedge clk) begin
		case (state)
			0: begin
				if (extended_op1) begin
					clk_stall <= 1;
					state <= 1;
					alu_ctl_buf <= alu_ctl;
					A_buf <= A;
					B_buf <= B;
				end else begin
					case (alu_ctl[3:0])
						// AND (the fields also match ANDI and LUI)
						`ALUCTL_3to0_AND: result1 <= A & B;

						// OR (the fields also match ORI)
						`ALUCTL_3to0_OR: result1 <= A | B;

						// ADD (the fields also match AUIPC, all loads, all stores, and ADDI)
						`ALUCTL_3to0_ADD: result1 <= out_add;

						// SUBTRACT (the fields also matches all branches)
						`ALUCTL_3to0_SUB: result1 <= out_sub;

						// XOR (the fields also match other XOR variants)
						`ALUCTL_3to0_XOR: result1 <= A ^ B;

						default: result1 <= 0;
					endcase
					case (alu_ctl[6:4])
						`ALUCTL_6to4_BEQ:	branch_active1 <= out_sub == 0;
						`ALUCTL_6to4_BNE:	branch_active1 <= out_sub != 0;

						default: branch_active1 <= 1'b0;
					endcase
				end
				extended_op <= extended_op1;
			end
			1: begin
				case (alu_ctl_buf[3:0])
					// SLT (the fields also matches all the other SLT variants)
					`ALUCTL_3to0_SLT: result2 <= $signed(A_buf) < $signed(B_buf) ? 32'b1 : 32'b0;

					// SRL (the fields also matches the other SRL variants)
					`ALUCTL_3to0_SRL: result2 <= A_buf >> B_buf[4:0];

					// SRA (the fields also matches the other SRA variants)
					`ALUCTL_3to0_SRA: result2 <= $signed(A_buf) >>> B_buf[4:0];

					// SLL (the fields also match the other SLL variants)
					`ALUCTL_3to0_SLL: result2 <= A_buf << B_buf[4:0];
					
					default: result2 <= 0;
				endcase
				case (alu_ctl_buf[6:4])
					`ALUCTL_6to4_BLT:	branch_active2 <= ($signed(A_buf) < $signed(B_buf));
					`ALUCTL_6to4_BGE:	branch_active2 <= ($signed(A_buf) >= $signed(B_buf));
					`ALUCTL_6to4_BLTU:	branch_active2 <= ($unsigned(A_buf) < $unsigned(B_buf));
					`ALUCTL_6to4_BGEU:	branch_active2 <= ($unsigned(A_buf) >= $unsigned(B_buf));

					default: branch_active2 <= 1'b0;
				endcase
				clk_stall <= 0;
				state <= 0;
			end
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
