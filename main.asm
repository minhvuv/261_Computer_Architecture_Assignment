.data
	board: .space 32
	saved: .space 32
	blackTurn: .space 4
	forcedChain: .space 4
	manualInput: .space 4
	forcedCapture: .space 4
	drawAgreed: .space 4
	quietPlies: .space 4

	moves: .space 32
	lmoves: .space 32
	jumps: .space 16
	rjumps: .space 16
	chainMoves: .space 16
	path: .space 36

	tmp: .space 4
	ans: .space 4
	choice: .space 4
	buf: .space 65536

	history: .space 100000
	histLen: .space 4
	seen: .space 4000
	seenCount: .space 4

	title: .asciiz "========= CHECKERS =========\n"
	pmode: .asciiz "Mode (0 = normal, 1 = insane/all kings): "
	pchain: .asciiz "Auto-resolve single-path chains? (0 = no, 1 = yes): "
	pland: .asciiz "Landing input (0 = pick from list, 1 = type square): "
	pcap: .asciiz "Forced capture? (0 = no, 1 = yes): "
	pagain: .asciiz "\nPlay again? (0 = no, 1 = yes): "
	enumber: .asciiz "Enter a number from 0 to 1: "

	line: .asciiz "$==================$\n"
	lbr: .asciiz "[ "
	rbr: .asciiz "]\n"
	us: .asciiz "_ "
	blank: .asciiz " "
	usp: .asciiz " _ "

	turnb: .asciiz "Black's turn.\n"
	turnr: .asciiz "Red's turn.\n"
	mustcap: .asciiz "You must capture.\n"
	pstart: .asciiz "Enter starting square (-1 to offer a draw): "
	red: .asciiz "Red"
	black: .asciiz "Black"
	pdraw: .asciiz ", accept the draw? (1 = yes, 0 = no): "
	declined: .asciiz "Draw declined.\n"
	nocap: .asciiz "That piece has no capture.\n"
	nomoves: .asciiz "That piece has no moves.\n"
	invalid: .asciiz "Not a valid input! Try again: "
	range: .asciiz "Must be from 1 to 32!"
	empty: .asciiz "That square is empty!"
	wrong: .asciiz "Wrong color!"
	again: .asciiz " Try again: "
	penter: .asciiz "Enter landing square: "
	illegal: .asciiz "Illegal move! Try again: "
	lbrack: .asciiz "["
	rdot: .asciiz "]. "
	nl: .asciiz "\n"
	pchoose: .asciiz "Choose move: "
	notlist: .asciiz "Not in the list! Try again: "
	chainmsg: .asciiz "Chain! Keep jumping with the same piece.\n"

	ragree: .asciiz "Draw by agreement."
	rred: .asciiz "Red wins!"
	rblack: .asciiz "Black wins!"
	rthree: .asciiz "Draw by threefold repetition."
	rfifty: .asciiz "Draw by the 50-move rule."
	movesh: .asciiz "\n\nMoves:\n"

.text
.globl main
# main
main:
main_game_loop:
	la $a0, title
	li $v0, 4
	syscall

	la $a0, pmode
	jal read_choice
	move $s0, $v0

	la $a0, pchain
	jal read_choice
	move $s1, $v0

	la $a0, pland
	jal read_choice
	move $s2, $v0

	la $a0, pcap
	jal read_choice
	move $s3, $v0

	move $a0, $s0
	move $a1, $s1
	move $a2, $s2
	move $a3, $s3
	jal checkers

	li $t0, 0
	sw $t0, seenCount

main_turn_loop:
	jal print_board

	lw $t0, drawAgreed
	beq $t0, $zero, main_not_agreed
	la $s4, ragree
	j main_result

main_not_agreed:
	jal has_lost
	beq $v0, $zero, main_not_lost
	lw $t0, blackTurn
	beq $t0, $zero, main_black_wins
	la $s4, rred
	j main_result

main_black_wins:
	la $s4, rblack
	j main_result

main_not_lost:
	lw $t0, quietPlies
	bne $t0, $zero, main_keep_seen
	li $t0, 0
	sw $t0, seenCount

main_keep_seen:
	li $s5, 0
	li $s6, 0

main_rep_loop:
	lw $t0, seenCount
	bge $s6, $t0, exit_main_rep_loop
	li $t0, 33
	mult $s6, $t0
	mflo $t0
	la $t1, seen
	add $s7, $t1, $t0

	li $t2, 0

main_cmp_loop:
	bge $t2, 32, exit_main_cmp_loop
	la $t3, board
	add $t3, $t3, $t2
	lb $t3, 0($t3)
	add $t4, $s7, $t2
	lb $t4, 0($t4)
	bne $t3, $t4, main_rep_next
	addi $t2, $t2, 1
	j main_cmp_loop

exit_main_cmp_loop:
	lw $t3, blackTurn
	lb $t4, 32($s7)
	bne $t3, $t4, main_rep_next
	addi $s5, $s5, 1

main_rep_next:
	addi $s6, $s6, 1
	j main_rep_loop

exit_main_rep_loop:
	lw $t0, seenCount
	li $t1, 33
	mult $t0, $t1
	mflo $t1
	la $t2, seen
	add $s7, $t2, $t1

	li $t2, 0

main_store_loop:
	bge $t2, 32, exit_main_store_loop
	la $t3, board
	add $t3, $t3, $t2
	lb $t3, 0($t3)
	add $t4, $s7, $t2
	sb $t3, 0($t4)
	addi $t2, $t2, 1
	j main_store_loop

