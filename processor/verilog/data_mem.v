`include "include/defines.v"

// This implementation assumes that loads and stores are naturally aligned.
module Data_Memory (
		input				clk,
		input [31:0]	addr,
		input [31:0]	write_data,
		input				memwrite,
		input				memread,
		input [3:0]	type_mask, // Whether the load is signed and the size of the load/store.

		output reg 	[31:0]	read_data,
		output 			[7:0]	led,
		output reg				clk_stall, // Sets the clock high
	);

	reg [7:0] led_reg;

	// Current state
	integer state = 0;

	// Possible states
	parameter IDLE = 0;
	parameter READ_BUFFER = 1;
	parameter READ = 2;
	parameter WRITE = 3;

	// Line buffer. Memory is read into this address.
	reg [31:0] word_buf;

	// Buffer to store address
	reg [11:0] addr_buf;

	// Type mask buffer - sign and size
	reg [3:0] type_mask_buf;

	reg memread_buf;
	reg [31:0] write_data_buffer;

	// Block memory registers
	reg [31:0] data_block[0:`DATA_BLOCK_N_WORDS-1];

	// Wire assignments
	wire [9:0] addr_buf_word_index = addr_buf[11:2];
	wire [1:0] addr_buf_byte_offset = addr_buf[1:0];

	// Regs for multiplexer output
	wire [7:0] buf3 = word_buf[31:24];
	wire [7:0] buf2 = word_buf[23:16];
	wire [7:0] buf1 = word_buf[15:8];
	wire [7:0] buf0 = word_buf[7:0];

	// Byte select decoder
	wire bdec_sig0 = (~addr_buf_byte_offset[1]) & (~addr_buf_byte_offset[0]);
	wire bdec_sig1 = (~addr_buf_byte_offset[1]) & (addr_buf_byte_offset[0]);
	wire bdec_sig2 = (addr_buf_byte_offset[1]) & (~addr_buf_byte_offset[0]);
	wire bdec_sig3 = (addr_buf_byte_offset[1]) & (addr_buf_byte_offset[0]);

	// Constructing the word to be replaced for write byte
	wire [7:0] byte_r0 = (bdec_sig0==1'b1) ? write_data_buffer[7:0] : buf0;
	wire [7:0] byte_r1 = (bdec_sig1==1'b1) ? write_data_buffer[7:0] : buf1;
	wire [7:0] byte_r2 = (bdec_sig2==1'b1) ? write_data_buffer[7:0] : buf2;
	wire [7:0] byte_r3 = (bdec_sig3==1'b1) ? write_data_buffer[7:0] : buf3;

	// For write halfword
	wire [15:0] halfword_r0 = (addr_buf_byte_offset[1]==1'b1) ? {buf1, buf0} : write_data_buffer[15:0];
	wire [15:0] halfword_r1 = (addr_buf_byte_offset[1]==1'b1) ? write_data_buffer[15:0] : {buf3, buf2};

	wire is_size_halfword = ~type_mask_buf[2] & type_mask_buf[1];
	wire is_size_word = type_mask_buf[2];

	wire [31:0] write_out_as_byte_or_halfword = (is_size_halfword) ? {halfword_r1, halfword_r0} : {byte_r3, byte_r2, byte_r1, byte_r0};
	wire [31:0] write_out_as_word = (is_size_halfword) ? 32'b0 /*Should never happen?*/ : write_data_buffer;

	wire [31:0] replacement_word = (is_size_word) ? write_out_as_word : write_out_as_byte_or_halfword;
	
	// a is type_mask_buf[2], b is type_mask_buf[1], c is type_mask_buf[0]
	// d is addr_buf_byte_offset[1], e is addr_buf_byte_offset[0]

	wire select0 = (~type_mask_buf[2] & ~type_mask_buf[1] & ~addr_buf_byte_offset[1] & addr_buf_byte_offset[0]) | (~type_mask_buf[2] & addr_buf_byte_offset[1] & addr_buf_byte_offset[0]) | (~type_mask_buf[2] & type_mask_buf[1] & addr_buf_byte_offset[1]); //~a~b~de + ~ade + ~abd
	wire select1 = (~type_mask_buf[2] & ~type_mask_buf[1] & addr_buf_byte_offset[1]) | (type_mask_buf[2] & type_mask_buf[1]); // ~a~bd + ab
	wire select2 = type_mask_buf[1]; // b

	wire [31:0] out1 = (select0) ? ((type_mask_buf[3]==1'b1) ? {{24{buf1[7]}}, buf1} : {24'b0, buf1}) : ((type_mask_buf[3]==1'b1) ? {{24{buf0[7]}}, buf0} : {24'b0, buf0});
	wire [31:0] out2 = (select0) ? ((type_mask_buf[3]==1'b1) ? {{24{buf3[7]}}, buf3} : {24'b0, buf3}) : ((type_mask_buf[3]==1'b1) ? {{24{buf2[7]}}, buf2} : {24'b0, buf2});
	wire [31:0] out3 = (select0) ? ((type_mask_buf[3]==1'b1) ? {{16{buf3[7]}}, buf3, buf2} : {16'b0, buf3, buf2}) : ((type_mask_buf[3]==1'b1) ? {{16{buf1[7]}}, buf1, buf0} : {16'b0, buf1, buf0});
	wire [31:0] out4 = (select0) ? 32'b0 : {buf3, buf2, buf1, buf0};

	wire [31:0] out5 = (select1) ? out2 : out1;
	wire [31:0] out6 = (select1) ? out4 : out3;

	wire [31:0] read_buf = (select2) ? out6 : out5;

	initial begin
		$readmemh("programs/data.hex", data_block);
		clk_stall = 0;
	end

	// LED register interfacing with I/O
	always @(posedge clk) begin
		if(memwrite == 1'b1 && addr == `LED_REG_MEMORY_ADDRESS) begin
			led_reg <= write_data[7:0];
		end
	end

	// wire [9:0] aligned_word_index = addr[11:2] - `MEMORY_MAX_INSNS;

	// State machine
	always @(posedge clk) begin
		case (state)
			IDLE: begin
				// If the address is aligned to a word boundary, we take the fast path.
				// if (memwrite) begin
				// 	// if (memread) begin
				// 	// 	read_data <= data_block[aligned_word_index];
				// 	// 	// read_data <= 0;
				// 	// 	// read_data <= data_block[addr[11:2] - `MEMORY_MAX_INSNS];
				// 	// end
				// 	// else
				// 	// if (memwrite) begin
				// 		// if (type_mask[2]) begin // Assume all Word writes are 4-byte aligned.
				// 		// 	data_block[aligned_word_index][31:16] <= write_data[31:16];
				// 		// end else if (addr[1]) begin
				// 		// 	if (type_mask[1]) begin // Assume all Halfword writes are 2-byte aligned.
				// 		// 		data_block[aligned_word_index][31:16] <= write_data[15:0];
				// 		// 	end else if (addr[0]) begin
				// 		// 		data_block[aligned_word_index][31:24] <= write_data[7:0];
				// 		// 	end else begin
				// 		// 		data_block[aligned_word_index][23:16] <= write_data[7:0];
				// 		// 	end
				// 		// end
				// 		// if (!addr[1]) begin // Address is on the lower halfword.
				// 		// 	if (type_mask[1]) begin // Word or Halfword.
				// 		// 		data_block[aligned_word_index][15:0] <= write_data[15:0];
				// 		// 	end else if (addr[0]) begin
				// 		// 		data_block[aligned_word_index][15:8] <= write_data[7:0];
				// 		// 	end else begin
				// 		// 		data_block[aligned_word_index][7:0] <= write_data[7:0];
				// 		// 	end
				// 		// end
				// 		casez ({type_mask[2:1], addr[1:0]})
				// 			4'b1???: data_block[aligned_word_index] <= write_data;
				// 			4'b011?: data_block[aligned_word_index][31:16] <= write_data[15:0];
				// 			4'b010?: data_block[aligned_word_index][15:0] <= write_data[15:0];
				// 			4'b0011: data_block[aligned_word_index][31:24] <= write_data[7:0];
				// 			4'b0010: data_block[aligned_word_index][23:16] <= write_data[7:0];
				// 			4'b0001: data_block[aligned_word_index][15:8] <= write_data[7:0];
				// 			4'b0000: data_block[aligned_word_index][7:0] <= write_data[7:0];
				// 		endcase
				// 	// end
				// end else
				if(memread | memwrite) begin
						state <= READ_BUFFER;
						clk_stall <= 1;
						addr_buf <= addr;
						type_mask_buf <= type_mask;
						memread_buf <= memread;
						write_data_buffer <= write_data;
				end
			end

			READ_BUFFER: begin
				// Subtract out the size of the instruction memory.
				word_buf <= data_block[addr_buf_word_index - `MEMORY_MAX_INSNS];
				state <= memread_buf ? READ : WRITE;
			end

			READ: begin
				clk_stall <= 0;
				read_data <= read_buf;
				state <= IDLE;
			end

			WRITE: begin
				data_block[addr_buf_word_index - `MEMORY_MAX_INSNS] <= replacement_word;
				clk_stall <= 0;
				state <= IDLE;
			end
		endcase
	end

	assign led = led_reg[7:0];
endmodule

module Type_Mask_Generator(
		input [2:0]	func3, // Bit 2 is high to indicate an unsigned operation; Bits 1 and 0 indicate the width.
		output [3:0]	type_mask,
	);

	reg [2:0] mask;

	/*
		sign - for LBU and LHU the sign bit is 0, indicating read data should be zero extended, otherwise sign extended
		mask - for determining if the load/store operation is on word, halfword or byte

		TODO - a Karnaugh map should be able to describe the mask without case, the case is for reading convenience
	*/

	always @(*) begin
		case(func3[1:0])
			2'b00: mask = 3'b001;	// Byte
			2'b01: mask = 3'b011;	// Halfword
			2'b10: mask = 3'b111;	// Word
			default: mask = 3'b000;	// Should not happen for loads/stores.
		endcase
	end

	assign type_mask = {(~func3[2]), mask};
endmodule
