.globl _start
.align	2

_start:

init:
	nop
	li		sp, 5120	# 4096 (== 0x1000) for the code section plus another 1k for the data section

	mv 	s11, ra
	li 		s10, 1

	# Errors written to a0


	# Test AUIPC.
	auipc ra, 0
	li 		t3, 20
	bne 	ra, t3, _fail

	# This only works if If INSN_INDEX_WIDTH is large enough:
	# auipc ra, 4
	# li 		t3, 16416 # 32 + 4<<12
	# bne 	ra, t3, _fail


	# Test the zero register
	li 		zero, 420
	li 		t0, 0
	bne 	zero, t0, _fail
	sb 	s10, 0x100(sp) # MARK_OK


	# Test JALR

	# JALR seems to break the processor, even on the baseline design.
	# It only works when being used as RET.

	# This doesn't work.
	# auipc t0, 0
	# jalr 	ra, 8(t0)
	# auipc t3, 0
	# bne 	ra, t3, _fail

	# This doesn't work.
	# auipc ra, 0
	# jalr 	ra, 8(ra)
	# auipc t3, 0
	# bne 	ra, t3, _fail

	# This doesn't work.
	# auipc t0, 0
	# addi 	t0, t0, 12
	# jalr 	zero, 0(t0)
	# nop # target
	# nop

	# This doesn't work.
	# auipc t0, 0
	# addi 	ra, t0, 12
	# jalr 	zero, 0(ra)
	# nop # target
	# nop

	# This doesn't work.
	# auipc t0, 0
	# addi 	ra, t0, 24
	# nop
	# nop
	# jalr 	zero, 0(ra)
	# nop
	# nop # target
	# nop

	# Test subroutines

	li 		a1, 0
	j 		_skip1

	_my_subroutine:
	li 		a1, 99
	jalr 	zero, 0(ra) # ret

	_skip1:
	jal 	ra, _my_subroutine
	beq 	a1, zero, _fail
	sb 	s10, 0x101(sp) # MARK_OK

	li 		a1, 0
	jal 	ra, my_proc
	beq 	a1, zero, _fail
	sb 	s10, 0x102(sp) # MARK_OK

	# This doesn't work as it uses JALR.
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
	sb 	s10, 0x103(sp) # MARK_OK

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
	sb 	s10, 0x104(sp) # MARK_OK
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
	# I have confirmed that the baseline design does not correctly support the unsigned variants of SLT.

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

	# Check all OK flags.
	li 		t3, 1
	lb 	t1, 0x100(sp)
	and 	t3, t3, t1
	lb 	t1, 0x101(sp)
	and 	t3, t3, t1
	lb 	t1, 0x102(sp)
	and 	t3, t3, t1
	lb 	t1, 0x103(sp)
	and 	t3, t3, t1
	lb 	t1, 0x104(sp)
	and 	t3, t3, t1
	bne 	t3, s10, _fail

	# Indicate success and test JAL.
	li 		t0, 0x2000
	li 		t1, 0b11010
	or 	t1, t1, t3
	sb		t1, 0(t0)
	j 		_end
	
	_fail:
	li 		t0, 0x2000
	li 		t1, 0b11010
	sb		t1, 0(t0)

	_end:
	mv 	ra, s11

	j 		main


my_proc:
	li 		a1, 99
	jalr 	zero, 0(ra)
