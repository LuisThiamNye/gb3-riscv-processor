
#load "decoder.jai";
#load "vm.jai";

enable_debugger:= false;
DATA_SECTION_OFFSET :: 4096;
LED_REG_ADDR :: 0x2000;

main :: () {
	defer log("Done.");

	args:= get_command_line_arguments();
	if array_find(args, "debug") enable_debugger = true;

	PROGRAMS_DIR :: "../processor/programs";
	program_data_text, ok:= read_entire_file(join(PROGRAMS_DIR, "/data.hex"));
	assert(ok);
	program_str:, ok = read_entire_file(join(PROGRAMS_DIR, "/program.hex"));
	assert(ok);

	program_data:= hex_file_to_binary(program_data_text);

	insns:= decode_program_hex(program_str);
	for x: insns {
		log("% %", it_index, x);
	}

	log("Static instructions: %", insns.count - 1);
	log("Data section size: %", program_data.count);

	Entry :: struct {
		op: Opcode;
		freq: int;
	}

	static_insn_type_frequencies: [#run enum_highest_value(Opcode)+1]s32;
	for insn: insns {
		static_insn_type_frequencies[insn.op] += 1;
	}
	{
		entries: [..]Entry;
		for static_insn_type_frequencies {
			if it == 0 continue;
			op:= cast(Opcode) it_index;
			if op == .END_OF_PROGRAM continue;
			array_add(*entries, .{op, it});
		}
		quick_sort(entries, (a, b) => b.freq - a.freq);
		print("Static distribution:\n");
		for entries {
			log("%  %", it.freq, it.op);
		}

		unused_ops: [..]Opcode;
		for static_insn_type_frequencies {
			if it == 0 {
				array_add(*unused_ops, xx it_index);
			}
		}
		log("Unused ops: %", unused_ops);
	}

	memory:= NewArray(1024 * 1024, u8, alignment=16);
	assert(program_data.count <= 1024);
	memcpy(memory.data, program_data.data, program_data.count); // Data section.

	vm: Rvm;
	vm.enabled = true;
	vm.insns = insns;
	vm.memory = memory;
	vm.min_memory_addr = DATA_SECTION_OFFSET;
	vm.registers[1] = xx (4*(insns.count-1)); // To prevent looping, set the return address.
	run_vm(*vm);

	log("Dynamic instructions: %", vm.stats.n_dynamic_insns);

	entries: [..]Entry;
	for vm.stats.insn_type_frequencies {
		if it == 0 continue;
		op:= cast(Opcode) it_index;
		if op == .END_OF_PROGRAM continue;
		array_add(*entries, .{op, it});
	}
	quick_sort(entries, (a, b) => b.freq - a.freq);
	print("Dynamic distribution:\n");
	for entries {
		log("%  %", it.freq, it.op);
	}

	unused_ops: [..]Opcode;
	for vm.stats.insn_type_frequencies {
		if it == 0 {
			array_add(*unused_ops, xx it_index);
		}
	}
	log("Unused ops: %", unused_ops);

	led_reg:= (cast(*u8) get_memory_pointer(*vm, LED_REG_ADDR)).*;
	print("LED register: %\n", FormatInt.{value=led_reg, base=2});
}

// R: 	func7 		| rs2 	| rs1 | func3 	| rd | opcode
// I: 	imm_i 					| rs1 | func3 	| rd | opcode
// SB: 	imm_sb2 	| rs2 	| rs1 | func3 	| imm_sb1 | opcode
// UJ: 	imm_uj											| rd | opcode
Insn :: struct {
	op: Opcode;

	rd: u8;
	rs1: u8;
	rs2: u8;

	imm: s32;

	#place imm;
	imm_i: s32;

	#place imm;
	imm_sb: s32;

	#place imm;
	imm_uj: s32;
}

Opcode :: enum u8 {
	END_OF_PROGRAM;

	// R-type
	ADD;
	SUB;
	SLL;
	SLT;
	SLTU;
	SRA;
	SRL;
	XOR;
	OR;
	AND;

	// I-type
	ADDI;
	SLTI;
	SLTIU;
	XORI;
	ORI;
	ANDI;
	SLLI;
	SRLI;
	SRAI;

	LB;
	LH;
	LW;
	LBU;
	LHU;

	// S-type
	SB;
	SH;
	SW;

	// B-type
	BEQ;
	BNE;
	BLT;
	BGE;
	BLTU;
	BGEU;

	// U-type
	LUI;
	AUIPC;


	JAL; // J-type
	JALR; // I-type

	// Other
	FENCE;
	FENCE_I;
	// ECALL;
	// EBREAK;
}

#import "Basic";
#import "String";
#import "Math";
#import "File";
#import "Sort";
