.globl _start
.align	2

_start:

init:
	nop
	li		sp, 5120	# 4096 (== 0x1000) for the code section plus another 1k for the data section

	mv 	s11, ra

	# Errors written to a0

	# Test the zero register
	li 		zero, 420
	li 		t0, 0
	bne 	zero, t0, _fail


	li 		a1, 0

	# Test AUIPC.
	auipc ra, 0
	li 		t3, 32
	bne 	ra, t3, _fail
	# auipc ra, 4 # Test AUIPC. If INSN_INDEX_WIDTH is too small, this will fail.
	# li 		t3, 16416 # 32 + 4<<12
	# bne 	ra, t3, _fail

	# Test JALR
	
	auipc t0, 0
	jalr 	ra, 8(t0)
	auipc t3, 0
	bne 	ra, t3, _fail

	# When the rd of JALR is the same as rs1, the processor seems to break, even going back to v2.
	# auipc ra, 0
	# jalr 	ra, 8(ra)
	# auipc t3, 0
	# bne 	ra, t3, _fail

	# call my_proc
	# beq 	a1, zero, _fail


	# Test branching
	li 		t1, 71
	beq 	t0, t1, _fail
	addi 	t0, t1, 0
	bne	t0, t1, _fail
	beq 	t0, t1, _ok_beq1
	j 		_fail
	_ok_beq1:
	bne 	t1, zero, _ok_bne1
	j 		_fail
	_ok_bne1:

	li 		t0, -2147483648
	li 		t1, 2147483647
	bge	t0, t1, _fail
	bltu 	t0, t1, _fail
	bgeu	t0, t1, _ok_bgeu1
	j 		_fail
	_ok_bgeu1:
	blt	t0, t1, _ok_blt1
	j 		_fail
	_ok_blt1:
	bge	t1, t0, _ok_bge1
	j 		_fail
	_ok_bge1:
	bltu	t1, t0, _ok_bltu1
	j 		_fail
	_ok_bltu1:
	li 		t0, 9
	li 		t1, -9
	blt 	t0, t1, _fail
	bgeu	t0, t1, _fail
	li 		t1, 9
	bge 	t0, t1, _ok1_bge
	j 		_fail
	_ok1_bge:
	bgeu	t0, t1, _ok1_bgeu
	j 		_fail
	_ok1_bgeu:
	blt 	t0, t1, _fail
	bltu 	t0, t1, _fail


	# Arithmetic and logic

	add 	t2, t0, t1
	li 		t3, 18
	beq t2, t3, _ok1_add
	li 		a0, 1
	_ok1_add:

	sub 	t2, t0, t1
	bne 	t2, zero, _fail
	li 		t0, -2147483648
	li 		t3, 2147483639 # sub 9
	sub 	t2, t0, t1
	bne 	t2, t3, _fail
	li 		t1, -9
	add 	t2, t0, t1
	beq 	t2, t3, _ok_addsub9
	li 		a0, 1
	_ok_addsub9:

	li 		t0, 0b11010
	li 		t1, 0b01100
	li 		t3, 0b01000
	and 	t2, t0, t1
	beq 	t2, t3, _ok_and1
	li 		a0, 1
	_ok_and1:

	or 	t2, t0, t1
	li 		t3, 0b11110
	beq	t2, t3, _ok_or1
	li 		a0, 1
	_ok_or1:

	xor 	t2, t0, t1
	li 		t3, 0b10110
	beq 	t2, t3, _ok_xor1
	li 		a0, 1
	_ok_xor1:

	li 		t0, 0b11010
	li 		t3, 0b01000
	andi 	t2, t0, 0b01100
	bne 	t2, t3, _fail

	ori 	t2, t0, 0b01100
	li 		t3, 0b11110
	bne	t2, t3, _fail

	xori 	t2, t0, 0b01100
	li 		t3, 0b10110
	bne 	t2, t3, _fail

	# SLT
	# @@ Should we support SLTU correctly?

	li 		t0, -9
	li 		t1, 9
	slt 	t2, t0, t1
	li 		t3, 1
	bne 	t2, t3, _fail
	# sltu 	t2, t0, t1
	# bne 	t2, zero, _fail
	slt 	t2, t1, t0
	bne 	t2, zero, _fail
	# sltu 	t2, t1, t0
	# bne 	t2, t3, _fail
	li 		t0, 9
	slt 	t2, t0, t1
	sltu 	t4, t0, t1
	bne 	t2, zero, _fail
	bne 	t4, zero, _fail

	li 		t0, -9
	slti 	t2, t0, 9
	li 		t3, 1
	bne 	t2, t3, _fail
	# sltiu t2, t0, 9
	# bne 	t2, zero, _fail
	slti 	t2, t1, -9
	bne 	t2, zero, _fail
	# sltiu t2, t1, 4294967287
	# bne 	t2, t3, _fail
	li 		t0, 9
	slti 	t2, t0, 9
	sltiu t4, t0, 9
	bne 	t2, zero, _fail
	bne 	t4, zero, _fail

	# Shifts

	li 		t0, 0b11011010
	li 		t1, 4
	li 		t3, 0b1101
	srl 	t2, t0, t1
	sra 	t4, t0, t1
	bne 	t2, t3, _fail
	bne 	t4, t3, _fail
	sll 	t2, t0, t1
	li 		t3, 0b110110100000
	bne 	t2, t3, _fail
	li 		t0, -1
	sra 	t2, t0, t1
	bne 	t2, t0, _fail
	sll 	t2, t0, t1
	li 		t3, -16
	sll 	t2, t3, t1
	li 		t0, -32
	li 		t3, -2
	sra 	t2, t0, t1
	bne 	t2, t3, _fail

	li 		t0, 0b11011010
	li 		t3, 0b1101
	srli 	t2, t0, 4
	srai 	t4, t0, 4
	bne 	t2, t3, _fail
	bne 	t4, t3, _fail
	slli 	t2, t0, 4
	li 		t3, 0b110110100000
	bne 	t2, t3, _fail
	li 		t0, -1
	srai 	t2, t0, 4
	bne 	t2, t0, _fail
	slli 	t2, t0, 4
	li 		t3, -16
	slli 	t2, t3, 4
	li 		t0, -32
	li 		t3, -2
	srai 	t2, t0, 4
	bne 	t2, t3, _fail


	# Loads and stores

	mv 	t0, sp
	li 		t1, 0xABCDEF01
	sb 	t1, 0(t0)
	li 		t1, 0xABCDEF02
	sb 	t1, 1(t0)
	li 		t1, 0xABCDEF03
	sb 	t1, 2(t0)
	li 		t1, 0xABCDEF04
	sb 	t1, 3(t0)
	li 		t1, 0xABCD0505
	sh 	t1, 4(t0)
	li 		t1, 0xABCD0606
	sh 	t1, 6(t0)
	li 		t1, 0x07070707
	sw 	t1, 8(t0)

	li 		t3, 0x01
	lb 	t1, 0(t0)
	bne 	t1, t3, _fail
	li 		t3, 0x02
	lb 	t1, 1(t0)
	bne 	t1, t3, _fail
	li 		t3, 0x03
	lb 	t1, 2(t0)
	bne 	t1, t3, _fail
	li 		t3, 0x04
	lb 	t1, 3(t0)
	bne 	t1, t3, _fail
	li 		t3, 0x0505
	lh 	t1, 4(t0)
	bne 	t1, t3, _fail
	li 		t3, 0x0606
	lh 	t1, 6(t0)
	bne 	t1, t3, _fail
	li 		t3, 0x07070707
	lw 	t1, 8(t0)
	bne 	t1, t3, _fail

	li 		t3, 0x01
	lbu 	t1, 0(t0)
	bne 	t1, t3, _fail
	li 		t3, 0x02
	lbu 	t1, 1(t0)
	bne 	t1, t3, _fail
	li 		t3, 0x03
	lbu 	t1, 2(t0)
	bne 	t1, t3, _fail
	li 		t3, 0x04
	lbu 	t1, 3(t0)
	bne 	t1, t3, _fail
	li 		t3, 0x0505
	lhu 	t1, 4(t0)
	bne 	t1, t3, _fail
	li 		t3, 0x0606
	lhu 	t1, 6(t0)
	bne 	t1, t3, _fail

	# Test sign extension.

	li 		t1, -1
	sw 	t1, 12(t0)
	addi 	t0, t0, 12

	li 		t3, -1
	lb 	t1, 0(t0)
	bne 	t1, t3, _fail
	lb 	t1, 1(t0)
	bne 	t1, t3, _fail
	lb 	t1, 2(t0)
	bne 	t1, t3, _fail
	lb 	t1, 3(t0)
	bne 	t1, t3, _fail
	lh 	t1, 0(t0)
	bne 	t1, t3, _fail
	lh 	t1, 2(t0)
	bne 	t1, t3, _fail

	li 		t3, 0xff
	lbu 	t1, 0(t0)
	bne 	t1, t3, _fail
	lbu 	t1, 1(t0)
	bne 	t1, t3, _fail
	lbu 	t1, 2(t0)
	bne 	t1, t3, _fail
	lbu 	t1, 3(t0)
	bne 	t1, t3, _fail
	li 		t3, 0xffff
	lhu 	t1, 0(t0)
	bne 	t1, t3, _fail
	lhu 	t1, 2(t0)
	bne 	t1, t3, _fail


	bne a0, zero, _fail	

	# Indicate success and test JAL.
	li 		t0, 0x2000
	li 		t1, 0b11011
	sb		t1, 0(t0)
	j 		_end
	
	_fail:
	li 		t0, 0x2000
	li 		t1, 0b11010
	sb		t1, 0(t0)

	_end:
	mv 	ra, s11
	ret


my_proc:
	li 		a1, 99
	jalr 	zero, 0(ra)