exit_main_store_loop:
	lw $t3, blackTurn
	sb $t3, 32($s7)
	addi $t0, $t0, 1
	sw $t0, seenCount

	addi $t0, $s5, 1
	bne $t0, 3, main_not_three
	la $s4, rthree
	j main_result

main_not_three:
	lw $t0, quietPlies
	bge $t0, 100, main_fifty
	jal play_move
	j main_turn_loop

main_fifty:
	la $s4, rfifty

main_result:
	move $a0, $s4
	li $v0, 4
	syscall

	la $a0, movesh
	li $v0, 4
	syscall

	la $a0, history
	li $v0, 4
	syscall

	la $a0, pagain
	jal read_choice
	beq $v0, $zero, exit
	j main_game_loop

exit:
	li $v0, 10
	syscall

# readStrict
read_strict:
	move $t9, $a0

read_strict_read:
	la $a0, buf
	li $a1, 65536
	li $v0, 8
	syscall

	la $t0, buf

read_strict_skip:
	lb $t1, 0($t0)
	beq $t1, ' ', read_strict_skip_next
	beq $t1, '\t', read_strict_skip_next
	beq $t1, '\r', read_strict_skip_next
	j read_strict_after_skip

read_strict_skip_next:
	addi $t0, $t0, 1
	j read_strict_skip

read_strict_after_skip:
	beq $t1, '\n', read_strict_read
	beq $t1, $zero, read_strict_read

	li $t2, 0
	li $t3, 7
	bne $t1, '-', read_strict_check_plus
	li $t2, 1
	li $t3, 8
	addi $t0, $t0, 1
	j read_strict_start

read_strict_check_plus:
	bne $t1, '+', read_strict_start
	addi $t0, $t0, 1

read_strict_start:
	li $t4, 0
	li $t5, 0
	li $t6, -214748364

read_strict_digits:
	lb $t1, 0($t0)
	bgt $t1, '9', exit_read_strict_digits
	ble $t1, 47, exit_read_strict_digits

	sub $t1, $t1, '0'
	bgt $t6, $t4, read_strict_fail
	bne $t4, $t6, read_strict_accumulate
	bgt $t1, $t3, read_strict_fail

read_strict_accumulate:
	li $t7, 10
	mult $t4, $t7
	mflo $t4
	sub $t4, $t4, $t1
	addi $t0, $t0, 1
	addi $t5, $t5, 1
	j read_strict_digits

exit_read_strict_digits:
	beq $t5, $zero, read_strict_fail

read_strict_tail:
	lb $t1, 0($t0)
	beq $t1, ' ', read_strict_tail_next
	beq $t1, '\t', read_strict_tail_next
	beq $t1, '\r', read_strict_tail_next
	beq $t1, '\n', read_strict_ok
	beq $t1, $zero, read_strict_ok
	j read_strict_fail

read_strict_tail_next:
	addi $t0, $t0, 1
	j read_strict_tail

read_strict_ok:
	bne $t2, $zero, read_strict_store
	sub $t4, $zero, $t4

read_strict_store:
	sw $t4, 0($t9)
	li $v0, 1
	jr $ra

read_strict_fail:
	li $v0, 0
	jr $ra

# readInt
read_int:
	addi $sp, $sp, -8
	sw $ra, 0($sp)
	sw $s0, 4($sp)

	move $s0, $a0

read_int_loop:
	move $a0, $s0
	jal read_strict
	bne $v0, $zero, exit_read_int

	la $a0, invalid
	li $v0, 4
	syscall
	j read_int_loop

exit_read_int:
	lw $ra, 0($sp)
	lw $s0, 4($sp)
	addi $sp, $sp, 8
	jr $ra

# readChoice
read_choice:
	addi $sp, $sp, -4
	sw $ra, 0($sp)

	li $v0, 4
	syscall

read_choice_loop:
	la $a0, choice
	jal read_strict
	beq $v0, $zero, read_choice_bad

	lw $t0, choice
	bltz $t0, read_choice_bad
	bgt $t0, 1, read_choice_bad

	move $v0, $t0
	j exit_read_choice

read_choice_bad:
	la $a0, enumber
	li $v0, 4
	syscall
	j read_choice_loop

exit_read_choice:
	lw $ra, 0($sp)
	addi $sp, $sp, 4
	jr $ra

# c
flip:
	bltz $a0, flip_out
	bgt $a0, 31, flip_out

	lw $t0, blackTurn
	bne $t0, $zero, flip_black

	li $t1, 31
	sub $v0, $t1, $a0
	jr $ra

flip_black:
	move $v0, $a0
	jr $ra

flip_out:
	li $v0, -1
	jr $ra

# fromUser
from_user:
	addi $sp, $sp, -4
	sw $ra, 0($sp)

	blez $a0, from_user_out
	bgt $a0, 32, from_user_out

	addi $a0, $a0, -1
	jal flip
	j exit_from_user

from_user_out:
	li $v0, -1

exit_from_user:
	lw $ra, 0($sp)
	addi $sp, $sp, 4
	jr $ra

# toUser
to_user:
	addi $sp, $sp, -4
	sw $ra, 0($sp)

	jal flip
	addi $v0, $v0, 1

	lw $ra, 0($sp)
	addi $sp, $sp, 4
	jr $ra

# badSquareMsg
bad_square_msg:
	bltz $a0, bad_square_msg_range

	la $t0, board
	add $t1, $t0, $a0
	lb $t2, 0($t1)
	beq $t2, '0', bad_square_msg_empty

	la $v0, wrong
	jr $ra

bad_square_msg_range:
	la $v0, range
	jr $ra

bad_square_msg_empty:
	la $v0, empty
	jr $ra

