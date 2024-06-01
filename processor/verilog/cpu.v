`include "../include/defines.v"
`include "../include/sail-core-defines.v"

module Cpu #(
		parameter INSN_INDEX_WIDTH = `INSN_INDEX_WIDTH
	)(
		input clk,
		input clk_main,
		input proc_stalled,

		input [31:0] 	insnMem_out,
		output [INSN_INDEX_WIDTH-1:0] 	insnMem_index,

		input [31:0]		dataMem_out,
		output [31:0] 	dataMem_addr,
		output [31:0] 	dataMem_write_data,
		output 				dataMem_memwrite,
		output 				dataMem_memread,
		output [3:0] 	dataMem_type_mask,

		output alu_stall,
	);

	//
	// Instruction Fetch Stage
	// ································································

	reg [INSN_INDEX_WIDTH-1:0] fe__pc_current = 0;

	// Adder pc_adder( // Increments the program counter.
	// 	.input1 (fe__pc_current),
	// 	.input2 (32'b1),
	// 	.out (fe__pc_incremented),
	// 	.clk (clk)
	// );
	wire [INSN_INDEX_WIDTH-1:0] fe__pc_incremented = fe__pc_current + 1; // @NonDSPAdd

	Mux2to1 insn_mux(
		.input0 (insnMem_out),
		.input1 (32'b0),
		.select (branch_jump_trigger | predict | mistake_trigger | dc_x__fence_signal), // Used for flushing.
		.out (fe_x__insn)
	);
	wire [31:0] fe_x__insn;

	Mux2to1 #(.WIDTH(INSN_INDEX_WIDTH)) fence_mux(
		.input0 (fe__pc_incremented),
		.input1 (fe__pc_current),
		.select (dc_x__fence_signal),
		.out (fe_x__pc_next_successive)
	);
	wire [INSN_INDEX_WIDTH-1:0] fe_x__pc_next_successive;

	assign insnMem_index = fe__pc_current;

	always @(posedge clk) begin
		dc__insn <= fe_x__insn;
		dc__insn_index <= fe__pc_current;
	end

	//
	// Decode Stage
	// ································································

	reg [31:0] dc__insn = 0;
	reg [INSN_INDEX_WIDTH-1:0] dc__insn_index = 0;

	`define X(x) wire dc__cu_``x;
	`CONTROL_UNIT_FLAGS_X
	`undef X

	Control_Unit control_unit(
		.opcode ({dc__insn[6:0]}),

		`define X(x) .x (dc__cu_``x),
		`CONTROL_UNIT_FLAGS_X
		`undef X

		.fence (dc_x__fence_signal),
	);
	wire dc_x__fence_signal; // Used in fe_ and dc_ stages.

	`define CU_FLAGS_ASSIGN(i, x, PREFIX) assign PREFIX``__cuflags[i] = PREFIX``__cu_``x;
	`define CU_FLAGS_OUT_WIRE(i, x, PREFIX) wire PREFIX``__cu_out_``x = PREFIX``__cuflags_out[i];

	`define DC_EX__CU_MUX_X \
		`X(0, Jalr) \
		`X(1, AluImmediateOperand) \
		`X(2, Lui) \
		`X(3, Auipc) \
		`X(4, Branch) \
		`X(5, MemRead) \
		`X(6, MemWrite) \
		`X(7, RegWrite) \
		`X(8, MemtoReg) \
		`X(9, Jump) \

	wire [9:0] dc__cuflags;
	wire [9:0] dc__cuflags_out;

	`define X(i, x) `CU_FLAGS_ASSIGN(i, x, dc)
	`DC_EX__CU_MUX_X
	`undef X
	`define X(i, x) `CU_FLAGS_OUT_WIRE(i, x, dc)
	`DC_EX__CU_MUX_X
	`undef X

	Mux2to1 #(.WIDTH($bits(dc__cuflags))) cont_mux(
		.input0(dc__cuflags),
		.input1(10'b0),
		.select(branch_jump_trigger | mistake_trigger), // Used for flushing.
		.out(dc__cuflags_out),
	);

	Register_File register_file(
		.clk (clk),
		.write (mm__cu_RegWrite),
		.wrAddr (mm_x__insn_rd),
		.wrData (mm_x__reg_value_to_write),
		.rdAddrA (fe_x__insn[19:15]), // rs1
		.rdDataA (dc__rs1_out),
		.rdAddrB (fe_x__insn[24:20]), // rs2
		.rdDataB (dc__rs2_out)
	);
	wire [31:0]	dc__rs1_out;
	wire [31:0]	dc__rs2_out;

	Alu_Control_Unit alu_control(
		.opcode (dc__insn[6:0]),
		.func_code ({dc__insn[30], dc__insn[14:12]}),
		.alu_ctl (dc__alu_ctl)
	);
	wire [6:0]	dc__alu_ctl;

	Immediate_Generator immediate_generator(
		.insn(dc__insn),
		.imm(dc__imm_value)
	);
	wire [31:0]	dc__imm_value;

	Type_Mask_Generator type_mask_gen(
		.func3 (dc__insn[14:12]),
		.type_mask (dc__dataMem_type_mask)
	);
	wire [3:0] dc__dataMem_type_mask;

	always @(posedge clk) begin
		ex__insn_rd <= dc__insn[11:7];
		ex__imm_value <= dc__imm_value;
		ex__dataMem_type_mask <= dc__dataMem_type_mask;
		ex__alu_ctl <= dc__alu_ctl;
		ex__predict <= predict;

		ex_wb__insn_immI <= dc__insn[31:20];
		ex_x__insn_index <= dc__insn_index;
		ex_wb__rs1_out <= dc__rs1_out;
		ex_wb__rs2_out <= dc__rs2_out;
		ex_wb__rs1_index <= dc__insn[19:15];
		ex_wb__rs2_index <= dc__insn[24:20];

		`define X(i, x) ex__cu_``x <= dc__cuflags_out[i];
		`DC_EX__CU_MUX_X
		`undef X

		ex__alu_stalled <= dc__alu_stalled;
	end

	// wire dc__alu_stalled = dc__alu_ctl[3:0] == `ALUCTL_3to0_ADD || dc__alu_ctl[3:0] == `ALUCTL_3to0_SRL || dc__alu_ctl[3:0] == `ALUCTL_3to0_SRA || dc__alu_ctl[3:0] == `ALUCTL_3to0_SLL;
	wire dc__alu_stalled = dc__alu_ctl[3:0] == `ALUCTL_3to0_ADD;

	//
	// Execute stage
	// ································································

	reg [4:0] 	ex__insn_rd = 0;
	reg [3:0] 	ex__dataMem_type_mask = 0;
	reg [6:0] 	ex__alu_ctl = 0;
	reg [31:0] 	ex__imm_value = 0;
	reg ex__predict = 0;
	reg ex__alu_stalled = 0;
	
	reg [11:0] 	ex_wb__insn_immI = 0;
	reg [INSN_INDEX_WIDTH-1:0] 	ex_x__insn_index = 0;
	reg [31:0] 	ex_wb__rs2_out = 0;
	reg [31:0] 	ex_wb__rs1_out = 0;
	reg [4:0] 	ex_wb__rs2_index = 0;
	reg [4:0] 	ex_wb__rs1_index = 0;
	
	`define X(_, x) reg ex__cu_``x = 0;
	`DC_EX__CU_MUX_X
	`undef X

	`define EX_MEM__CU_MUX_X \
		`X(0, Auipc) \
		`X(1, Branch) \
		`X(2, MemRead) \
		`X(3, MemWrite) \
		`X(4, RegWrite) \
		`X(5, MemtoReg) \
		`X(6, Jump) \

	wire [6:0] ex__cuflags;
	wire [6:0] ex__cuflags_out;

	`define X(i, x) `CU_FLAGS_ASSIGN(i, x, ex)
	`EX_MEM__CU_MUX_X
	`undef X
	`define X(i, x) `CU_FLAGS_OUT_WIRE(i, x, ex)
	`EX_MEM__CU_MUX_X
	`undef X

	Mux2to1 #(.WIDTH($bits(ex__cuflags)+1)) ex_cont_mux(
		.input0 ({ex__cuflags, ex__predict}),
		.input1 (8'b0),
		.select (branch_jump_trigger),
		.out ({ex__cuflags_out, ex__predict_out})
	);
	wire ex__predict_out;

	// For instructions that calculate an instruction address:
	// JALR calculates the jump address relative to a register value.
	// All others (BEQ, JAL, AUIPC) calculate the target relative to the instruction address.
	Mux2to1 #(.WIDTH(INSN_INDEX_WIDTH)) addr_base_mux(
		.input0 (ex_x__insn_index),
		.input1 (wb_x__rs1_fwd_value[INSN_INDEX_WIDTH-1+2:2]),
		.select (ex__cu_Jalr),
		.out (ex__jump_target_index_base)
	);
	wire [INSN_INDEX_WIDTH-1:0] ex__jump_target_index_base;

	// Adder jump_target_adder(
	// 	.input1 (ex__jump_target_index_base),
	// 	.input2 (ex__imm_value[INSN_INDEX_WIDTH-1+2:2]),
	// 	.out (ex__jump_target_index),
	// 	.clk (clk)
	// );
	wire [INSN_INDEX_WIDTH-1:0] ex__jump_target_index = ex__jump_target_index_base + ex__imm_value[INSN_INDEX_WIDTH-1+2:2]; // @NonDSPAdd

	Mux2to1 alu_mux(
		.input0 (wb_x__rs2_fwd_value),
		.input1 (ex__imm_value),
		.select (ex__cu_AluImmediateOperand),
		.out (ex__alu_operand_2)
	);
	wire [31:0]	ex__alu_operand_2;

	Alu alu_main(
		.alu_ctl (ex__alu_ctl),
		.A (wb_x__rs1_fwd_value),
		.B (ex__alu_operand_2),
		.result (ex__alu_result),
		.branch_active (ex__alu_branch_active),
		.clk (clk),
		.clk_main (clk_main),
		.alu_stall (alu_stall),
		.alu_stall_type (ex__alu_stalled),
		.dc__alu_stalled (dc__alu_stalled),
		.proc_stalled (proc_stalled),
	);
	wire [31:0]	ex__alu_result;
	wire ex__alu_branch_active;

	Mux2to1 lui_mux(
		.input0 (ex__alu_result),
		.input1 (ex__imm_value),
		.select (ex__cu_Lui),
		.out (ex__alu_or_lui_result)
	);
	wire [31:0] ex__alu_or_lui_result;

	assign dataMem_addr = ex__alu_or_lui_result;
	assign dataMem_write_data = wb_x__rs2_fwd_value;
	assign dataMem_memwrite = ex__cu_out_MemWrite;
	assign dataMem_memread = ex__cu_out_MemRead;
	assign dataMem_type_mask = ex__dataMem_type_mask;

	always @(posedge clk) begin
		mm_x__insn_immI <= ex_wb__insn_immI;
		mm_x__insn_rd <= ex__insn_rd;
		mm__alu_or_lui_result <= ex__alu_or_lui_result;
		mm__alu_branch_active <= ex__alu_branch_active;
		mm_x__jump_target_index <= ex__jump_target_index;
		// mm__insn_index <= ex_x__insn_index;
		mm__predict <= ex__predict_out;

		`define X(i, x) mm__cu_``x <= ex__cuflags_out[i];
		`EX_MEM__CU_MUX_X
		`undef X
	end

	//
	// Memory Access Stage
	// ································································

	// reg [INSN_INDEX_WIDTH-1:0] 	mm__insn_index = 0;
	reg [31:0] 	mm__alu_or_lui_result = 0;
	reg mm__alu_branch_active = 0;
	reg mm__predict = 0;

	reg [11:0] 	mm_x__insn_immI = 0;
	reg [4:0] 	mm_x__insn_rd = 0;	
	reg [INSN_INDEX_WIDTH-1:0] 	mm_x__jump_target_index = 0;
	
	`define X(_, x) reg mm__cu_``x = 0;
	`EX_MEM__CU_MUX_X
	`undef X

	Branch_Decider branch_decide(
		.is_branch (mm__cu_Branch),
		.is_jump (mm__cu_Jump),
		.predicted (mm__predict),
		.branch_active (mm__alu_branch_active),

		.o_mispredict (mistake_trigger),
		.o_should_branch (mm_x__actual_branch_decision),
		.o_branch_jump_trigger (branch_jump_trigger)
	);
	wire mistake_trigger;
	wire mm_x__actual_branch_decision;
	wire branch_jump_trigger;

	Mux2to1 auipc_mux(
		.input0 (mm__alu_or_lui_result),
		.input1 ({(30-INSN_INDEX_WIDTH)'b0, mm_x__jump_target_index, 2'b0}),
		.select (mm__cu_Auipc),
		.out (mm__alu_or_lui_or_auipc_result)
	);
	wire [31:0]	mm__alu_or_lui_or_auipc_result;

	// A copy of the writeback wb_mux, but in MEM stage.
	Mux2to1 mem_regwb_mux(
		.input0 (mm__alu_or_lui_or_auipc_result),
		.input1 (dataMem_out),
		.select (mm__cu_MemtoReg),
		.out (mm__lui_or_auipc_or_memload_result)
	);
	wire[31:0] mm__lui_or_auipc_or_memload_result;

	Mux2to1 reg_dat_mux(
		.input0 (mm__lui_or_auipc_or_memload_result),
		.input1 ({(30-INSN_INDEX_WIDTH)'b0, ex_x__insn_index, 2'b0}),
		.select (mm__cu_Jump),
		.out (mm_x__reg_value_to_write)
	);
	wire [31:0]	mm_x__reg_value_to_write;

	Mux2to1 dataMemOut_fwd_mux(
		.input0 (mm__alu_or_lui_result),
		.input1 (dataMem_out),
		.select (mm__cu_MemtoReg),
		.out (mm__alu_or_lui_or_memload_result)
	);
	wire [31:0]	mm__alu_or_lui_or_memload_result;

	always @(posedge clk) begin
		wb__insn_immI <= mm_x__insn_immI;
		wb__insn_rd <= mm_x__insn_rd;
		wb__dataMem_out <= dataMem_out;
		wb__alu_or_lui_or_auipc_result <= mm__alu_or_lui_or_auipc_result;

		wb__cu_RegWrite <= mm__cu_RegWrite;
		wb__cu_MemtoReg <= mm__cu_MemtoReg;
		wb__cu_Jump <= mm__cu_Jump;
	end

	//
	// Writeback to Register Stage
	// ································································

	reg [11:0] 	wb__insn_immI = 0;
	reg [4:0] 	wb__insn_rd = 0;
	reg [31:0] 	wb__dataMem_out = 0;
	reg [31:0] 	wb__alu_or_lui_or_auipc_result = 0;
	reg wb__cu_RegWrite = 0;
	reg wb__cu_MemtoReg = 0;
	reg wb__cu_Jump = 0;

	Mux2to1 wb_mux(
		.input0 (wb__alu_or_lui_or_auipc_result),
		.input1 (wb__dataMem_out),
		.select (wb__cu_MemtoReg),
		.out (wb__alu_or_lui_or_auipc_or_memload_result)
	);
	wire [31:0] wb__alu_or_lui_or_auipc_or_memload_result;

	Forwarding_Unit forwarding_unit(
		.rs1 (ex_wb__rs1_index),
		.rs2 (ex_wb__rs2_index),
		.mem_rd_index (mm_x__insn_rd),
		.wb_rd_index (wb__insn_rd),
		.mem_cu_RegWrite (mm__cu_RegWrite),
		.wb_cu_RegWrite (wb__cu_RegWrite),

		.mem_fwd1 (wb__memfwd1_enable),
		.mem_fwd2 (wb__memfwd2_enable),
		.wb_fwd1 (wb__wbfwd1_enable),
		.wb_fwd2 (wb__wbfwd2_enable)
	);
	wire wb__memfwd1_enable;
	wire wb__memfwd2_enable;
	wire wb__wbfwd1_enable;
	wire wb__wbfwd2_enable;

	Mux2to1 memfwd1_mux(
		.input0 (ex_wb__rs1_out),
		.input1 (mm__alu_or_lui_or_memload_result),
		.select (wb__memfwd1_enable),
		.out (wb__memfwd1_mux_out)
	);
	wire [31:0]	wb__memfwd1_mux_out;

	Mux2to1 memfwd2_mux(
		.input0 (ex_wb__rs2_out),
		.input1 (mm__alu_or_lui_or_memload_result),
		.select (wb__memfwd2_enable),
		.out (wb__memfwd2_mux_out)
	);
	wire [31:0]	wb__memfwd2_mux_out;

	// Values are forwarded to the execution stage.

	Mux2to1 wbfwd1_mux(
		.input0 (wb__memfwd1_mux_out),
		.input1 (wb__alu_or_lui_or_auipc_or_memload_result),
		.select (wb__wbfwd1_enable),
		.out (wb_x__rs1_fwd_value)
	);
	wire [31:0]	wb_x__rs1_fwd_value;

	Mux2to1 wbfwd2_mux(
		.input0 (wb__memfwd2_mux_out),
		.input1 (wb__alu_or_lui_or_auipc_or_memload_result),
		.select (wb__wbfwd2_enable),
		.out (wb_x__rs2_fwd_value)
	);
	wire [31:0]	wb_x__rs2_fwd_value;

	//
	// Branch Predictor
	// ································································

	Branch_Predictor branch_predictor(
		.clk (clk),
		.dc_is_branch (dc__cu_out_Branch),
		.insn_index (dc__insn_index),
		.imm_offset (dc__imm_value),

		.mm_is_branch (mm__cu_Branch),
		.actual_branch_decision (mm_x__actual_branch_decision),

		// Outputs
		.jump_target_index (bp__jump_target_index),
		.prediction (predict)
	);
	wire [INSN_INDEX_WIDTH-1:0] bp__jump_target_index;
	wire predict;

	Mux2to1 #(.WIDTH(INSN_INDEX_WIDTH)) branch_predictor_mux(
		.input0 (fe_x__pc_next_successive),
		.input1 (bp__jump_target_index),
		.select (predict),
		.out (bp__predicted_next_insn_index)
	);
	wire [INSN_INDEX_WIDTH-1:0] bp__predicted_next_insn_index;

	Mux2to1 #(.WIDTH(INSN_INDEX_WIDTH)) mistaken_branch_mux(
		.input0 (bp__predicted_next_insn_index),
		.input1 (ex_x__insn_index),
		.select (mistake_trigger),
		.out (bp__pc_next1)
	);
	wire [INSN_INDEX_WIDTH-1:0] bp__pc_next1;

	Mux2to1 #(.WIDTH(INSN_INDEX_WIDTH)) pc_mux(
		.input0 (bp__pc_next1),
		.input1 (mm_x__jump_target_index),
		.select (branch_jump_trigger),
		.out (bp__pc_next2)
	);
	wire [INSN_INDEX_WIDTH-1:0] bp__pc_next2;

	always @(posedge clk) begin
		fe__pc_current <= bp__pc_next2;
	end

endmodule
