`include "../include/defines.v"

module Cpu(
		input clk,

		input [31:0] 	insn_mem_out,
		output [31:0] 	insn_mem_in,

		input [31:0]		data_mem_out,
		output [31:0] 	data_mem_addr,
		output [31:0] 	data_mem_WrData,
		output 				data_mem_memwrite,
		output 				data_mem_memread,
		output [3:0] 	data_mem_sign_mask,
	);

	// Program Counter
	wire [31:0]	pc_mux0;
	wire				pc_src;
	wire [31:0]	insn_mux_out;
	wire [31:0]	fence_mux_out;

	//
	// Instruction Fetch Stage
	// ································································

	wire [31:0]	fe__pc_in;
	wire [31:0]	fe__pc_out;

	// Used in fe_ and dc_ stages.
	wire fence_signal;

	Mux2to1 pc_mux(
		.input0 (pc_mux0),
		.input1 (mm_x__jump_target_addr),
		.select (pc_src),
		.out (fe__pc_in)
	);

	Adder pc_adder( // Increments the program counter.
		.input1 (fe__pc_out),
		.input2 (32'b100),
		.out (fe__pc_next),
		.clk (clk)
	);
	wire [31:0] fe__pc_next;

	Program_Counter program_counter(
		.addr_in (fe__pc_in),
		.addr_out (fe__pc_out),
		.clk (clk)
	);

	Mux2to1 insn_mux(
		.input0 (insn_mem_out),
		.input1 (32'b0),
		.select (pc_src | predict | mistake_trigger | fence_signal), // Used for flushing.
		.out (insn_mux_out)
	);

	Mux2to1 fence_mux(
		.input0 (fe__pc_next),
		.input1 (fe__pc_out),
		.select (fence_signal),
		.out (fence_mux_out)
	);

	assign insn_mem_in = fe__pc_out;

	always @(posedge clk) begin
		dc__insn <= insn_mux_out;
		dc__insn_addr <= fe__pc_out;
	end

	//
	// Decode Stage
	// ································································

	reg [31:0] dc__insn = 0;
	reg [31:0] dc__insn_addr = 0;

	wire [31:0]	dc__regA_out;
	wire [31:0]	dc__regB_out;
	wire [31:0]	dc__imm_out;
	wire [31:0]	dc__regA_mux_out;
	wire [31:0]	dc__regB_mux_out;
	wire [4:0]	dc__regA_addrFwdFlush_mux_out;
	wire [4:0]	dc__regB_addrFwdFlush_mux_out;
	wire [31:0]	dc__rdValOut_CSR;
	wire [3:0]	dc__dataMem_sign_mask;
	wire [6:0]	dc__alu_ctl;

	// Used by dc_ and wb_ stages.
	wire [31:0]	reg_dat_mux_out;

	`define X(x) wire dc__cu_``x;
	`CONTROL_UNIT_FLAGS_X
	`undef X

	Control_Unit control_unit(
		.opcode ({dc__insn[6:0]}),

		`define X(x) .x (dc__cu_``x),
		`CONTROL_UNIT_FLAGS_X
		`undef X

		.fence (fence_signal),
	);

	`define CU_FLAGS_ASSIGN(i, x, PREFIX) assign PREFIX``__cuflags[i] = PREFIX``__cu_``x;
	`define CU_FLAGS_OUT_WIRE(i, x, PREFIX) wire PREFIX``__cu_out_``x = PREFIX``__cuflags_out[i];

	`define DC_EX__CU_MUX_X \
		`X(0, Jalr) \
		`X(1, ALUSrc) \
		`X(2, Lui) \
		`X(3, Auipc) \
		`X(4, Branch) \
		`X(5, MemRead) \
		`X(6, MemWrite) \
		`X(7, CSRR) \
		`X(8, RegWrite) \
		`X(9, MemtoReg) \
		`X(10, Jump) \

	wire [10:0] dc__cuflags;
	wire [10:0] dc__cuflags_out;

	`define X(i, x) `CU_FLAGS_ASSIGN(i, x, dc)
	`DC_EX__CU_MUX_X
	`undef X
	`define X(i, x) `CU_FLAGS_OUT_WIRE(i, x, dc)
	`DC_EX__CU_MUX_X
	`undef X

	Mux2to1_11bit cont_mux(
		.input0(dc__cuflags),
		.input1(11'b0),
		.select(pc_src | mistake_trigger), // Used for flushing.
		.out(dc__cuflags_out),
	);

	Register_File register_file(
		.clk (clk),
		.write (mm__cu_RegWrite),
		.wrAddr (mm_x__insn_rd),
		.wrData (reg_dat_mux_out),
		.rdAddrA (insn_mux_out[19:15]),
		.rdDataA (dc__regA_out),
		.rdAddrB (insn_mux_out[24:20]),
		.rdDataB (dc__regB_out)
	);

	Alu_Control_Unit alu_control(
		.opcode (dc__insn[6:0]),
		.func_code ({dc__insn[30], dc__insn[14:12]}),
		.alu_ctl (dc__alu_ctl)
	);

	Immediate_Generator immediate_generator(
		.insn(dc__insn),
		.imm(dc__imm_out)
	);

	Sign_Mask_Generator sign_mask_gen(
		.func3 (dc__insn[14:12]),
		.sign_mask (dc__dataMem_sign_mask)
	);

	Csr_File control_and_status_registers(
		.clk (clk),
		.write (wb__cu_CSRR), // TODO
		.wrAddr_CSR (wb__insn_immI),
		.wrVal_CSR (wb__lui_result),
		.rdAddr_CSR (insn_mux_out[31:20]),
		.rdVal_CSR (dc__rdValOut_CSR)
	);

	wire dc__CSRRI = dc__cu_CSRR & (dc__insn[14]);

	Mux2to1 regA_mux(
		.input0 (dc__regA_out),
		.input1 ({27'b0, dc__insn[19:15]}),
		.select (dc__CSRRI),
		.out (dc__regA_mux_out)
	);

	Mux2to1 regB_mux(
		.input0 (dc__regB_out),
		.input1 (dc__rdValOut_CSR),
		.select (dc__cu_CSRR),
		.out (dc__regB_mux_out)
	);

	Mux2to1_5bit regA_AddrFwdFlush_mux( // TODO cleanup
		.input0 ({dc__insn[19:15]}),
		.input1 (5'b0),
		.select (dc__CSRRI),
		.out (dc__regA_addrFwdFlush_mux_out)
	);

	Mux2to1_5bit regB_AddrFwdFlush_mux( // TODO cleanup
		.input0 ({dc__insn[24:20]}),
		.input1 (5'b0),
		.select (dc__cu_CSRR),
		.out (dc__regB_addrFwdFlush_mux_out)
	);

	always @(posedge clk) begin
		ex__insn_rd <= dc__insn[11:7];
		ex__imm_value <= dc__imm_out;
		ex__dataMem_sign_mask <= dc__dataMem_sign_mask;
		ex__alu_ctl <= dc__alu_ctl;
		ex__predict <= predict;

		ex_wb__insn_immI <= dc__insn[31:20];
		ex_wb__insn_addr <= dc__insn_addr;
		ex_wb__regA_mux_out <= dc__regA_mux_out;
		ex_wb__regB_mux_out <= dc__regB_mux_out;
		ex_wb__regA_addrFwdFlush_mux_out <= dc__regA_addrFwdFlush_mux_out;
		ex_wb__regB_addrFwdFlush_mux_out <= dc__regB_addrFwdFlush_mux_out;

		`define X(i, x) ex__cu_``x <= dc__cuflags_out[i];
		`DC_EX__CU_MUX_X
		`undef X
	end

	//
	// Execute stage
	// ································································

	reg [4:0] 	ex__insn_rd = 0;
	reg [3:0] 	ex__dataMem_sign_mask = 0;
	reg [6:0] 	ex__alu_ctl = 0;
	reg [31:0] 	ex__imm_value = 0;
	reg ex__predict = 0;
	
	reg [11:0] 	ex_wb__insn_immI = 0;
	reg [31:0] 	ex_wb__insn_addr = 0;
	reg [31:0] 	ex_wb__regB_mux_out = 0;
	reg [31:0] 	ex_wb__regA_mux_out = 0;
	reg [4:0] 	ex_wb__regB_addrFwdFlush_mux_out = 0;
	reg [4:0] 	ex_wb__regA_addrFwdFlush_mux_out = 0;
	
	`define X(_, x) reg ex__cu_``x = 0;
	`DC_EX__CU_MUX_X
	`undef X

	`define EX_MEM__CU_MUX_X \
		`X(0, Auipc) \
		`X(1, Branch) \
		`X(2, MemRead) \
		`X(3, MemWrite) \
		`X(4, CSRR) \
		`X(5, RegWrite) \
		`X(6, MemtoReg) \
		`X(7, Jump) \

	wire [7:0] ex__cuflags;
	wire [7:0] ex__cuflags_out;

	`define X(i, x) `CU_FLAGS_ASSIGN(i, x, ex)
	`EX_MEM__CU_MUX_X
	`undef X
	`define X(i, x) `CU_FLAGS_OUT_WIRE(i, x, ex)
	`EX_MEM__CU_MUX_X
	`undef X

	Mux2to1_9bit ex_cont_mux(
		.input0 ({ex__cuflags, ex__predict}),
		.input1 (9'b0),
		.select (pc_src),
		.out ({ex__cuflags_out, ex__predict_out})
	);
	wire ex__predict_out;

	// JALR calculates the jump address relative to a register value.
	// All other jump instructions calculate the target relative to the instruction address.
	Mux2to1 addr_base_mux(
		.input0 (ex_wb__insn_addr),
		.input1 (wb_fwd1_mux_out),
		.select (ex__cu_Jalr),
		.out (ex__jump_target_addr_base)
	);
	wire [31:0] ex__jump_target_addr_base;

	Adder addr_adder(
		.input1 (ex__jump_target_addr_base),
		.input2 (ex__imm_value),
		.out (ex__jump_target_addr),
		.clk (clk)
	);
	wire [31:0] ex__jump_target_addr;

	Mux2to1 alu_mux(
		.input0 (wb_fwd2_mux_out),
		.input1 (ex__imm_value),
		.select (ex__cu_ALUSrc),
		.out (ex__alu_mux_out)
	);
	wire [31:0] ex__alu_mux_out;

	Alu alu_main(
		.alu_ctl (ex__alu_ctl),
		.A (wb_fwd1_mux_out),
		.B (ex__alu_mux_out),
		.result (ex__alu_result),
		.branch_active (ex__alu_branch_active),
		.clk (clk)
	);
	wire [31:0] ex__alu_result;
	wire ex__alu_branch_active;

	Mux2to1 lui_mux(
		.input0 (ex__alu_result),
		.input1 (ex__imm_value),
		.select (ex__cu_Lui),
		.out (ex__lui_result)
	);
	wire [31:0] ex__lui_result;

	assign data_mem_addr = ex__lui_result;
	assign data_mem_WrData = wb_fwd2_mux_out;
	assign data_mem_memwrite = ex__cu_out_MemWrite;
	assign data_mem_memread = ex__cu_out_MemRead;
	assign data_mem_sign_mask = ex__dataMem_sign_mask;

	always @(posedge clk) begin
		mm_x__insn_immI <= ex_wb__insn_immI;
		mm_x__insn_rd <= ex__insn_rd;
		mm__wb_fw2_mux_out <= wb_fwd2_mux_out;
		mm_x__lui_result <= ex__lui_result;
		mm__alu_branch_active <= ex__alu_branch_active;
		mm_x__jump_target_addr <= ex__jump_target_addr;
		mm__insn_addr <= ex_wb__insn_addr;
		mm__predict <= ex__predict_out;

		`define X(i, x) mm__cu_``x <= ex__cuflags_out[i];
		`EX_MEM__CU_MUX_X
		`undef X
	end

	//
	// Memory Access Stage
	// ································································

	reg [31:0] 	mm__wb_fw2_mux_out = 0;
	reg [31:0] 	mm__insn_addr = 0; // @Cleanup: This doesn't get used? Is that right?
	reg mm__alu_branch_active = 0;
	reg mm__predict = 0;

	reg [11:0] 	mm_x__insn_immI = 0;
	reg [4:0] 	mm_x__insn_rd = 0;	
	reg [31:0] 	mm_x__lui_result = 0;
	reg [31:0] 	mm_x__jump_target_addr = 0;
	
	`define X(_, x) reg mm__cu_``x = 0;
	`EX_MEM__CU_MUX_X
	`undef X

	wire [31:0]	mm__auipc_mux_out;
	wire [31:0]	mm__mem_csrr_mux_out;
	wire				mm_x__actual_branch_decision;

	Branch_Decider branch_decide(
		.is_branch (mm__cu_Branch),
		.is_jump (mm__cu_Jump),
		.predicted (mm__predict),
		.branch_active (mm__alu_branch_active),

		.o_mispredict (mistake_trigger),
		.o_should_branch (mm_x__actual_branch_decision),
		.o_branch_jump_trigger (pc_src)
	);
	wire mistake_trigger;

	Mux2to1 auipc_mux(
		.input0 (mm_x__lui_result),
		.input1 (mm_x__jump_target_addr),
		.select (mm__cu_Auipc),
		.out (mm__auipc_mux_out)
	);

	Mux2to1 mem_csrr_mux(
		.input0 (mm__auipc_mux_out),
		.input1 (mm__wb_fw2_mux_out),
		.select (mm__cu_CSRR),
		.out (mm__mem_csrr_mux_out)
	);

	wire[31:0] mem_regwb_mux_out; // TODO copy of wb_mux but in mem stage, move back and cleanup
	// A copy of the writeback mux, but in MEM stage //TODO move back and cleanup
	Mux2to1 mem_regwb_mux(
		.input0 (mm__mem_csrr_mux_out),
		.input1 (data_mem_out),
		.select (mm__cu_MemtoReg),
		.out (mem_regwb_mux_out)
	);

	always @(posedge clk) begin
		wb__insn_immI <= mm_x__insn_immI;
		wb__insn_rd <= mm_x__insn_rd;
		wb__data_mem_out <= data_mem_out;
		wb__mem_csrr_mux_out <= mm__mem_csrr_mux_out;
		wb__lui_result <= mm_x__lui_result;

		wb__cu_CSRR <= mm__cu_CSRR;
		wb__cu_RegWrite <= mm__cu_RegWrite;
		wb__cu_MemtoReg <= mm__cu_MemtoReg;
		wb__cu_Jump <= mm__cu_Jump;
	end

	//
	// Writeback to Register Stage
	// ································································

	reg [11:0] 	wb__insn_immI = 0;
	reg [4:0] 	wb__insn_rd = 0;
	reg [31:0] 	wb__data_mem_out = 0;
	reg [31:0] 	wb__mem_csrr_mux_out = 0;
	reg [31:0] 	wb__lui_result = 0;
	reg [3:0] 	wb__cu1 = 0;
	reg wb__cu_CSRR = 0;
	reg wb__cu_RegWrite = 0;
	reg wb__cu_MemtoReg = 0;
	reg wb__cu_Jump = 0;

	wire [31:0]	wb__mux_out;

	// Forwarding multiplexer wires
	wire [31:0]	wb__dataMemOut_fwd_mux_out;
	wire [31:0]	wb__mem_fwd1_mux_out;
	wire [31:0]	wb__mem_fwd2_mux_out;
	wire				wb__mfwd1;
	wire				wb__mfwd2;
	wire				wb__wfwd1;
	wire				wb__wfwd2;

	// Used by ex_ and wb_ stages.
	wire [31:0]	wb_fwd1_mux_out;
	wire [31:0]	wb_fwd2_mux_out;

	Mux2to1 wb_mux(
		.input0 (wb__mem_csrr_mux_out),
		.input1 (wb__data_mem_out),
		.select (wb__cu_MemtoReg),
		.out (wb__mux_out)
	);

	Mux2to1 reg_dat_mux( // TODO cleanup
		.input0 (mem_regwb_mux_out),
		.input1 (ex_wb__insn_addr),
		.select (mm__cu_Jump),
		.out (reg_dat_mux_out)
	);

	Forwarding_Unit forwarding_unit(
		.rs1 (ex_wb__regA_addrFwdFlush_mux_out),
		.rs2 (ex_wb__regB_addrFwdFlush_mux_out),
		.MEM_RegWriteAddr (mm_x__insn_rd),
		.WB_RegWriteAddr (wb__insn_rd),
		.MEM_RegWrite (mm__cu_RegWrite),
		.WB_RegWrite (wb__cu_RegWrite),
		.EX_CSRR_Addr (ex_wb__insn_immI),
		.MEM_CSRR_Addr (mm_x__insn_immI),
		.WB_CSRR_Addr (wb__insn_immI),
		.MEM_CSRR (mm__cu_CSRR),
		.WB_CSRR (wb__cu_CSRR),
		.MEM_fwd1 (wb__mfwd1),
		.MEM_fwd2 (wb__mfwd2),
		.WB_fwd1 (wb__wfwd1),
		.WB_fwd2 (wb__wfwd2)
	);

	Mux2to1 mem_fwd1_mux(
		.input0 (ex_wb__regA_mux_out),
		.input1 (wb__dataMemOut_fwd_mux_out),
		.select (wb__mfwd1),
		.out (wb__mem_fwd1_mux_out)
	);

	Mux2to1 mem_fwd2_mux(
		.input0 (ex_wb__regB_mux_out),
		.input1 (wb__dataMemOut_fwd_mux_out),
		.select (wb__mfwd2),
		.out (wb__mem_fwd2_mux_out)
	);

	Mux2to1 wb_fwd1_mux(
		.input0 (wb__mem_fwd1_mux_out),
		.input1 (wb__mux_out),
		.select (wb__wfwd1),
		.out (wb_fwd1_mux_out)
	);

	Mux2to1 wb_fwd2_mux(
		.input0 (wb__mem_fwd2_mux_out),
		.input1 (wb__mux_out),
		.select (wb__wfwd2),
		.out (wb_fwd2_mux_out)
	);

	Mux2to1 dataMemOut_fwd_mux(
		.input0 (mm_x__lui_result),
		.input1 (data_mem_out),
		.select (mm__cu_MemtoReg),
		.out (wb__dataMemOut_fwd_mux_out)
	);

	//
	// Branch Predictor
	// ································································

	Branch_Predictor branch_predictor(
		.clk (clk),
		.dc_is_branch (dc__cu_out_Branch),
		.insn_addr (dc__insn_addr),
		.imm_offset (dc__imm_out),

		.mm_is_branch (mm__cu_Branch),
		.actual_branch_decision (mm_x__actual_branch_decision),

		// Outputs
		.branch_addr (branch_predictor_addr),
		.prediction (predict)
	);
	wire [31:0]	branch_predictor_addr;
	wire				predict;

	Mux2to1 branch_predictor_mux(
		.input0 (fence_mux_out),
		.input1 (branch_predictor_addr),
		.select (predict),
		.out (branch_predictor_mux_out)
	);
	wire [31:0] branch_predictor_mux_out;

	Mux2to1 mistaken_branch_mux(
		.input0 (branch_predictor_mux_out),
		.input1 (ex_wb__insn_addr),
		.select (mistake_trigger),
		.out (pc_mux0)
	);
endmodule
