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
		.input1 (mm__addr_adder_sum),
		.select (pc_src),
		.out (fe__pc_in)
	);

	Adder pc_adder( // Increments the program counter.
		.input1 (fe__pc_out),
		.input2 (32'b100),
		.out (pc_next),
		.clk (clk)
	);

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
		.input0 (pc_next),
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

	wire [10:0]	dc__cont_mux_out; // Control signal mux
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

	wire dc__MemtoReg1;
	wire dc__RegWrite1;
	wire dc__MemWrite1;
	wire dc__MemRead1;
	wire dc__Branch1;
	wire dc__Jump1;
	wire dc__Jalr1;
	wire dc__ALUSrc1;
	wire dc__Lui1;
	wire dc__Auipc1;
	wire dc__CSRR_signal;

	Control_Unit control_unit(
		.opcode ({dc__insn[6:0]}),
		.MemtoReg (dc__MemtoReg1),
		.RegWrite (dc__RegWrite1),
		.MemWrite (dc__MemWrite1),
		.MemRead (dc__MemRead1),
		.Branch (dc__Branch1),
		.ALUSrc (dc__ALUSrc1),
		.Jump (dc__Jump1),
		.Jalr (dc__Jalr1),
		.Lui (dc__Lui1),
		.Auipc (dc__Auipc1),
		.CSRR (dc__CSRR_signal),
		.Fence (fence_signal)
	);

	Mux2to1_11bit cont_mux(
		.input0({
			dc__Jalr1,
			dc__ALUSrc1,
			dc__Lui1,
			dc__Auipc1,

			dc__Branch1,
			dc__MemRead1,
			dc__MemWrite1,
			dc__CSRR_signal,
			dc__RegWrite1,
			dc__MemtoReg1,
			dc__Jump1}),
		.input1(11'b0),
		.select(pc_src | mistake_trigger), // Used for flushing.
		.out(dc__cont_mux_out)
	);

	Register_File register_file(
		.clk (clk),
		.write (mm__cu1[2]),
		.wrAddr (mm__insn_rd),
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
		.write (wb__cu1[3]), // TODO
		.wrAddr_CSR (wb__insn_immI),
		.wrVal_CSR (wb__lui_result),
		.rdAddr_CSR (insn_mux_out[31:20]),
		.rdVal_CSR (dc__rdValOut_CSR)
	);

	wire dc__CSRRI_signal = dc__CSRR_signal & (dc__insn[14]);

	Mux2to1 regA_mux(
		.input0 (dc__regA_out),
		.input1 ({27'b0, dc__insn[19:15]}),
		.select (dc__CSRRI_signal),
		.out (dc__regA_mux_out)
	);

	Mux2to1 regB_mux(
		.input0 (dc__regB_out),
		.input1 (dc__rdValOut_CSR),
		.select (dc__CSRR_signal),
		.out (dc__regB_mux_out)
	);

	Mux2to1_5bit regA_AddrFwdFlush_mux( // TODO cleanup
		.input0 ({dc__insn[19:15]}),
		.input1 (5'b0),
		.select (dc__CSRRI_signal),
		.out (dc__regA_addrFwdFlush_mux_out)
	);

	Mux2to1_5bit regB_AddrFwdFlush_mux( // TODO cleanup
		.input0 ({dc__insn[24:20]}),
		.input1 (5'b0),
		.select (dc__CSRR_signal),
		.out (dc__regB_addrFwdFlush_mux_out)
	);

	always @(posedge clk) begin
		ex__insn_immI <= dc__insn[31:20];
		ex__insn_rd <= dc__insn[11:7];
		ex__imm_value <= dc__imm_out;
		ex__insn_addr <= dc__insn_addr;
		ex__regA_addrFwdFlush_mux_out <= dc__regA_addrFwdFlush_mux_out;
		ex__regB_addrFwdFlush_mux_out <= dc__regB_addrFwdFlush_mux_out;
		ex__regA_mux_out <= dc__regA_mux_out;
		ex__regB_mux_out <= dc__regB_mux_out;
		ex__dataMem_sign_mask <= dc__dataMem_sign_mask;
		ex__alu_ctl <= dc__alu_ctl;
		ex__cu2 <= dc__cont_mux_out[10:7];
		ex__cu1 <= dc__cont_mux_out[6:0];
		ex__predict <= predict;
	end

	//
	// Execute stage
	// ································································

	reg [11:0] ex__insn_immI = 0;
	reg [4:0] ex__regB_addrFwdFlush_mux_out = 0;
	reg [4:0] ex__regA_addrFwdFlush_mux_out = 0;
	reg [4:0] ex__insn_rd = 0;
	reg [3:0] ex__dataMem_sign_mask = 0;
	reg [6:0] ex__alu_ctl = 0;
	reg [31:0] ex__imm_value = 0;
	reg [31:0] ex__regB_mux_out = 0;
	reg [31:0] ex__regA_mux_out = 0;
	reg [31:0] ex__insn_addr = 0;
	reg [11:8] ex__cu2 = 0;
	reg [6:0] ex__cu1 = 0;
	reg ex__predict = 0;

	wire [8:0]	ex__cont_mux_out;
	wire [31:0]	ex__addr_adder_mux_out;
	wire [31:0]	ex__alu_mux_out;
	wire [31:0]	ex__addr_adder_sum;
	wire				ex__alu_branch_enable;
	wire [31:0]	ex__alu_result;
	wire [31:0]	ex__lui_result;

	Mux2to1_9bit ex_cont_mux(
		.input0 ({ex__cu2[8], ex__predict, ex__cu1}),
		.input1 (9'b0),
		.select (pc_src),
		.out (ex__cont_mux_out)
	);

	Mux2to1 addr_adder_mux(
		.input0 (ex__insn_addr),
		.input1 (wb_fwd1_mux_out),
		.select (ex__cu2[11]),
		.out (ex__addr_adder_mux_out)
	);

	Adder addr_adder(
		.input1 (ex__addr_adder_mux_out),
		.input2 (ex__imm_value),
		.out (ex__addr_adder_sum),
		.clk (clk)
	);

	Mux2to1 alu_mux(
		.input0 (wb_fwd2_mux_out),
		.input1 (ex__imm_value),
		.select (ex__cu2[10]),
		.out (ex__alu_mux_out)
	);

	Alu alu_main(
		.alu_ctl (ex__alu_ctl),
		.A (wb_fwd1_mux_out),
		.B (ex__alu_mux_out),
		.result (ex__alu_result),
		.branch_enable (ex__alu_branch_enable),
		.clk (clk)
	);

	Mux2to1 lui_mux(
		.input0 (ex__alu_result),
		.input1 (ex__imm_value),
		.select (ex__cu2[9]),
		.out (ex__lui_result)
	);

	assign data_mem_addr = ex__lui_result;
	assign data_mem_WrData = wb_fwd2_mux_out;
	assign data_mem_memwrite = ex__cont_mux_out[4];
	assign data_mem_memread = ex__cont_mux_out[5];
	assign data_mem_sign_mask = ex__dataMem_sign_mask;

	always @(posedge clk) begin
		mm__insn_immI <= ex__insn_immI;
		mm__insn_rd <= ex__insn_rd;
		mm__wb_fw2_mux_out <= wb_fwd2_mux_out;
		mm__lui_result <= ex__lui_result;
		mm__alu_branch_enable <= ex__alu_branch_enable;
		mm__addr_adder_sum <= ex__addr_adder_sum;
		mm__insn_addr <= ex__insn_addr;
		mm__auipc1 <= ex__cont_mux_out[8];
		mm__predict <= ex__cont_mux_out[7];
		mm__cu1 <= ex__cont_mux_out[6:0];
	end

	//
	// Memory Access Stage
	// ································································

	reg [11:0] mm__insn_immI = 0;
	reg [4:0] mm__insn_rd = 0;
	reg [31:0] mm__wb_fw2_mux_out = 0;
	reg [31:0] mm__lui_result = 0;
	reg mm__alu_branch_enable = 0;
	reg [31:0] mm__addr_adder_sum = 0;
	reg [31:0] mm__insn_addr = 0; // @Cleanup: This doesn't get used? Is that right?
	reg mm__auipc1 = 0;
	reg mm__predict = 0;
	reg [6:0] mm__cu1 = 0;

	wire [31:0]	mm__auipc_mux_out;
	wire [31:0]	mm__mem_csrr_mux_out;

	Branch_Decider branch_decide(
		.Branch (mm__cu1[6]),
		.Predicted (mm__predict),
		.Branch_Enable (mm__alu_branch_enable),
		.Jump (mm__cu1[0]),
		.Mispredict (mistake_trigger),
		.Decision (actual_branch_decision),
		.Branch_Jump_Trigger (pc_src)
	);

	Mux2to1 auipc_mux(
		.input0 (mm__lui_result),
		.input1 (mm__addr_adder_sum),
		.select (mm__auipc1),
		.out (mm__auipc_mux_out)
	);

	Mux2to1 mem_csrr_mux(
		.input0 (mm__auipc_mux_out),
		.input1 (mm__wb_fw2_mux_out),
		.select (mm__cu1[3]),
		.out (mm__mem_csrr_mux_out)
	);

	wire[31:0] mem_regwb_mux_out; // TODO copy of wb_mux but in mem stage, move back and cleanup
	// A copy of the writeback mux, but in MEM stage //TODO move back and cleanup
	Mux2to1 mem_regwb_mux(
		.input0 (mm__mem_csrr_mux_out),
		.input1 (data_mem_out),
		.select (mm__cu1[1]),
		.out (mem_regwb_mux_out)
	);

	always @(posedge clk) begin
		wb__insn_immI <= mm__insn_immI;
		wb__insn_rd <= mm__insn_rd;
		wb__data_mem_out <= data_mem_out;
		wb__mem_csrr_mux_out <= mm__mem_csrr_mux_out;
		wb__lui_result <= mm__lui_result;
		wb__cu1 <= mm__cu1[3:0];
	end

	//
	// Writeback to Register Stage
	// ································································

	reg [11:0] wb__insn_immI = 0;
	reg [4:0] wb__insn_rd = 0;
	reg [31:0] wb__data_mem_out = 0;
	reg [31:0] wb__mem_csrr_mux_out = 0;
	reg [31:0] wb__lui_result = 0;
	reg [3:0] wb__cu1 = 0;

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
		.select (wb__cu1[1]),
		.out (wb__mux_out)
	);

	Mux2to1 reg_dat_mux( // TODO cleanup
		.input0 (mem_regwb_mux_out),
		.input1 (ex__insn_addr),
		.select (mm__cu1[0]),
		.out (reg_dat_mux_out)
	);

	Forwarding_Unit forwarding_unit(
		.rs1 (ex__regA_addrFwdFlush_mux_out),
		.rs2 (ex__regB_addrFwdFlush_mux_out),
		.MEM_RegWriteAddr (mm__insn_rd),
		.WB_RegWriteAddr (wb__insn_rd),
		.MEM_RegWrite (mm__cu1[2]),
		.WB_RegWrite (wb__cu1[2]),
		.EX_CSRR_Addr (ex__insn_immI),
		.MEM_CSRR_Addr (mm__insn_immI),
		.WB_CSRR_Addr (wb__insn_immI),
		.MEM_CSRR (mm__cu1[3]),
		.WB_CSRR (wb__cu1[3]),
		.MEM_fwd1 (wb__mfwd1),
		.MEM_fwd2 (wb__mfwd2),
		.WB_fwd1 (wb__wfwd1),
		.WB_fwd2 (wb__wfwd2)
	);

	Mux2to1 mem_fwd1_mux(
		.input0 (ex__regA_mux_out),
		.input1 (wb__dataMemOut_fwd_mux_out),
		.select (wb__mfwd1),
		.out (wb__mem_fwd1_mux_out)
	);

	Mux2to1 mem_fwd2_mux(
		.input0 (ex__regB_mux_out),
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
		.input0 (mm__lui_result),
		.input1 (data_mem_out),
		.select (mm__cu1[1]),
		.out (wb__dataMemOut_fwd_mux_out)
	);

	//
	// Branch Predictor
	// ································································

	wire [31:0]	pc_next;
	wire [31:0]	branch_predictor_addr;
	wire				predict;
	wire [31:0]	branch_predictor_mux_out;
	wire				actual_branch_decision;
	wire				mistake_trigger;

	Branch_Predictor branch_predictor(
		.clk (clk),
		.actual_branch_decision (actual_branch_decision),
		.branch_decode_sig (dc__cont_mux_out[6]),
		.branch_mem_sig (mm__cu1[6]),
		.in_addr (dc__insn_addr),
		.offset (dc__imm_out),
		.branch_addr (branch_predictor_addr),
		.prediction (predict)
	);

	Mux2to1 branch_predictor_mux(
		.input0 (fence_mux_out),
		.input1 (branch_predictor_addr),
		.select (predict),
		.out (branch_predictor_mux_out)
	);

	Mux2to1 mistaken_branch_mux(
		.input0 (branch_predictor_mux_out),
		.input1 (ex__insn_addr),
		.select (mistake_trigger),
		.out (pc_mux0)
	);
endmodule
