`include "../include/rv32i-defines.v"
`include "../include/sail-core-defines.v"
`include "../include/defines.v"

module Control_Unit(
		input	[6:0] opcode,

		`define X(x) output x,
		`CONTROL_UNIT_FLAGS_X
		`undef X
		output fence,
	);

	assign MemtoReg = (~opcode[5]) & (~opcode[4]) & (~opcode[3]) & (opcode[0]);
	assign RegWrite = ((~(opcode[4] | opcode[5])) | opcode[2] | opcode[4]) & opcode[0];
	assign MemWrite = (~opcode[6]) & (opcode[5]) & (~opcode[4]);
	assign MemRead = (~opcode[5]) & (~opcode[4]) & (~opcode[3]) & (opcode[1]);
	assign Branch = (opcode[6]) & (~opcode[4]) & (~opcode[2]);
	assign ALUSrc = ~(opcode[6] | opcode[4]) | (~opcode[5]);
	assign Jump = (opcode[6]) & (opcode[5]) & (~opcode[4]) & (opcode[2]);
	assign Jalr = (opcode[6]) & (opcode[5]) & (~opcode[4]) & (~opcode[3]) & (opcode[2]);
	assign Lui = (~opcode[6]) & (opcode[5]) & (opcode[4]) & (~opcode[3]) & (opcode[2]);
	assign Auipc = (~opcode[6]) & (~opcode[5]) & (opcode[4]) & (~opcode[3]) & (opcode[2]);
	assign fence = (~opcode[5]) & opcode[3] & (opcode[2]);
	assign CSRR = (opcode[6]) & (opcode[4]);
endmodule