# squareInput
square_input:
	addi $sp, $sp, -12
	sw $ra, 0($sp)
	sw $s0, 4($sp)
	sw $s1, 8($sp)

	move $s0, $a1

	li $v0, 4
	syscall

square_input_loop:
	la $a0, tmp
	jal read_strict
	bne $v0, $zero, square_input_got

	la $a0, invalid
	li $v0, 4
	syscall
	j square_input_loop

square_input_got:
	lw $t0, tmp
	beq $t0, -1, square_input_draw

	move $a0, $t0
	jal from_user
	move $s1, $v0

	move $a0, $s1
	move $a1, $s0
	jal cell_check_moves
	bne $v0, $zero, square_input_ok

	move $a0, $s1
	jal bad_square_msg
	move $a0, $v0
	li $v0, 4
	syscall

	la $a0, again
	li $v0, 4
	syscall
	j square_input_loop

square_input_draw:
	li $v0, -2
	j exit_square_input

square_input_ok:
	move $v0, $s1

exit_square_input:
	lw $ra, 0($sp)
	lw $s0, 4($sp)
	lw $s1, 8($sp)
	addi $sp, $sp, 12
	jr $ra

# landingInput
landing_input:
	addi $sp, $sp, -20
	sw $ra, 0($sp)
	sw $s0, 4($sp)
	sw $s1, 8($sp)
	sw $s2, 12($sp)
	sw $s3, 16($sp)

	move $s0, $a0
	li $s1, 0

landing_input_count:
	bge $s1, $a1, exit_landing_input_count
	sll $t1, $s1, 2
	add $t2, $t1, $s0
	lw $t3, 0($t2)
	beq $t3, -1, exit_landing_input_count
	addi $s1, $s1, 1
	j landing_input_count

exit_landing_input_count:
	lw $t0, manualInput
	beq $t0, $zero, landing_input_list

	la $a0, penter
	li $v0, 4
	syscall

landing_input_manual:
	la $a0, tmp
	jal read_int

	lw $a0, tmp
	jal from_user
	move $s3, $v0
	li $s2, 0

landing_input_find:
	bge $s2, $s1, landing_input_illegal
	sll $t1, $s2, 2
	add $t2, $t1, $s0
	lw $t3, 0($t2)
	beq $t3, $s3, landing_input_found
	addi $s2, $s2, 1
	j landing_input_find

landing_input_found:
	move $v0, $t3
	j exit_landing_input

landing_input_illegal:
	la $a0, illegal
	li $v0, 4
	syscall
	j landing_input_manual

landing_input_list:
	li $s2, 0

landing_input_print:
	bge $s2, $s1, exit_landing_input_print

	la $a0, lbrack
	li $v0, 4
	syscall

	addi $a0, $s2, 1
	li $v0, 1
	syscall

	la $a0, rdot
	li $v0, 4
	syscall

	sll $t1, $s2, 2
	add $t2, $t1, $s0
	lw $a0, 0($t2)
	jal to_user
	move $a0, $v0
	li $v0, 1
	syscall

	la $a0, nl
	li $v0, 4
	syscall

	addi $s2, $s2, 1
	j landing_input_print

exit_landing_input_print:
	la $a0, pchoose
	li $v0, 4
	syscall

landing_input_choose:
	la $a0, tmp
	jal read_int

	lw $t0, tmp
	blez $t0, landing_input_notlist
	bgt $t0, $s1, landing_input_notlist

	addi $t0, $t0, -1
	sll $t1, $t0, 2
	add $t2, $t1, $s0
	lw $v0, 0($t2)
	j exit_landing_input

landing_input_notlist:
	la $a0, notlist
	li $v0, 4
	syscall
	j landing_input_choose

exit_landing_input:
	lw $ra, 0($sp)
	lw $s0, 4($sp)
	lw $s1, 8($sp)
	lw $s2, 12($sp)
	lw $s3, 16($sp)
	addi $sp, $sp, 20
	jr $ra

# rowOf
row_of:
	sra $v0, $a0, 2
	jr $ra

# colOf
col_of:
	andi $t0, $a0, 3
	sll $t0, $t0, 1
	sra $t1, $a0, 2
	andi $t1, $t1, 1
	bne $t1, $zero, col_of_odd
	addi $t0, $t0, 1

col_of_odd:
	move $v0, $t0
	jr $ra

# toCell
to_cell:
	sll $t0, $a0, 2
	srl $t1, $a1, 1
	add $v0, $t0, $t1
	jr $ra

# midOf
mid_of:
	addi $sp, $sp, -20
	sw $ra, 0($sp)
	sw $s0, 4($sp)
	sw $s1, 8($sp)
	sw $s2, 12($sp)
	sw $s3, 16($sp)
	move $s0, $a0
	move $s1, $a1

	move $a0, $s0
	jal row_of
	move $s2, $v0
	move $a0, $s1
	jal row_of
	sub $t0, $v0, $s2
	li $t1, 2
	div $t0, $t1
	mflo $t0
	add $s2, $s2, $t0

	move $a0, $s0
	jal col_of
	move $s3, $v0
	move $a0, $s1
	jal col_of
	sub $t0, $v0, $s3
	li $t1, 2
	div $t0, $t1
	mflo $t0
	add $s3, $s3, $t0

	move $a0, $s2
	move $a1, $s3
	jal to_cell

	lw $ra, 0($sp)
	lw $s0, 4($sp)
	lw $s1, 8($sp)
	lw $s2, 12($sp)
	lw $s3, 16($sp)
	addi $sp, $sp, 20
	jr $ra

# toKing
to_king:
	beq $a0, 'b', to_king_black
	beq $a0, 'r', to_king_red
	move $v0, $a0
	jr $ra

