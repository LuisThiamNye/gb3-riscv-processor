
Rvm :: struct {
	pc: sReg;
	insns: []Insn;
	registers: [32]u32;
	memory: []u8;
	min_memory_addr: s32;

	enabled: bool;

	stats: Stats;
}

Stats :: struct {
	n_dynamic_insns: int;
	insn_type_frequencies: [#run enum_highest_value(Opcode)+1]s32;
}

sReg :: s32;
uReg :: u32;

get_memory_pointer :: (vm: *Rvm, addr: int) -> *void {
	if addr < vm.min_memory_addr {
		assert(false, "Access violation: %", addr);
	}
	idx:= addr - vm.min_memory_addr;
	if idx >= vm.memory.count {
		assert(false, "Access violation: %", addr);
	}
	return *vm.memory[addr - vm.min_memory_addr];
}

execute_insn :: (vm: *Rvm) {
	pc:= vm.pc;
	insn:= vm.insns[pc>>2];
	vm.pc = pc + 4;

	vm.registers[0] = 0;

	vm.stats.n_dynamic_insns += 1;
	vm.stats.insn_type_frequencies[insn.op] += 1;

	RegSet :: (idx: int, value: $T) -> T #expand {
		#assert size_of(T) <= 4;
		R :: #ifx T == s8 || T == s16 || T == s32 then s32 else u32;
		(cast(*R) *vm.registers[idx]).* = cast(R) value;
	}
	RegGet :: (idx: int, $signed:= false, $T: Type = uReg) -> T #modify {
		if signed {T = sReg;} return true;
	} #expand {
		// T :: #ifx signed sReg else uReg;
		assert(idx > 0 || vm.registers[0] == 0);
		return (cast(*T) *vm.registers[idx]).*;
	}

	BinopR :: (code: Code, $signed:= false) #expand {
		rs1:= RegGet(insn.rs1, signed);
		rs2:= RegGet(insn.rs2, signed);
		#no_aoc {RegSet(insn.rd, #insert,scope() code);}
	}

	BinopI :: (code: Code, $signed:= false) #expand {
		rs1:= RegGet(insn.rs1, signed);
		imm:= cast,trunc(type_of(rs1)) cast(sReg) insn.imm_i;
		#no_aoc {RegSet(insn.rd, #insert,scope() code);}
	}

	Load :: (T: Type) #expand {
		addr:= cast(int) RegGet(insn.rs1, signed=true) + insn.imm_i;
		ptr:= cast(*T) get_memory_pointer(vm, addr);
		RegSet(insn.rd, ptr.*);
		if enable_debugger {
			print("      -- @% = %\n", addr, ptr.*);
		}
	}
	Store :: (T: Type) #expand {
		addr:= cast(int) RegGet(insn.rs1, signed=true) + insn.imm_sb;
		ptr:= cast(*T) get_memory_pointer(vm, addr);
		src:= cast(*T) *vm.registers[insn.rs2];
		ptr.* = src.*;
		if enable_debugger {
			print("      -- @% <- %\n", addr, ptr.*);
		}
	}
	Branch :: (code: Code, $signed:= false) #expand {
		rs1:= RegGet(insn.rs1, signed);
		rs2:= RegGet(insn.rs2, signed);
		if #insert,scope() code {
			assert(insn.imm_sb & 0b11 == 0);
			vm.pc = pc + insn.imm_sb;
		}
	}

	if insn.op == {
		// R-type
		case .ADD; BinopR(#code rs1 + rs2);
		case .SUB; BinopR(#code rs1 - rs2);
		case .XOR; BinopR(#code rs1 ^ rs2);
		case .OR; BinopR(#code rs1 | rs2);
		case .AND; BinopR(#code rs1 & rs2);
		case .SLT; BinopR(#code rs1 < rs2, signed=true);
		case .SLTU; BinopR(#code rs1 < rs2, signed=false);
		case .SLL; BinopR(#code rs1 << rs2);
		case .SRL; BinopR(#code rs1 >> rs2, signed=false);
		case .SRA; BinopR(#code rs1 >> rs2, signed=true);

		// I-type
		case .ADDI; BinopI(#code rs1 + imm);
		case .XORI; BinopI(#code rs1 ^ imm);
		case .ORI; BinopI(#code rs1 | imm);
		case .ANDI; BinopI(#code rs1 & imm);
		case .SLTI; BinopI(#code rs1 < imm, signed=true);
		case .SLTIU; BinopI(#code rs1 < imm, signed=false);
		case .SLLI; BinopI(#code rs1 << imm);
		case .SRLI; BinopI(#code rs1 >> imm, signed=false);
		case .SRAI; BinopI(#code rs1 >> imm, signed=true);

		case .LB; Load(s8);
		case .LH; Load(s16);
		case .LW; Load(s32);
		case .LBU; Load(u8);
		case .LHU; Load(u16);

		// S-type
		case .SB; Store(u8);
		case .SH; Store(u16);
		case .SW; Store(u32);

		// B-type
		case .BEQ; Branch(#code rs1 == rs2);
		case .BNE; Branch(#code rs1 != rs2);
		case .BLT; Branch(#code rs1 < rs2, signed=true);
		case .BGE; Branch(#code rs1 >= rs2, signed=true);
		case .BLTU; Branch(#code rs1 < rs2, signed=false);
		case .BGEU; Branch(#code rs1 >= rs2, signed=false);

		// U-type
		case .LUI; RegSet(insn.rd, insn.imm_uj);
		case .AUIPC; RegSet(insn.rd, pc + insn.imm_uj);

		// J-type
		case .JAL; {
			RegSet(insn.rd, pc + 4); // Store the pc of the next instruction.
			assert(insn.imm_uj & 0b11 == 0);
			vm.pc = pc + insn.imm_uj;
		}

		// I-type
		case .JALR; {
			rs1:= RegGet(insn.rs1, signed=true);
			RegSet(insn.rd, pc + 4); // Store the pc of the next instruction.
			assert(insn.imm_i & 0b11 == 0);
			vm.pc = rs1 + insn.imm_i;
		}

		// Other
		case .FENCE; assert(false);
		case .FENCE_I; assert(false);
		case .END_OF_PROGRAM; vm.enabled = false;
		case; assert(false, "Unknown instruction.");
	}
}

run_vm :: (vm: *Rvm) {
	while vm.enabled {
		if enable_debugger
		then execute_insn2(vm);
		else execute_insn(vm);
	}
}

execute_insn2 :: (vm: *Rvm) {

	pc:= vm.pc;
	insn:= vm.insns[pc>>2];
	log(">> % | %", pc>>2, insn);

	regs:= vm.registers;
	execute_insn(vm);

	any_changed:= false;
	for vm.registers {
		if it != regs[it_index] {any_changed = true; break;}
	}
	if any_changed {
		print("    ** ");
		for vm.registers {
			if it != regs[it_index] {
				print("%(% -> %)", it_index, regs[it_index], it);
			}
		}
		print("\n");
	}
}