module Alu_Control_Unit(
		input [3:0]	func_code,
		input [6:0]	opcode,
		output reg [6:0] alu_ctl,
	);

	initial begin
		alu_ctl = 7'b0;
	end

	/*
		TODO:
		(1) Please replace the values being assigned to alu_ctl with the corresponding `defines in sail-core-defines.v
		(2) Please replace the func_code constants with the corresponding `defines in sail-core-defines.v
	*/

	always @(*) begin
		case (opcode)
			// LUI, U-Type
			`INSN_OPCODE_LUI: alu_ctl = `ALUCTL_6to0_LUI;

			// AUIPC, U-Type
			`INSN_OPCODE_AUIPC: alu_ctl = `ALUCTL_6to0_AUIPC;

			// JAL, UJ-Type
			`INSN_OPCODE_JAL: alu_ctl = `ALUCTL_6to0_ILLEGAL;

			// JALR, I-Type
			`INSN_OPCODE_JALR: alu_ctl = `ALUCTL_6to0_ILLEGAL;

			// Branch, SB-Type
			`INSN_OPCODE_BRANCH:
				case (func_code[2:0])
					3'b000: alu_ctl = `ALUCTL_6to0_BEQ; // BEQ conditions
					3'b001: alu_ctl = `ALUCTL_6to0_BNE; // BNE conditions
					3'b100: alu_ctl = `ALUCTL_6to0_BLT; // BLT conditions
					3'b101: alu_ctl = `ALUCTL_6to0_BGE; // BGE conditions
					3'b110: alu_ctl = `ALUCTL_6to0_BLTU; // BLTU conditions
					3'b111: alu_ctl = `ALUCTL_6to0_BGEU; // BGEU conditions
					default: alu_ctl = `ALUCTL_6to0_ILLEGAL;
				endcase

			// Loads, I-Type
			`INSN_OPCODE_LOAD:
				case (func_code[2:0]) // @Resources: All these ALUCTL constants are the same.
					3'b000: alu_ctl = `ALUCTL_6to0_LB; // LB
					3'b001: alu_ctl = `ALUCTL_6to0_LH; // LH
					3'b010: alu_ctl = `ALUCTL_6to0_LW; // LW
					3'b100: alu_ctl = `ALUCTL_6to0_LBU; // LBU
					3'b101: alu_ctl = `ALUCTL_6to0_LHU; // LHU
					default: alu_ctl = `ALUCTL_6to0_ILLEGAL;
				endcase

			// Stores, S-Type
			`INSN_OPCODE_STORE:
				case (func_code[2:0])
					3'b000: alu_ctl = `ALUCTL_6to0_SB; // SB
					3'b001: alu_ctl = `ALUCTL_6to0_SH; // SH
					3'b010: alu_ctl = `ALUCTL_6to0_SW; // SW
					default: alu_ctl = `ALUCTL_6to0_ILLEGAL;
				endcase

			// Immediate operations, I-Type
			`INSN_OPCODE_IMMOP:
				case (func_code[2:0])
					3'b000: alu_ctl = 7'b0000010; // ADDI
					3'b010: alu_ctl = 7'b0000111; // SLTI
					3'b011: alu_ctl = 7'b0000111; // SLTIU
					3'b100: alu_ctl = 7'b0001000; // XORI
					3'b110: alu_ctl = 7'b0000001; // ORI
					3'b111: alu_ctl = 7'b0000000; // ANDI
					3'b001: alu_ctl = 7'b0000101; // SLLI
					3'b101: case (func_code[3])
							1'b0: alu_ctl = 7'b0000011; // SRLI
							1'b1: alu_ctl = 7'b0000100; // SRAI
							default: alu_ctl = `ALUCTL_6to0_ILLEGAL;
						endcase
					default: alu_ctl = `ALUCTL_6to0_ILLEGAL;
				endcase

			// ADD SUB & logic shifts, R-Type
			`INSN_OPCODE_ALUOP:
				case (func_code[2:0])
					3'b000:
						case(func_code[3])
							1'b0: alu_ctl = 7'b0000010; // ADD
							1'b1: alu_ctl = 7'b0000110; // SUB
							default: alu_ctl = `ALUCTL_6to0_ILLEGAL;
						endcase
					3'b001: alu_ctl = 7'b0000101; // SLL
					3'b010: alu_ctl = 7'b0000111; // SLT
					3'b011: alu_ctl = 7'b0000111; // SLTU
					3'b100: alu_ctl = 7'b0001000; // XOR
					3'b101: case(func_code[3])
							1'b0: alu_ctl = 7'b0000011; // SRL
							1'b1: alu_ctl = 7'b0000100; // SRA untested
							default: alu_ctl = `ALUCTL_6to0_ILLEGAL;
						endcase
					3'b110: alu_ctl = 7'b0000001; // OR
					3'b111: alu_ctl = 7'b0000000; // AND
					default: alu_ctl = `ALUCTL_6to0_ILLEGAL;
				endcase

			`INSN_OPCODE_CSRR:
				case (func_code[1:0]) // use lower 2 bits of func_code to determine operation
					2'b01: alu_ctl = 7'b0001001; // CSRRW
					2'b10: alu_ctl = 7'b0001010; // CSRRS
					2'b11: alu_ctl = 7'b0001011; // CSRRC
					default: alu_ctl = `ALUCTL_6to0_ILLEGAL;
				endcase

			default: alu_ctl = `ALUCTL_6to0_ILLEGAL;
		endcase
	end
endmodule

module Immediate_Generator(
		input [31:0]			insn,
		output reg [31:0]	imm,
	);

	initial begin
		imm = 32'b0;
	end

	always @(insn) begin
		case ({insn[6:5], insn[3:2]})
			4'b0000: // I-type
				imm = { {21{insn[31]}}, insn[30:20] };
			4'b1101: // I-type JALR
				imm = { {21{insn[31]}}, insn[30:21], 1'b0 };
			4'b0100: // S-type
				imm = { {21{insn[31]}}, insn[30:25], insn[11:7] };
			4'b0101: // U-type
				imm = { insn[31:12], 12'b0 };
			4'b0001: // U-type
				imm = { insn[31:12], 12'b0 };
			4'b1111: // UJ-type
				imm = { {12{insn[31]}}, insn[19:12], insn[20], insn[30:21], 1'b0 };
			4'b1100: // SB-type
				imm = { {20{insn[31]}}, insn[7], insn[30:25], insn[11:8], 1'b0 };
			default : imm = { {21{insn[31]}}, insn[30:20] };
		endcase
	end
endmodule