to_king_black:
	li $v0, 'B'
	jr $ra

to_king_red:
	li $v0, 'R'
	jr $ra

# Checkers
checkers:
	addi $sp, $sp, -4
	sw $ra, 0($sp)

	la $t0, forcedChain
	sw $a1, 0($t0)
	la $t0, manualInput
	sw $a2, 0($t0)
	la $t0, forcedCapture
	sw $a3, 0($t0)

	la $t0, blackTurn
	li $t1, 1
	sw $t1, 0($t0)
	la $t0, drawAgreed
	sw $zero, 0($t0)
	la $t0, quietPlies
	sw $zero, 0($t0)
	la $t0, histLen
	sw $zero, 0($t0)
	la $t0, history
	sb $zero, 0($t0)

	beq $a0, 0, checkers_normal
	beq $a0, 1, checkers_insane
	j exit_checkers

checkers_normal:
	jal normal_mode
	j exit_checkers

checkers_insane:
	jal insane_mode

exit_checkers:
	lw $ra, 0($sp)
	addi $sp, $sp, 4
	jr $ra

# normalMode
normal_mode:
	la $t1, board
	li $t0, 0

normal_mode_loop:
	bge $t0, 32, exit_normal_mode_loop
	add $t2, $t1, $t0
	bge $t0, 12, normal_mode_mid
	li $t3, 'r'
	j normal_mode_store

normal_mode_mid:
	bge $t0, 20, normal_mode_low
	li $t3, '0'
	j normal_mode_store

normal_mode_low:
	li $t3, 'b'

normal_mode_store:
	sb $t3, 0($t2)
	addi $t0, $t0, 1
	j normal_mode_loop

exit_normal_mode_loop:
	jr $ra

# insaneMode
insane_mode:
	la $t1, board
	li $t0, 0

insane_mode_loop:
	bge $t0, 32, exit_insane_mode_loop
	add $t2, $t1, $t0
	bge $t0, 12, insane_mode_mid
	li $t3, 'R'
	j insane_mode_store

insane_mode_mid:
	bge $t0, 20, insane_mode_low
	li $t3, '0'
	j insane_mode_store

insane_mode_low:
	li $t3, 'B'

insane_mode_store:
	sb $t3, 0($t2)
	addi $t0, $t0, 1
	j insane_mode_loop

exit_insane_mode_loop:
	jr $ra

# printBoard
print_board:
	la $a0, line
	li $v0, 4
	syscall

	la $t1, board
	li $t0, 0

print_board_loop:
	bge $t0, 32, exit_print_board_loop

	la $t3, blackTurn
	lw $t3, 0($t3)
	move $t4, $t0
	bne $t3, $zero, print_board_idx
	li $t4, 31
	sub $t4, $t4, $t0

print_board_idx:
	sra $t5, $t0, 2
	andi $t5, $t5, 1
	andi $t6, $t0, 3
	add $t7, $t1, $t4
	lb $t7, 0($t7)

	bne $t6, 0, print_board_row
	la $a0, lbr
	li $v0, 4
	syscall

print_board_row:
	bne $t5, 0, print_board_odd

	la $a0, us
	li $v0, 4
	syscall
	move $a0, $t7
	li $v0, 11
	syscall
	la $a0, blank
	li $v0, 4
	syscall
	j print_board_end

print_board_odd:
	move $a0, $t7
	li $v0, 11
	syscall
	la $a0, usp
	li $v0, 4
	syscall

print_board_end:
	bne $t6, 3, print_board_next
	la $a0, rbr
	li $v0, 4
	syscall

print_board_next:
	addi $t0, $t0, 1
	j print_board_loop

exit_print_board_loop:
	la $a0, line
	li $v0, 4
	syscall
	jr $ra

# cellCheck
cell_check:
	bltz $a0, cell_check_false
	bgt $a0, 31, cell_check_false

	la $t0, board
	add $t0, $t0, $a0
	lb $t1, 0($t0)
	la $t2, blackTurn
	lw $t2, 0($t2)
	beq $t2, $zero, cell_check_red

	beq $t1, 'b', cell_check_true
	beq $t1, 'B', cell_check_true
	j cell_check_false

cell_check_red:
	beq $t1, 'r', cell_check_true
	beq $t1, 'R', cell_check_true

cell_check_false:
	li $v0, 0
	jr $ra

cell_check_true:
	li $v0, 1
	jr $ra

# cellCheck
cell_check_moves:
	addi $sp, $sp, -36
	sw $ra, 0($sp)
	sw $s0, 4($sp)
	sw $s1, 8($sp)
	sw $s2, 12($sp)
	sw $s3, 16($sp)
	sw $s4, 20($sp)
	sw $s5, 24($sp)
	sw $s6, 28($sp)
	sw $s7, 32($sp)
	move $s0, $a0
	move $s1, $a1

	li $t0, 0

cell_check_moves_fill:
	bge $t0, 8, exit_cell_check_moves_fill
	sll $t1, $t0, 2
	add $t2, $t1, $s1
	li $t3, -1
	sw $t3, 0($t2)
	addi $t0, $t0, 1
	j cell_check_moves_fill

exit_cell_check_moves_fill:
	move $a0, $s0
	jal cell_check
	beq $v0, $zero, cell_check_moves_false

	li $s2, 0
	li $s3, 1

cell_check_moves_d_loop:
	bgt $s3, 2, exit_cell_check_moves_d_loop
	sub $s4, $zero, $s3

cell_check_moves_dr_loop:
	bgt $s4, $s3, exit_cell_check_moves_dr_loop
	sub $s5, $zero, $s3

