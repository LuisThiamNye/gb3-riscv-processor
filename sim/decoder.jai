hex_file_to_binary :: (source: string) -> string {
	sb: String_Builder;
	rest:= source;
	while 1 {
		number, ok, rest_:= string_to_int(trim_left(rest), 16, u32);
		rest = rest_;
		if !ok break;
		append(*sb, cast,trunc(u8) (number >> 24));
		append(*sb, cast,trunc(u8) (number >> 16));
		append(*sb, cast,trunc(u8) (number >> 8));
		append(*sb, cast,trunc(u8) (number));
		// append(*sb, cast,trunc(u8) (number));
		// append(*sb, cast,trunc(u8) (number >> 8));
		// append(*sb, cast,trunc(u8) (number >> 16));
		// append(*sb, cast,trunc(u8) (number >> 24));
	}
	return builder_to_string(*sb);
}

decode_program_hex :: (source: string) -> []Insn {
	insns: [..]Insn;
	rest:= source;
	while 1 {
		code_, ok, rest_:= string_to_int(trim_left(rest), 16, u32);
		rest = rest_;
		if !ok return insns;
		code:= cast,trunc(s32) code_;

		insn: Insn;

		opcode:= code & 0b111_1111;
		func3:= cast(u32) ( code >> 12) & 0b111;
		func7:= (cast,trunc(u32) code) >> 25;
		rd:= cast(u8) (code >> 7) & 0b11111;
		rs1:= cast(u8) (code >> 15) & 0b11111;
		rs2:= cast(u8) (code >> 20) & 0b11111;

		StartImm :: (inst: s32, $N: s32) #expand {
			// Sign extension. N is the lowest bit index that is filled with the sign bit.
			`imm:= ((inst & (1 << 31)) >> (31 - N));
		}
		ImmSeg :: (inst: s32, $inst_hi: s32, $inst_lo: s32, $imm_idx: s32) #expand {
			w :: inst_hi - inst_lo + 1;
			mask :: #ifx w == 6 then 0b11_1111
			else #ifx w == 5 then 0b1_1111
			else #ifx w == 4 then 0b1111
			else #ifx w == 1 then 1
			else #ifx w == 8 then 0xFF
			else #ifx w == 11 then 0b0111_1111_1111
			else #assert false;
			s :: inst_lo - imm_idx;
			x:= inst & (mask << inst_lo);
			#if s == 0 {
				`imm |= x;
			} else if s > 0 {
				`imm |= x >> s;
			} else {
				`imm |= x << -s;
			}
		}
		ImmI :: inline (inst: s32) -> s16 {
			return cast(s16) (inst >> 20);
		}
		ImmS :: inline (inst: s32) -> s16 {
			StartImm(inst, 11);
			ImmSeg(inst, 30, 25, 5);
			ImmSeg(inst, 11, 7, 0);
			return cast(s16) imm;
		}
		ImmB :: inline (inst: s32) -> s16 {
			StartImm(inst, 12);
			ImmSeg(inst, 7, 7, 11);
			ImmSeg(inst, 30, 25, 5);
			ImmSeg(inst, 11, 8, 1);
			return cast(s16) imm;
		}
		ImmU :: inline (inst: s32) -> s32 {
			return inst & 0b1111_1111_1111_1111_1111_0000_0000_0000;
		}
		ImmJ :: inline (inst: s32) -> s32 {
			StartImm(inst, 20);
			ImmSeg(inst, 19, 12, 12);
			ImmSeg(inst, 20, 20, 11);
			ImmSeg(inst, 30, 25, 5);
			ImmSeg(inst, 24, 21, 1);
			return imm;
		}
		LoadTypeR :: () #expand {
			insn.rs2 = rs2;
			insn.rs1 = rs1;
			insn.rd = rd;
		}
		LoadTypeI :: () #expand {
			insn.imm_i = ImmI(code);
			insn.rs1 = rs1;
			insn.rd = rd;
		}
		LoadTypeS :: () #expand {
			insn.imm_sb = ImmS(code);
			insn.rs1 = rs1;
			insn.rs2 = rs2;
		}
		LoadTypeB :: () #expand {
			insn.imm_sb = ImmB(code);
			insn.rs1 = rs1;
			insn.rs2 = rs2;
		}
		LoadTypeU :: () #expand {
			insn.imm_uj = ImmU(code);
			insn.rd = rd;
		}
		LoadTypeJ :: () #expand {
			insn.imm_uj = ImmJ(code);
			insn.rd = rd;
		}

		if opcode == {
			case 0b0110111; { // LUI, U-type
				insn.op = .LUI;
				LoadTypeU();
			}
			case 0b0010111; { // AUIPC, U-type
				insn.op = .AUIPC;
				LoadTypeU();
			}
			case 0b1101111; { // JAL, J-type
				insn.op = .JAL;
				LoadTypeJ();
			}
			case 0b1100111; { // JALR, I-type
				insn.op = .JALR;
				LoadTypeI();
			}
			case 0b1100011; { // BRANCH, B-type
				if func3 == {
					case 0b000; insn.op = .BEQ;
					case 0b001; insn.op = .BNE;
					case 0b100; insn.op = .BLT;
					case 0b101; insn.op = .BGE;
					case 0b110; insn.op = .BLTU;
					case 0b111; insn.op = .BGEU;
					case; assert(false);
				}
				LoadTypeB();
			}
			case 0b0000011; { // I-type
				if func3 == {
					case 0b000; insn.op = .LB;
					case 0b001; insn.op = .LH;
					case 0b010; insn.op = .LW;
					case 0b100; insn.op = .LBU;
					case 0b101; insn.op = .LHU;
					case; assert(false);
				}
				LoadTypeI();
			}
			case 0b0100011; { // S-type
				if func3 == {
					case 0b000; insn.op = .SB;
					case 0b001; insn.op = .SH;
					case 0b010; insn.op = .SW;
					case; assert(false);
				}
				LoadTypeS();
			}
			case 0b0010011; { // I-type
				if func3 == {
					case 0b000; insn.op = .ADDI;
					case 0b010; insn.op = .SLTI;
					case 0b011; insn.op = .SLTIU;
					case 0b100; insn.op = .XORI;
					case 0b110; insn.op = .ORI;
					case 0b111; insn.op = .ANDI;
					case 0b001; insn.op = .SLLI;
					case 0b101; insn.op = ifx func7 then .SRAI else .SRLI;
				}
				LoadTypeI();
				if func3 & 0b11 == 0b01 { // Shift
					insn.imm_i &= 0b11_1111;
				}
			}
			case 0b0110011; { // R-type
				if func3 == {
					case 0b000; insn.op = ifx func7 then .SUB else .ADD;
					case 0b001; insn.op = .SLL;
					case 0b010; insn.op = .SLT;
					case 0b011; insn.op = .SLTU;
					case 0b100; insn.op = .XOR;
					case 0b101; insn.op = ifx func7 then .SRA else .SRL;
					case 0b110; insn.op = .OR;
					case 0b111; insn.op = .AND;
				}
				LoadTypeR();
			}
			case 0b0001111; { // MISC-MEM
				if func3 == {
					case 0; insn.op = .FENCE;
					case 1; insn.op = .FENCE_I;
				}
			}
			// case 0b1110011; { // SYSTEM
			// 	func12:= (cast,trunc(u16) code) >> 20;
			// 	if func12 == {
			// 		case 0; insn.op = .ECALL;
			// 		case 1; insn.op = .EBREAK;
			// 	}
			// }
			case 0; insn.op = .END_OF_PROGRAM;
			case; assert(false, "Unknown opcode: %", opcode);
		}

		array_add(*insns, insn);
		if code == 0 break;
	}
	return insns;
}