`include "include/defines.v"

// This implementation assumes that loads and stores are naturally aligned.
module Data_Memory (
		input				clk,
		input [31:0]	addr,
		input [31:0]	write_data,
		input				memwrite,
		input				memread,
		input [3:0]	type_mask, // Whether the load is signed and the size of the load/store.

		output [31:0]	read_data,
		output [7:0]		led,
	);

	// Block memory registers
	reg [31:0] data_block[0:`DATA_BLOCK_N_WORDS-1];

	initial begin
		$readmemh("programs/data.hex", data_block);
	end

	// LED register interfacing with I/O
	reg [7:0] led_reg;
	always @(posedge clk) begin
		if(memwrite && addr == `LED_REG_MEMORY_ADDRESS) begin
			led_reg <= write_data[7:0];
		end
	end
	assign led = led_reg[7:0];

	wire [9:0] word_index = addr[11:2] - `MEMORY_MAX_INSNS;

	always @(posedge clk) begin
		if (memwrite) begin
			casez ({type_mask[2:1], addr[1:0]})
				4'b1???: data_block[word_index] <= write_data;
				4'b011?: data_block[word_index][31:16] <= write_data[15:0];
				4'b010?: data_block[word_index][15:0] <= write_data[15:0];
				4'b0011: data_block[word_index][31:24] <= write_data[7:0];
				4'b0010: data_block[word_index][23:16] <= write_data[7:0];
				4'b0001: data_block[word_index][15:8] <= write_data[7:0];
				4'b0000: data_block[word_index][7:0] <= write_data[7:0];
			endcase
		end else if(memread) begin
			addr_buf <= addr;
			type_mask_buf <= type_mask;
			word_buf <= data_block[word_index];
		end
	end

	reg [31:0] word_buf; // Memory is read into this address.
	reg [11:0] addr_buf;
	reg [3:0] type_mask_buf; // Type mask buffer - sign and size

	wire [1:0] addr_buf_byte_offset = addr_buf[1:0];

	wire [7:0] buf3 = word_buf[31:24];
	wire [7:0] buf2 = word_buf[23:16];
	wire [7:0] buf1 = word_buf[15:8];
	wire [7:0] buf0 = word_buf[7:0];
	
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

	assign read_data = (select2) ? out6 : out5;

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