cell_check_moves_dc_loop:
	bgt $s5, $s3, exit_cell_check_moves_dc_loop

	move $a0, $s0
	jal row_of
	add $s6, $v0, $s4
	move $a0, $s0
	jal col_of
	add $s7, $v0, $s5

	bltz $s6, cell_check_moves_skip
	bge $s6, 8, cell_check_moves_skip
	bltz $s7, cell_check_moves_skip
	bge $s7, 8, cell_check_moves_skip

	move $a0, $s6
	move $a1, $s7
	jal to_cell
	move $s6, $v0
	move $a0, $s0
	move $a1, $s6
	jal move_check
	beq $v0, $zero, cell_check_moves_skip

	sll $t0, $s2, 2
	add $t1, $t0, $s1
	sw $s6, 0($t1)
	addi $s2, $s2, 1

cell_check_moves_skip:
	add $s5, $s5, $s3
	add $s5, $s5, $s3
	j cell_check_moves_dc_loop

exit_cell_check_moves_dc_loop:
	add $s4, $s4, $s3
	add $s4, $s4, $s3
	j cell_check_moves_dr_loop

exit_cell_check_moves_dr_loop:
	addi $s3, $s3, 1
	j cell_check_moves_d_loop

exit_cell_check_moves_d_loop:
	li $v0, 1
	j exit_cell_check_moves

cell_check_moves_false:
	li $v0, 0

exit_cell_check_moves:
	lw $ra, 0($sp)
	lw $s0, 4($sp)
	lw $s1, 8($sp)
	lw $s2, 12($sp)
	lw $s3, 16($sp)
	lw $s4, 20($sp)
	lw $s5, 24($sp)
	lw $s6, 28($sp)
	lw $s7, 32($sp)
	addi $sp, $sp, 36
	jr $ra

# moveCheck
move_check:
	addi $sp, $sp, -24
	sw $ra, 0($sp)
	sw $s0, 4($sp)
	sw $s1, 8($sp)
	sw $s2, 12($sp)
	sw $s3, 16($sp)
	sw $s4, 20($sp)
	move $s0, $a0
	move $s1, $a1

	bltz $s1, move_check_false
	bgt $s1, 31, move_check_false
	la $t0, board
	add $t0, $t0, $s1
	lb $t1, 0($t0)
	bne $t1, '0', move_check_false

	move $a0, $s1
	jal row_of
	move $s2, $v0
	move $a0, $s0
	jal row_of
	sub $s2, $s2, $v0

	move $a0, $s1
	jal col_of
	move $s3, $v0
	move $a0, $s0
	jal col_of
	sub $s3, $s3, $v0

	move $s4, $s2
	bge $s2, 0, move_check_absdr
	sub $s4, $zero, $s2

move_check_absdr:
	move $t4, $s3
	bge $s3, 0, move_check_absdc
	sub $t4, $zero, $s3

move_check_absdc:
	beq $s2, 0, move_check_false
	bgt $s4, 2, move_check_false
	bne $t4, $s4, move_check_false

	la $t0, board
	add $t0, $t0, $s0
	lb $t1, 0($t0)
	beq $t1, 'B', move_check_kingok
	beq $t1, 'R', move_check_kingok
	la $t2, blackTurn
	lw $t2, 0($t2)
	beq $t2, $zero, move_check_redman
	bgt $s2, 0, move_check_false
	j move_check_kingok

move_check_redman:
	bltz $s2, move_check_false

move_check_kingok:
	bne $s4, 2, move_check_true

	move $a0, $s0
	move $a1, $s1
	jal mid_of
	la $t0, board
	add $t0, $t0, $v0
	lb $t1, 0($t0)
	la $t2, blackTurn
	lw $t2, 0($t2)
	beq $t2, $zero, move_check_redturn

	beq $t1, 'r', move_check_true
	beq $t1, 'R', move_check_true
	j move_check_false

move_check_redturn:
	beq $t1, 'b', move_check_true
	beq $t1, 'B', move_check_true

move_check_false:
	li $v0, 0
	j exit_move_check

move_check_true:
	li $v0, 1

exit_move_check:
	lw $ra, 0($sp)
	lw $s0, 4($sp)
	lw $s1, 8($sp)
	lw $s2, 12($sp)
	lw $s3, 16($sp)
	lw $s4, 20($sp)
	addi $sp, $sp, 24
	jr $ra

# chainCaptureAvail
chain_capture_avail:
	addi $sp, $sp, -32
	sw $ra, 0($sp)
	sw $s0, 4($sp)
	sw $s1, 8($sp)
	sw $s2, 12($sp)
	sw $s3, 16($sp)
	sw $s4, 20($sp)
	sw $s5, 24($sp)
	sw $s6, 28($sp)
	move $s0, $a0
	move $s1, $a1
	li $s2, 0
	li $s3, -2

chain_capture_avail_dr_loop:
	bgt $s3, 2, exit_chain_capture_avail_dr_loop
	li $s4, -2

chain_capture_avail_dc_loop:
	bgt $s4, 2, exit_chain_capture_avail_dc_loop

	move $a0, $s0
	jal row_of
	add $s5, $v0, $s3
	move $a0, $s0
	jal col_of
	add $s6, $v0, $s4

	bltz $s5, chain_capture_avail_skip
	bge $s5, 8, chain_capture_avail_skip
	bltz $s6, chain_capture_avail_skip
	bge $s6, 8, chain_capture_avail_skip

	move $a0, $s5
	move $a1, $s6
	jal to_cell
	move $s5, $v0
	move $a0, $s0
	move $a1, $s5
	jal move_check
	beq $v0, $zero, chain_capture_avail_skip

	sll $t0, $s2, 2
	add $t1, $t0, $s1
	sw $s5, 0($t1)
	addi $s2, $s2, 1

chain_capture_avail_skip:
	addi $s4, $s4, 4
	j chain_capture_avail_dc_loop

exit_chain_capture_avail_dc_loop:
	addi $s3, $s3, 4
	j chain_capture_avail_dr_loop

exit_chain_capture_avail_dr_loop:
	li $v0, 0
	ble $s2, 0, exit_chain_capture_avail
	li $v0, 1

exit_chain_capture_avail:
	lw $ra, 0($sp)
	lw $s0, 4($sp)
	lw $s1, 8($sp)
	lw $s2, 12($sp)
	lw $s3, 16($sp)
	lw $s4, 20($sp)
	lw $s5, 24($sp)
	lw $s6, 28($sp)
	addi $sp, $sp, 32
	jr $ra

# moveTo
move_to:
	la $t0, board
	add $t1, $t0, $a0
	add $t2, $t0, $a1
	lb $t3, 0($t1)
	lb $t4, 0($t2)
	sb $t4, 0($t1)
	sb $t3, 0($t2)
	jr $ra

# capture
capture:
	addi $sp, $sp, -12
	sw $ra, 0($sp)
	sw $s0, 4($sp)
	sw $s1, 8($sp)
	move $s0, $a0
	move $s1, $a1

	jal move_to

	move $a0, $s0
	move $a1, $s1
	jal mid_of
	la $t0, board
	add $t0, $t0, $v0
	li $t1, '0'
	sb $t1, 0($t0)

	lw $ra, 0($sp)
	lw $s0, 4($sp)
	lw $s1, 8($sp)
	addi $sp, $sp, 12
	jr $ra

# promotion
promotion:
	addi $sp, $sp, -8
	sw $ra, 0($sp)
	sw $s0, 4($sp)
	move $s0, $a0

	la $t0, board
	add $t0, $t0, $s0
	lb $a0, 0($t0)
	jal to_king
	la $t0, board
	add $t0, $t0, $s0
	sb $v0, 0($t0)

	lw $ra, 0($sp)
	lw $s0, 4($sp)
	addi $sp, $sp, 8
	jr $ra

# keepJumps
keep_jumps:
	addi $sp, $sp, -28
	sw $ra, 0($sp)
	sw $s0, 4($sp)
	sw $s1, 8($sp)
	sw $s2, 12($sp)
	sw $s3, 16($sp)
	sw $s4, 20($sp)
	sw $s5, 24($sp)
	move $s0, $a0
	move $s1, $a1
	li $s2, 0
	li $s3, 0

keep_jumps_loop:
	bge $s3, 8, exit_keep_jumps_loop
	sll $t0, $s3, 2
	add $t1, $t0, $s1
	lw $s4, 0($t1)
	beq $s4, -1, exit_keep_jumps_loop

	move $a0, $s4
	jal row_of
	move $s5, $v0
	move $a0, $s0
	jal row_of
	sub $s5, $s5, $v0

	beq $s5, 2, keep_jumps_keep
	beq $s5, -2, keep_jumps_keep
	j keep_jumps_next

keep_jumps_keep:
	sll $t0, $s2, 2
	add $t1, $t0, $s1
	sw $s4, 0($t1)
	addi $s2, $s2, 1

keep_jumps_next:
	addi $s3, $s3, 1
	j keep_jumps_loop

exit_keep_jumps_loop:
	move $s3, $s2

keep_jumps_fill:
	bge $s3, 8, exit_keep_jumps
	sll $t0, $s3, 2
	add $t1, $t0, $s1
	li $t2, -1
	sw $t2, 0($t1)
	addi $s3, $s3, 1
	j keep_jumps_fill

exit_keep_jumps:
	lw $ra, 0($sp)
	lw $s0, 4($sp)
	lw $s1, 8($sp)
	lw $s2, 12($sp)
	lw $s3, 16($sp)
	lw $s4, 20($sp)
	lw $s5, 24($sp)
	addi $sp, $sp, 28
	jr $ra

# resolveChain
resolve_chain:
	addi $sp, $sp, -24
	sw $ra, 0($sp)
	sw $s0, 4($sp)
	sw $s1, 8($sp)
	sw $s2, 12($sp)
	sw $s3, 16($sp)
	sw $s4, 20($sp)

	move $s0, $a0
	move $s1, $a1

	li $t0, 0
resolve_chain_save:
	bge $t0, 32, exit_resolve_chain_save
	la $t1, board
	add $t1, $t1, $t0
	lb $t2, 0($t1)
	la $t3, saved
	add $t3, $t3, $t0
	sb $t2, 0($t3)
	addi $t0, $t0, 1
	j resolve_chain_save
exit_resolve_chain_save:

	la $t0, board
	add $t0, $t0, $s0
	lb $t1, 0($t0)
	li $s2, 0
	beq $t1, 'b', resolve_chain_isman
	bne $t1, 'r', resolve_chain_far
resolve_chain_isman:
	li $s2, 1
resolve_chain_far:
	la $t0, blackTurn
	lw $t1, 0($t0)
	li $s4, 0
	bne $t1, $zero, resolve_chain_init
	li $s4, 7
resolve_chain_init:
	li $t0, 0
	li $t3, -1
resolve_chain_fill:
	bge $t0, 9, exit_resolve_chain_fill
	sll $t1, $t0, 2
	add $t2, $t1, $s1
	sw $t3, 0($t2)
	addi $t0, $t0, 1
	j resolve_chain_fill
exit_resolve_chain_fill:

	li $s3, 0
resolve_chain_loop:
	bge $s3, 9, exit_resolve_chain_loop
	la $t0, rjumps
	li $t1, -1
	sw $t1, 0($t0)
	sw $t1, 4($t0)
	sw $t1, 8($t0)
	sw $t1, 12($t0)

	move $a0, $s0
	la $a1, rjumps
	jal chain_capture_avail
	beqz $v0, exit_resolve_chain_loop
	la $t0, rjumps
	lw $t1, 4($t0)
	bne $t1, -1, exit_resolve_chain_loop

	lw $t2, 0($t0)
	sll $t3, $s3, 2
	add $t3, $t3, $s1
	sw $t2, 0($t3)
	addi $s3, $s3, 1

	move $a0, $s0
	move $a1, $t2
	jal capture
	la $t0, rjumps
	lw $s0, 0($t0)

	beqz $s2, resolve_chain_loop
	move $a0, $s0
	jal row_of
	bne $v0, $s4, resolve_chain_loop
exit_resolve_chain_loop:

	li $t0, 0
resolve_chain_restore:
	bge $t0, 32, exit_resolve_chain_restore
	la $t1, saved
	add $t1, $t1, $t0
	lb $t2, 0($t1)
	la $t3, board
	add $t3, $t3, $t0
	sb $t2, 0($t3)
	addi $t0, $t0, 1
	j resolve_chain_restore
exit_resolve_chain_restore:

	move $v0, $s0
	lw $ra, 0($sp)
	lw $s0, 4($sp)
	lw $s1, 8($sp)
	lw $s2, 12($sp)
	lw $s3, 16($sp)
	lw $s4, 20($sp)
	addi $sp, $sp, 24
	jr $ra

# hasLost
has_lost:
	addi $sp, $sp, -8
	sw $ra, 0($sp)
	sw $s0, 4($sp)

	li $s0, 0
has_lost_loop:
	bge $s0, 32, has_lost_true
	move $a0, $s0
	la $a1, lmoves
	jal cell_check_moves
	beqz $v0, has_lost_next
	la $t0, lmoves
	lw $t1, 0($t0)
	bne $t1, -1, has_lost_false
has_lost_next:
	addi $s0, $s0, 1
	j has_lost_loop

has_lost_true:
	li $v0, 1
	j exit_has_lost
has_lost_false:
	li $v0, 0
exit_has_lost:
	lw $ra, 0($sp)
	lw $s0, 4($sp)
	addi $sp, $sp, 8
	jr $ra

# mustCapture
must_capture:
	addi $sp, $sp, -8
	sw $ra, 0($sp)
	sw $s0, 4($sp)

	la $t0, forcedCapture
	lw $t1, 0($t0)
	beqz $t1, must_capture_false

	li $s0, 0
must_capture_loop:
	bge $s0, 32, must_capture_false
	move $a0, $s0
	jal cell_check
	beqz $v0, must_capture_next
	move $a0, $s0
	la $a1, jumps
	jal chain_capture_avail
	bne $v0, $zero, must_capture_true
must_capture_next:
	addi $s0, $s0, 1
	j must_capture_loop

must_capture_true:
	li $v0, 1
	j exit_must_capture
must_capture_false:
	li $v0, 0
exit_must_capture:
	lw $ra, 0($sp)
	lw $s0, 4($sp)
	addi $sp, $sp, 8
	jr $ra

# rec
append_char:
	la $t0, history
	la $t1, histLen
	lw $t2, 0($t1)
	add $t3, $t0, $t2
	sb $a0, 0($t3)
	sb $zero, 1($t3)
	addi $t2, $t2, 1
	sw $t2, 0($t1)
	jr $ra

# to_string
append_num:
	move $t0, $a0
	li $t1, 1
	li $t3, 10
append_num_scale:
	mult $t1, $t3
	mflo $t2
	bgt $t2, $t0, exit_append_num_scale
	move $t1, $t2
	j append_num_scale
exit_append_num_scale:

	la $t4, history
	la $t5, histLen
	lw $t6, 0($t5)
	add $t4, $t4, $t6
append_num_digits:
	beqz $t1, exit_append_num_digits
	div $t0, $t1
	mflo $t2
	mfhi $t0
	addi $t2, $t2, '0'
	sb $t2, 0($t4)
	addi $t4, $t4, 1
	addi $t6, $t6, 1
	div $t1, $t3
	mflo $t1
	j append_num_digits
exit_append_num_digits:
	sb $zero, 0($t4)
	sw $t6, 0($t5)
	jr $ra

# move
play_move:
	addi $sp, $sp, -36
	sw $ra, 0($sp)
	sw $s0, 4($sp)
	sw $s1, 8($sp)
	sw $s2, 12($sp)
	sw $s3, 16($sp)
	sw $s4, 20($sp)
	sw $s5, 24($sp)
	sw $s6, 28($sp)
	sw $s7, 32($sp)

	la $t0, blackTurn
	lw $t1, 0($t0)
	beqz $t1, play_move_redturn
	la $a0, turnb
	li $v0, 4
	syscall
	j play_move_capcheck
play_move_redturn:
	la $a0, turnr
	li $v0, 4
	syscall

play_move_capcheck:
	jal must_capture
	move $s7, $v0
	beqz $s7, play_move_ask
	la $a0, mustcap
	li $v0, 4
	syscall

play_move_ask:
	la $a0, pstart
	la $a1, moves
	jal square_input
	move $s0, $v0
	bne $s0, -2, play_move_got

	la $t0, blackTurn
	lw $t1, 0($t0)
	beqz $t1, play_move_blackname
	la $a0, red
	j play_move_askdraw
play_move_blackname:
	la $a0, black
play_move_askdraw:
	li $v0, 4
	syscall
	la $a0, pdraw
	li $v0, 4
	syscall
	la $a0, ans
	jal read_int
	la $t0, ans
	lw $t1, 0($t0)
	bne $t1, 1, play_move_declined
	li $t2, 1
	la $t3, drawAgreed
	sw $t2, 0($t3)
	j exit_play_move
play_move_declined:
	la $a0, declined
	li $v0, 4
	syscall
	j play_move_ask

play_move_got:
	beqz $s7, play_move_check
	move $a0, $s0
	la $a1, moves
	jal keep_jumps
play_move_check:
	la $t0, moves
	lw $t1, 0($t0)
	bne $t1, -1, play_move_landing
	beqz $s7, play_move_nomoves
	la $a0, nocap
	li $v0, 4
	syscall
	j play_move_ask
play_move_nomoves:
	la $a0, nomoves
	li $v0, 4
	syscall
	j play_move_ask

play_move_landing:
	la $a0, moves
	li $a1, 8
	jal landing_input
	move $s1, $v0

	la $t0, board
	add $t0, $t0, $s0
	lb $t1, 0($t0)
	li $s2, 0
	beq $t1, 'b', play_move_isman
	bne $t1, 'r', play_move_far
play_move_isman:
	li $s2, 1
play_move_far:
	la $t0, blackTurn
	lw $t1, 0($t0)
	li $s3, 0
	bne $t1, $zero, play_move_init
	li $s3, 7
play_move_init:
	la $t0, histLen
	lw $s4, 0($t0)
	li $s5, 0

play_move_loop:
	move $a0, $s1
	jal row_of
	move $s6, $v0
	move $a0, $s0
	jal row_of
	sub $t0, $s6, $v0
	li $s6, 0
	beq $t0, 2, play_move_jumpyes
	beq $t0, -2, play_move_jumpyes
	j play_move_jumpdone
play_move_jumpyes:
	li $s6, 1
	li $s5, 1
play_move_jumpdone:
	move $a0, $s0
	move $a1, $s1
	beqz $s6, play_move_plain
	jal capture
	j play_move_rec
play_move_plain:
	jal move_to

play_move_rec:
	la $t0, histLen
	lw $t1, 0($t0)
	beq $t1, $s4, play_move_nospace
	li $a0, ' '
	jal append_char
play_move_nospace:
	addi $a0, $s0, 1
	jal append_num
	li $a0, '-'
	beqz $s6, play_move_sep
	li $a0, 'x'
play_move_sep:
	jal append_char
	addi $a0, $s1, 1
	jal append_num
	move $s0, $s1

	beqz $s6, exit_play_move_loop
	beqz $s2, play_move_chain
	move $a0, $s0
	jal row_of
	beq $v0, $s3, exit_play_move_loop

play_move_chain:
	la $t0, forcedChain
	lw $t1, 0($t0)
	beqz $t1, play_move_prompt
	move $a0, $s0
	la $a1, path
	jal resolve_chain
	li $s7, 0
play_move_path:
	bge $s7, 9, exit_play_move_path
	la $t0, path
	sll $t1, $s7, 2
	add $t1, $t1, $t0
	lw $t2, 0($t1)
	beq $t2, -1, exit_play_move_path
	move $a0, $s0
	move $a1, $t2
	jal capture
	la $t0, path
	sll $t1, $s7, 2
	add $t1, $t1, $t0
	lw $s1, 0($t1)
	li $a0, ' '
	jal append_char
	addi $a0, $s0, 1
	jal append_num
	li $a0, 'x'
	jal append_char
	addi $a0, $s1, 1
	jal append_num
	move $s0, $s1
	addi $s7, $s7, 1
	j play_move_path
exit_play_move_path:
	beqz $s2, play_move_prompt
	move $a0, $s0
	jal row_of
	beq $v0, $s3, exit_play_move_loop

play_move_prompt:
	la $t0, chainMoves
	li $t1, -1
	sw $t1, 0($t0)
	sw $t1, 4($t0)
	sw $t1, 8($t0)
	sw $t1, 12($t0)
	move $a0, $s0
	la $a1, chainMoves
	jal chain_capture_avail
	beqz $v0, exit_play_move_loop

	jal print_board
	la $a0, chainmsg
	li $v0, 4
	syscall
	la $a0, chainMoves
	li $a1, 4
	jal landing_input
	move $s1, $v0
	j play_move_loop
exit_play_move_loop:

	beqz $s2, play_move_record
	move $a0, $s0
	jal row_of
	bne $v0, $s3, play_move_record
	move $a0, $s0
	jal promotion
play_move_record:
	li $a0, 10
	jal append_char

	la $t0, quietPlies
	bne $s2, $zero, play_move_reset
	bne $s5, $zero, play_move_reset
	lw $t1, 0($t0)
	addi $t1, $t1, 1
	sw $t1, 0($t0)
	j play_move_flip
play_move_reset:
	sw $zero, 0($t0)

play_move_flip:
	la $t0, blackTurn
	lw $t1, 0($t0)
	li $t2, 1
	sub $t1, $t2, $t1
	sw $t1, 0($t0)

exit_play_move:
	lw $ra, 0($sp)
	lw $s0, 4($sp)
	lw $s1, 8($sp)
	lw $s2, 12($sp)
	lw $s3, 16($sp)
	lw $s4, 20($sp)
	lw $s5, 24($sp)
	lw $s6, 28($sp)
	lw $s7, 32($sp)
	addi $sp, $sp, 36
	jr $ra
