.data
	board: .space 32  # 32 byte: r/b=tot, R/B=vua, 0=o trong
	saved: .space 32  # ban sao dung khi mo phong chuoi
	blackTurn: .space 4  # 1=Den, 0=Do
	rotateBoard: .word 1  # 1=xoay, 0=co dinh
	forcedChain: .space 4  # tu dong chuoi duy nhat
	manualInput: .space 4  # 1=nhap o, 0=danh sach
	forcedCapture: .space 4  # bat buoc an neu co
	drawAgreed: .space 4  # hai ben dong y hoa
	quietPlies: .space 4  # dem nua luot chi vua di thuong

	moves: .space 32  # 8 word cho dich hop le
	lmoves: .space 32  # mang dich khi kiem tra thua
	jumps: .space 16  # 4 word cho dich bat
	rjumps: .space 16  # dich bat khi mo phong
	chainMoves: .space 16  # dich bat tiep trong luot
	path: .space 48 # up to 12 capture destinations

	tmp: .space 4
	ans: .space 4
	choice: .space 4
	buf: .space 65536

	history: .space 100000  # chuoi bien ban ket thuc NUL
	histLen: .space 4  # so byte bien ban
	seen: .space 4000  # cac ban ghi 33 byte
	seenCount: .space 4  # so ban ghi dang luu

	loadStart: .word 0
    position_stage: .space 33  # 33 byte cho du lieu file tam
    position_byte: .space 1  # buffer doc tung byte
    position_filename: .space 1024  # buffer duong dan file
    pstartmode: .asciiz "Start (0 = new game, 1 = load position): "
    pfilename: .asciiz "Enter position file path: "
    loaderror: .asciiz "Invalid or unreadable position file. Returning to setup.\n"
    ploadretry: .asciiz "Return to setup? (0 = exit, 1 = yes): "
    loadok: .asciiz "Position loaded.\n"

    title: .asciiz "========= CHECKERS =========\n"
	pmode: .asciiz "Mode (0 = normal, 1 = insane/all kings): "
	pchain: .asciiz "Auto-resolve single-path chains? (0 = no, 1 = yes): "
	pland: .asciiz "Landing input (0 = pick from list, 1 = type square): "
	pcap: .asciiz "Forced capture? (0 = no, 1 = yes): "
	protate: .asciiz "Rotate board each turn? (0 = fixed, 1 = rotate): "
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
	illegal: .asciiz "Illegal move! Try again.\n"
	lbrack: .asciiz "["
	rdot: .asciiz "]. "
	nl: .asciiz "\n"
	pchoose: .asciiz "Choose move: "
	notlist: .asciiz "Not in the list! Try again.\n"
	chainmsg: .asciiz "Chain! Keep jumping with the same piece.\n"

	ragree: .asciiz "Draw by agreement."
	rred: .asciiz "Red wins!"
	rblack: .asciiz "Black wins!"
	rthree: .asciiz "Draw by threefold repetition."
	rfifty: .asciiz "Draw by the 50-move rule."
	movesh: .asciiz "\n\nMoves:\n"

# Bitmap Display: 512 x 512 physical pixels, 4 x 4 per unit.
# Logical resolution 128 x 128, 4 bytes per unit = 65536 bytes.
# Reserve framebuffer with syscall 9 at program startup.
.align 2
bitmap_base: .word 0
# 3x5 digit glyphs: each byte is one row, low 3 bits are pixels.
bitmap_digits:
    .byte 7,5,5,5,7      # 0
    .byte 2,6,2,2,7      # 1
    .byte 7,1,7,4,7      # 2
    .byte 7,1,7,1,7      # 3
    .byte 5,5,7,1,1      # 4
    .byte 7,4,7,1,7      # 5
    .byte 7,4,7,5,7      # 6
    .byte 7,1,1,1,1      # 7
    .byte 7,5,7,5,7      # 8
    .byte 7,5,7,1,7      # 9

.text
.globl main
# main
# Khoi tao framebuffer mot lan; sau do bat dau vong lap cac van.
main:
    # Allocate once, not again when the player restarts a game.
    # MARS default memory configuration: first heap address 0x10040000.
    li $a0, 65536
    li $v0, 9  # cap phat heap
    syscall
    sw $v0, bitmap_base
# Thiet lap van: $s0=mode, $s1=chain, $s2=manual, $s3=capture.
main_game_loop:
	la $a0, title
	li $v0, 4
	syscall

    la $a0, pstartmode
    jal read_choice
    sw $v0, loadStart
    li $s0, 0
    bnez $v0, main_position_options
    la $a0, pmode
    jal read_choice
    move $s0, $v0
# Doc cac tuy chon chung; chi bo qua mode neu nap file.
main_position_options:

	la $a0, pchain
	jal read_choice
	move $s1, $v0

	la $a0, pland
	jal read_choice
	move $s2, $v0

	la $a0, pcap
	jal read_choice
	move $s3, $v0

	la $a0, protate
	jal read_choice
	sw $v0, rotateBoard

	move $a0, $s0
	move $a1, $s1
	move $a2, $s2
	move $a3, $s3
    jal checkers  # khoi tao trang thai va cau hinh
    lw $t0, loadStart
    beqz $t0, main_position_ready
    jal load_position
    bnez $v0, main_position_ok
    la $a0, loaderror
    li $v0, 4
    syscall
    la $a0, ploadretry
    jal read_choice
    beqz $v0, exit
    j main_game_loop
main_position_ok:
    la $a0, loadok
    li $v0, 4
    syscall
# Xoa lich su lap the truoc khi bat dau van moi.
main_position_ready:
    li $t0, 0
	sw $t0, seenCount

# Hien thi, kiem tra ket qua, sau do xu ly mot luot.
main_turn_loop:
	jal print_board  # cap nhat ca console va bitmap

	lw $t0, drawAgreed
	beq $t0, $zero, main_not_agreed
	la $s4, ragree
	j main_result

# Neu ben dang di khong con nuoc hop le, ben kia thang.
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

# Nuoc bat hoac nuoc tot lam quietPlies=0: xoa cac the cu.
main_not_lost:
	lw $t0, quietPlies
	bne $t0, $zero, main_keep_seen
	li $t0, 0
	sw $t0, seenCount

# $s5=so lan trung; $s6=chi so ban ghi dang duyet.
main_keep_seen:
	li $s5, 0
	li $s6, 0

# Moi ban ghi seen dai 33 byte: 32 o va 1 byte ben di.
main_rep_loop:
	lw $t0, seenCount
	bge $s6, $t0, exit_main_rep_loop
	li $t0, 33  # kich thuoc mot ban ghi
	mult $s6, $t0
	mflo $t0
	la $t1, seen
	add $s7, $t1, $t0

	li $t2, 0

# So sanh tung byte ban co; khac mot o thi bo qua ban ghi.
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

# Chi dem trung the khi ben dang di cung trung.
exit_main_cmp_loop:
	lw $t3, blackTurn
	lb $t4, 32($s7)  # byte ben di
	bne $t3, $t4, main_rep_next
	addi $s5, $s5, 1

main_rep_next:
	addi $s6, $s6, 1
	j main_rep_loop

# Them trang thai hien tai vao cuoi mang seen.
exit_main_rep_loop:
	lw $t0, seenCount
	li $t1, 33
	mult $t0, $t1
	mflo $t1
	la $t2, seen
	add $s7, $t2, $t1

	li $t2, 0

# Sao chep 32 byte ban co vao ban ghi moi.
main_store_loop:
	bge $t2, 32, exit_main_store_loop
	la $t3, board
	add $t3, $t3, $t2
	lb $t3, 0($t3)
	add $t4, $s7, $t2
	sb $t3, 0($t4)
	addi $t2, $t2, 1
	j main_store_loop

# Luu ben di va tang seenCount; lan thu ba thi hoa.
exit_main_store_loop:
	lw $t3, blackTurn
	sb $t3, 32($s7)
	addi $t0, $t0, 1
	sw $t0, seenCount

	addi $t0, $s5, 1
	bne $t0, 3, main_not_three
	la $s4, rthree
	j main_result

# 100 nua luot yen lang = 50 nuoc cua moi ben.
main_not_three:
	lw $t0, quietPlies
	bge $t0, 100, main_fifty  
	jal play_move
	j main_turn_loop

main_fifty:
	la $s4, rfifty

# $s4 tro den chuoi ket qua; in bien ban va hoi choi lai.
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
# $a0=dia chi bien int; $v0=1 neu doc dung, 0 neu sai.
read_strict:
	move $t9, $a0

# Syscall 8 doc mot dong vao buffer buf.
read_strict_read:
	la $a0, buf
	li $a1, 65536
	li $v0, 8
	syscall

	la $t0, buf

# Bo qua khoang trang dau dong.
read_strict_skip:
	lb $t1, 0($t0)
	beq $t1, ' ', read_strict_skip_next
	beq $t1, '\t', read_strict_skip_next
	beq $t1, '\r', read_strict_skip_next
	j read_strict_after_skip

read_strict_skip_next:
	addi $t0, $t0, 1
	j read_strict_skip

# $t2=co dau am; $t3=chu so cuoi toi da (7 hoac 8).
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

# $t4=tich luy am; $t5=so chu so; $t6=nguong tran int.
read_strict_start:
	li $t4, 0
	li $t5, 0
	li $t6, -214748364

# Doc ASCII 0..9 va kiem tra tran truoc khi nhan 10.
read_strict_digits:
	lb $t1, 0($t0)
	bgt $t1, '9', exit_read_strict_digits
	ble $t1, 47, exit_read_strict_digits

	sub $t1, $t1, '0'  
	bgt $t6, $t4, read_strict_fail
	bne $t4, $t6, read_strict_accumulate
	bgt $t1, $t3, read_strict_fail

# Tich luy am: value = value*10 - digit (ho tro INT_MIN).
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

# Sau so chi chap nhan khoang trang hoac ket thuc dong.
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

# Ghi ket qua qua con tro $t9, tra ve thanh cong.
read_strict_store:
	sw $t4, 0($t9)
	li $v0, 1
	jr $ra

read_strict_fail:
	li $v0, 0
	jr $ra

# readInt
# $a0=dia chi int; lap doc den khi nhap dung.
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
# $a0=chuoi cau hoi; $v0=lua chon hop le 0/1.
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
# $a0=chi so 0..31; $v0=chi so theo goc nhin (hoac -1).
flip:
	bltz $a0, flip_out
	bgt $a0, 31, flip_out

	lw $t0, rotateBoard  # 0 = khong xoay
	beqz $t0, flip_black
	lw $t0, blackTurn
	bne $t0, $zero, flip_black

	li $t1, 31
	sub $v0, $t1, $a0  # 31 - i
	jr $ra

flip_black:
	move $v0, $a0
	jr $ra

flip_out:
	li $v0, -1
	jr $ra

# fromUser
# $a0=so o 1..32; $v0=chi so noi bo hoac -1.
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
# $a0=chi so noi bo; $v0=so o hien thi 1..32 (dau vao hop le).
to_user:
	addi $sp, $sp, -4
	sw $ra, 0($sp)

	jal flip
	addi $v0, $v0, 1

	lw $ra, 0($sp)
	addi $sp, $sp, 4
	jr $ra

# badSquareMsg
# $a0=chi so da quy doi; $v0=dia chi thong bao loi.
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
# $a0=prompt, $a1=mang moves[8]; $v0=o nguon hoac -2 de nghi hoa.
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

# Doi so o sang chi so noi bo, kiem tra quan va sinh dich.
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
# $a0=mang dich, $a1=suc chua; $v0=chi so dich duoc chon.
landing_input:
	addi $sp, $sp, -20
	sw $ra, 0($sp)
	sw $s0, 4($sp)
	sw $s1, 8($sp)
	sw $s2, 12($sp)
	sw $s3, 16($sp)

	move $s0, $a0
	li $s1, 0

# Dem so dich hop le den -1 hoac het suc chua.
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

# Nhap so o truc tiep va doi ve chi so noi bo.
landing_input_manual:
	la $a0, tmp
	jal read_int

	lw $a0, tmp
	jal from_user
	move $s3, $v0
	li $s2, 0

# Tim chi so vua nhap trong danh sach dich hop le.
landing_input_find:
	bge $s2, $s1, landing_input_illegal
	sll $t1, $s2, 2  # offset = index*4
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
	li $v0, -1  # Bao dich khong hop le cho ham goi
	j exit_landing_input

# Che do danh sach: in cac dich theo thu tu 1..n.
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

# Chi chap nhan lua chon 1..n, sau do tra phan tu tuong ung.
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
	li $v0, -1  # Bao lua chon khong hop le cho ham goi
	j exit_landing_input

exit_landing_input:
	lw $ra, 0($sp)
	lw $s0, 4($sp)
	lw $s1, 8($sp)
	lw $s2, 12($sp)
	lw $s3, 16($sp)
	addi $sp, $sp, 20
	jr $ra

# rowOf
# $a0=i; $v0=i/4 (hang, chi so hop le).
row_of:
	sra $v0, $a0, 2  # chia 4
	jr $ra

# colOf
# $a0=i; $v0=2*(i%4)+1 neu hang chan, neu le thi +0.
col_of:
	andi $t0, $a0, 3  # i % 4
	sll $t0, $t0, 1  # nhan 2
	sra $t1, $a0, 2
	andi $t1, $t1, 1
	bne $t1, $zero, col_of_odd
	addi $t0, $t0, 1

col_of_odd:
	move $v0, $t0
	jr $ra

# toCell
# $a0=hang, $a1=cot toi; $v0=4*hang+cot/2.
to_cell:
	sll $t0, $a0, 2  # hang*4
	srl $t1, $a1, 1  # cot/2
	add $v0, $t0, $t1
	jr $ra

# midOf
# $a0=nguon, $a1=dich; $v0=chi so o trung diem.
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
# $a0=ky tu quan; $v0=b->B, r->R, con lai giu nguyen.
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
# $a0=mode, $a1=chain, $a2=manual, $a3=capture; reset van.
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
# Khoi tao 12 tot do, 8 o trong, 12 tot den.
normal_mode:
	la $t1, board
	li $t0, 0

normal_mode_loop:
	bge $t0, 32, exit_normal_mode_loop
	add $t2, $t1, $t0
	bge $t0, 12, normal_mode_mid  # het 12 quan Do
	li $t3, 'r'
	j normal_mode_store

normal_mode_mid:
	bge $t0, 20, normal_mode_low  # het 8 o trong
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
# Khoi tao tuong tu Normal, nhung tat ca quan la vua.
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
# Ve Bitmap, sau do in ban co ky tu; khong doi trang thai.
print_board:
    # Refresh the bitmap at every existing board-display point.
    # Preserve return address because print_board is now non-leaf.
    addiu $sp, $sp, -8
    sw $ra, 4($sp)
    jal bitmap_render
	la $a0, line
	li $v0, 4
	syscall

	la $t1, board
	li $t0, 0

# $t0=chi so hien thi; $t4=chi so that (dao neu can).
print_board_loop:
	bge $t0, 32, exit_print_board_loop

	la $t3, blackTurn
	lw $t3, 0($t3)
	move $t4, $t0
	lw $t5, rotateBoard
	beqz $t5, print_board_idx
	bne $t3, $zero, print_board_idx
	li $t4, 31
	sub $t4, $t4, $t0

# Lay hang chan/le va vi tri trong hang de chen o sang.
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
    lw $ra, 4($sp)
    addiu $sp, $sp, 8
	jr $ra

# cellCheck
# $a0=o nguon; $v0=1 neu quan thuoc ben dang di, 0 neu khong.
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
# $a0=nguon, $a1=moves[8]; $v0=1 neu nguon hop le.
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

# Dat 8 phan tu = -1 de danh dau dich chua su dung.
cell_check_moves_fill:
	bge $t0, 8, exit_cell_check_moves_fill
	sll $t1, $t0, 2
	add $t2, $t1, $s1
	li $t3, -1
	sw $t3, 0($t2)
	addi $t0, $t0, 1
	j cell_check_moves_fill

# Kiem tra quan nguon truoc khi sinh dich.
exit_cell_check_moves_fill:
	move $a0, $s0
	jal cell_check
	beq $v0, $zero, cell_check_moves_false

	li $s2, 0
	li $s3, 1

# $s3=d (1/2); $s4=dr, $s5=dc; $s2=so dich.
cell_check_moves_d_loop:
	bgt $s3, 2, exit_cell_check_moves_d_loop
	sub $s4, $zero, $s3

cell_check_moves_dr_loop:
	bgt $s4, $s3, exit_cell_check_moves_dr_loop
	sub $s5, $zero, $s3

# Tinh toa do dich ung vien ($s6=hang, $s7=cot).
cell_check_moves_dc_loop:
	bgt $s5, $s3, exit_cell_check_moves_dc_loop

	move $a0, $s0
	jal row_of
	add $s6, $v0, $s4
	move $a0, $s0
	jal col_of
	add $s7, $v0, $s5

	bltz $s6, cell_check_moves_skip  # loai dich ngoai ban
	bge $s6, 8, cell_check_moves_skip
	bltz $s7, cell_check_moves_skip
	bge $s7, 8, cell_check_moves_skip

	move $a0, $s6
	move $a1, $s7
	jal to_cell
	move $s6, $v0
	move $a0, $s0
	move $a1, $s6
	jal move_check  # kiem tra luat nuoc di
	beq $v0, $zero, cell_check_moves_skip

	sll $t0, $s2, 2
	add $t1, $t0, $s1
	sw $s6, 0($t1)  # them dich vao mang
	addi $s2, $s2, 1

# Thu huong cot con lai bang buoc nhay 2*d.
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
# $a0=nguon hop le, $a1=dich; $v0=1 neu nuoc di hop le.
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
	bne $t1, '0', move_check_false  # dich phai trong

	move $a0, $s1
	jal row_of
	move $s2, $v0
	move $a0, $s0
	jal row_of
	sub $s2, $s2, $v0  # dr = hang dich - hang nguon

	move $a0, $s1
	jal col_of
	move $s3, $v0
	move $a0, $s0
	jal col_of
	sub $s3, $s3, $v0  # dc = cot dich - cot nguon

	move $s4, $s2
	bge $s2, 0, move_check_absdr
	sub $s4, $zero, $s2

move_check_absdr:
	move $t4, $s3
	bge $s3, 0, move_check_absdc
	sub $t4, $zero, $s3

# Kiem tra |dr|=|dc| va khoang cach 1 hoac 2 o.
move_check_absdc:
	beq $s2, 0, move_check_false
	bgt $s4, 2, move_check_false
	bne $t4, $s4, move_check_false  # khong di cheo

	la $t0, board
	add $t0, $t0, $s0
	lb $t1, 0($t0)
	beq $t1, 'B', move_check_kingok  # vua bo qua huong tien
	beq $t1, 'R', move_check_kingok
	la $t2, blackTurn
	lw $t2, 0($t2)
	beq $t2, $zero, move_check_redman
	bgt $s2, 0, move_check_false
	j move_check_kingok

# Tot Do chi duoc di ve hang tang; Den ve hang giam.
move_check_redman:
	bltz $s2, move_check_false

# Nuoc di 1 o hop le; nhay 2 o can kiem tra quan giua.
move_check_kingok:
	bne $s4, 2, move_check_true

	move $a0, $s0
	move $a1, $s1
	jal mid_of  # tim quan bi nhay qua
	la $t0, board
	add $t0, $t0, $v0
	lb $t1, 0($t0)
	la $t2, blackTurn
	lw $t2, 0($t2)
	beq $t2, $zero, move_check_redturn

	beq $t1, 'r', move_check_true
	beq $t1, 'R', move_check_true
	j move_check_false

# Neu Do di, quan bi nhay qua phai la b hoac B.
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
# $a0=nguon, $a1=chain[4]; $v0=1 neu co nuoc bat.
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

# Chi thu 4 huong nhay: dr,dc thuoc {-2,+2}.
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
	sw $s5, 0($t1)  # luu dich bat hop le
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
# $a0=nguon, $a1=dich trong; doi hai byte va phong vua ngay.
move_to:
	la $t0, board
	add $t1, $t0, $a0
	add $t2, $t0, $a1
	lb $t3, 0($t1)
	lb $t4, 0($t2)
	sb $t4, 0($t1)  # o nguon nhan gia tri o dich
	sb $t3, 0($t2)  # o dich nhan quan

    # Promote at every landing, including simulated captures.
    # Black reaches row 0 (indices 0..3); Red reaches row 7 (28..31).
    beq $t3, 'b', move_to_black_promotion
    bne $t3, 'r', move_to_done
    blt $a1, 28, move_to_done  # Do chua toi hang cuoi
    j move_to_promote
move_to_black_promotion:
    bgt $a1, 3, move_to_done  # Den chua toi hang cuoi
# Chuyen den promotion bang j de giu dia chi tro ve.
move_to_promote:
    move $a0, $a1
    j promotion                 # tail call: preserve caller's return address
move_to_done:
	jr $ra

# capture
# $a0=nguon, $a1=dich; di chuyen roi xoa quan o trung diem.
capture:
	addi $sp, $sp, -12
	sw $ra, 0($sp)
	sw $s0, 4($sp)
	sw $s1, 8($sp)
	move $s0, $a0
	move $s1, $a1

	jal move_to  # di chuyen va phong vua neu can

	move $a0, $s0
	move $a1, $s1
	jal mid_of  # lay chi so quan bi bat
	la $t0, board
	add $t0, $t0, $v0
	li $t1, '0'
	sb $t1, 0($t0)  # xoa quan bi bat

	lw $ra, 0($sp)
	lw $s0, 4($sp)
	lw $s1, 8($sp)
	addi $sp, $sp, 12
	jr $ra

# promotion
# $a0=o can phong vua; doi ky tu quan trong board.
promotion:
	addi $sp, $sp, -8
	sw $ra, 0($sp)
	sw $s0, 4($sp)
	move $s0, $a0

	la $t0, board
	add $t0, $t0, $s0
	lb $a0, 0($t0)
	jal to_king  # doi b/r thanh B/R
	la $t0, board
	add $t0, $t0, $s0
	sb $v0, 0($t0)

	lw $ra, 0($sp)
	lw $s0, 4($sp)
	addi $sp, $sp, 8
	jr $ra

# keepJumps
# $a0=nguon, $a1=moves[8]; loc bo nuoc di thuong tai cho.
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

# $s3=chi so doc, $s2=chi so ghi; chi giu |dr|=2.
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

	beq $s5, 2, keep_jumps_keep  # giu nuoc nhay 2 hang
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

# Dien -1 vao phan cuoi sau khi nen danh sach.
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
# $a0=nguon, $a1=path[12]; $v0=dich cuoi mo phong.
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
# Sao luu board vao saved truoc khi mo phong bat quan.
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

    # capture -> move_to promotes immediately on the simulated board.

	li $t0, 0
	li $t3, -1
# Khoi tao path[12] bang -1.
resolve_chain_fill:
	bge $t0, 12, exit_resolve_chain_fill
	sll $t1, $t0, 2
	add $t2, $t1, $s1
	sw $t3, 0($t2)
	addi $t0, $t0, 1
	j resolve_chain_fill
exit_resolve_chain_fill:

	li $s3, 0
# Tim nuoc bat; dung neu khong co hoac co nhieu dich.
resolve_chain_loop:
	bge $s3, 12, exit_resolve_chain_loop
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
	bne $t1, -1, exit_resolve_chain_loop  # co hon mot dich

	lw $t2, 0($t0)
	sll $t3, $s3, 2
	add $t3, $t3, $s1
	sw $t2, 0($t3)  # ghi dich vao path
	addi $s3, $s3, 1

	move $a0, $s0
	move $a1, $t2
	jal capture  # bat thu, co the phong vua
	la $t0, rjumps
	lw $s0, 0($t0)

    j resolve_chain_loop # keep testing as king after promotion
exit_resolve_chain_loop:

	li $t0, 0
# Khoi phuc board that, chi giu danh sach path.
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
# $v0=1 neu ben dang di khong co bat ky nuoc di hop le nao.
has_lost:
	addi $sp, $sp, -8
	sw $ra, 0($sp)
	sw $s0, 4($sp)

	li $s0, 0
# Quet 32 o; tim thay mot dich hop le thi chua thua.
has_lost_loop:
	bge $s0, 32, has_lost_true
	move $a0, $s0
	la $a1, lmoves
	jal cell_check_moves
	beqz $v0, has_lost_next
	la $t0, lmoves
	lw $t1, 0($t0)
	bne $t1, -1, has_lost_false  # con it nhat mot nuoc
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
# $v0=1 neu bat buoc an dang bat va co quan an duoc.
must_capture:
	addi $sp, $sp, -8
	sw $ra, 0($sp)
	sw $s0, 4($sp)

	la $t0, forcedCapture
	lw $t1, 0($t0)
	beqz $t1, must_capture_false  

	li $s0, 0
# Quet cac quan cua ben dang di de tim mot nuoc bat.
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
# $a0=ky tu; them vao history, tang histLen va ghi NUL.
append_char:
	la $t0, history
	la $t1, histLen
	lw $t2, 0($t1)
	add $t3, $t0, $t2
	sb $a0, 0($t3)
	sb $zero, 1($t3)  # ket thuc chuoi
	addi $t2, $t2, 1
	sw $t2, 0($t1)
	jr $ra

# to_string
# $a0=so o (1..32); doi sang chu so ASCII va them history.
append_num:
	move $t0, $a0
	li $t1, 1
	li $t3, 10
# Tim luy thua 10 lon nhat khong vuot qua so can ghi.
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
# Chia lay tung chu so tu trai sang phai.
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
# Xu ly mot luot: nhap, di/bat, ghi bien ban, doi ben.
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

# $s7=co bat buoc an o dau luot.
play_move_capcheck:
	jal must_capture
	move $s7, $v0
	beqz $s7, play_move_ask
	la $a0, mustcap
	li $v0, 4
	syscall

# Nhap nguon $s0; -2 la de nghi hoa, khong phai mot o.
play_move_ask:
	la $a0, pstart
	la $a1, moves
	jal square_input  # nhap nguon va sinh moves
	move $s0, $v0
	bne $s0, -2, play_move_got

	la $t0, blackTurn
	lw $t1, 0($t0)
	beqz $t1, play_move_blackname
	la $a0, red
	j play_move_askdraw
play_move_blackname:
	la $a0, black
# Doi phuong nhap 1 de hoa; neu tu choi thi cung ben di tiep.
play_move_askdraw:
	li $v0, 4
    	syscall
    	la $a0, pdraw
    	jal read_choice
   	beqz $v0, play_move_declined
   	li $t2, 1
    	la $t3, drawAgreed
    	sw $t2, 0($t3)
    	j exit_play_move
play_move_declined:
	la $a0, declined
	li $v0, 4
	syscall
	j play_move_ask

# Neu bat buoc an, loc danh sach dich bang keep_jumps.
play_move_got:
	beqz $s7, play_move_check
	move $a0, $s0
	la $a1, moves
	jal keep_jumps  # chi giu nuoc bat
# Neu danh sach rong (-1), yeu cau chon lai quan.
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

# $s1=dich; $s2=co quan ban dau la tot.
play_move_landing:
	la $a0, moves
	li $a1, 8
	jal landing_input
	bltz $v0, play_move_ask  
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
    # s2 retains original man/king status for quietPlies only.
# $s4=histLen dau luot, $s5=co da bat quan trong luot.
play_move_init:
	la $t0, histLen
	lw $s4, 0($t0)
	li $s5, 0

# Tinh chenh lech hang de phan biet di thuong va bat.
play_move_loop:
	move $a0, $s1
	jal row_of
	move $s6, $v0
	move $a0, $s0
	jal row_of
	sub $t0, $s6, $v0  # do lech hang
	li $s6, 0
	beq $t0, 2, play_move_jumpyes
	beq $t0, -2, play_move_jumpyes
	j play_move_jumpdone
# $s6=co buoc nhay hien tai; $s5=co da bat trong luot.
play_move_jumpyes:
	li $s6, 1
	li $s5, 1
play_move_jumpdone:
	move $a0, $s0
	move $a1, $s1
	beqz $s6, play_move_plain
	jal capture  # bat quan
	j play_move_rec
play_move_plain:
	jal move_to  # di thuong

# Ghi nguon va dich theo so o co dinh (chi so + 1).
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
	move $s0, $s1  # dich thanh nguon moi

	beqz $s6, exit_play_move_loop
    # Continue the capture chain even if the piece has just become a king.

# Neu Auto Chain bat, mo phong de tim doan bat duy nhat.
play_move_chain:
	la $t0, forcedChain
	lw $t1, 0($t0)
	beqz $t1, play_move_prompt
	move $a0, $s0
	la $a1, path
	jal resolve_chain  # tim chuoi tu dong
	li $s7, 0
# $s7=chi so path; thuc hien tung buoc bat tren board that.
play_move_path:
	bge $s7, 12, exit_play_move_path
	la $t0, path
	sll $t1, $s7, 2
	add $t1, $t1, $t0
	lw $t2, 0($t1)
	beq $t2, -1, exit_play_move_path
	move $a0, $s0
	move $a1, $t2
	jal capture  # cap nhat board that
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
    # Promotion was already applied to each actual landing by move_to.

# Tim dich bat tiep cua cung quan; neu con thi chon dich.
play_move_prompt:
	la $t0, chainMoves
	li $t1, -1
	sw $t1, 0($t0)
	sw $t1, 4($t0)
	sw $t1, 8($t0)
	sw $t1, 12($t0)
	move $a0, $s0
	la $a1, chainMoves
	jal chain_capture_avail  # kiem tra bat tiep
	beqz $v0, exit_play_move_loop

	jal print_board
	la $a0, chainmsg
	li $v0, 4
	syscall
play_move_chain_landing:
	la $a0, chainMoves
	li $a1, 4
	jal landing_input
	bltz $v0, play_move_chain_landing  # Bat tiep: giu quan, nhap lai dich
	move $s1, $v0
	j play_move_loop
exit_play_move_loop:
    # No end-of-turn promotion: already handled at landing.
# Ket thuc dong bien ban; cap nhat bo dem quietPlies.
play_move_record:
	li $a0, 10
	jal append_char

	la $t0, quietPlies
	bne $s2, $zero, play_move_reset  # tot da di
	bne $s5, $zero, play_move_reset  # da bat quan
	lw $t1, 0($t0)
	addi $t1, $t1, 1
	sw $t1, 0($t0)
	j play_move_flip
# Nuoc tot hoac bat quan: dat lai quietPlies = 0.
play_move_reset:
	sw $zero, 0($t0)

# Doi ben dang di: blackTurn = 1 - blackTurn.
play_move_flip:
	la $t0, blackTurn
	lw $t1, 0($t0)
	li $t2, 1
	sub $t1, $t2, $t1  # dao 0 <-> 1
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

# ================================================================
# BITMAP DISPLAY MODULE
# MARS Tools -> Bitmap Display:
# Unit width/height = 4; display width/height = 512;
# base address = 0x10040000 (heap), default memory configuration.
# Connect before running. Keep delayed branching disabled as in original.
# Run I/O remains the input interface. No change to game rules.
# Each logical tile is 16 x 16 units; row stride = 128*4 = 512 bytes.
# ================================================================

# bitmap_render(): draw all 64 squares from board[32].
# s0 = framebuffer, s1 = tile row, s2 = tile column
# s3 = square color, s4 = piece (or '0'), s5 = tile address
# s6 = local y, s7 = local x. All saved registers restored on return.
# Ve 64 o; $s0=framebuffer, $s1/$s2=hang/cot, $s3=mau nen.
bitmap_render:
    addiu $sp, $sp, -40
    sw $ra, 36($sp)
    sw $s0, 0($sp)
    sw $s1, 4($sp)
    sw $s2, 8($sp)
    sw $s3, 12($sp)
    sw $s4, 16($sp)
    sw $s5, 20($sp)
    sw $s6, 24($sp)
    sw $s7, 28($sp)

    lw $s0, bitmap_base
    beqz $s0, bitmap_render_done
    li $s1, 0
bitmap_tile_row:
    bge $s1, 8, bitmap_render_done
    li $s2, 0
# Tinh dia chi o, mau nen va quan theo tuy chon xoay.
bitmap_tile_col:
    bge $s2, 8, bitmap_next_row

    # Tile origin byte offset: row*8192 + column*64.
    sll $t0, $s1, 13  # hang*8192 byte
    sll $t1, $s2, 6  # cot*64 byte
    addu $s5, $s0, $t0
    addu $s5, $s5, $t1

    # Only dark squares (row + col odd) are playable.
    li $s3, 0x00F1EEE5       # ivory light tile
    li $s4, '0'
    addu $t0, $s1, $s2
    andi $t0, $t0, 1
    beqz $t0, bitmap_tile_fill
    li $s3, 0x006B7D8B       # blue-gray dark tile

    # Display index k = 4*row + floor(col/2).
    # Same orientation as original print_board:
    # Black turn: board[k]; Red turn: board[31-k].
    sll $t0, $s1, 2
    srl $t1, $s2, 1
    addu $t0, $t0, $t1
    lw $t1, rotateBoard
    beqz $t1, bitmap_piece_index
    lw $t1, blackTurn
    bnez $t1, bitmap_piece_index
    li $t1, 31
    subu $t0, $t1, $t0
bitmap_piece_index:
    la $t1, board
    addu $t1, $t1, $t0
    lbu $s4, 0($t1)

# $s6/$s7=toa do pixel cuc bo y/x; moi o 16x16 don vi.
bitmap_tile_fill:
    li $s6, 0
bitmap_pixel_row:
    bge $s6, 16, bitmap_tile_label
    li $s7, 0
# Mac dinh mau nen; neu co quan thi kiem tra hinh tron.
bitmap_pixel_col:
    bge $s7, 16, bitmap_next_pixel_row
    move $t0, $s3           # default background color
    beq $s4, '0', bitmap_store_pixel

    # Filled disk: (x-8)^2 + (y-6)^2 <= 25.
    # Center slightly above middle leaves space for square number.
    addiu $t1, $s7, -8
    addiu $t2, $s6, -6
    mul $t1, $t1, $t1
    mul $t2, $t2, $t2
    addu $t3, $t1, $t2
    bgt $t3, 25, bitmap_store_pixel
    beq $s4, 'r', bitmap_red_disk
    beq $s4, 'R', bitmap_red_disk
    beq $s4, 'b', bitmap_black_disk
    beq $s4, 'B', bitmap_black_disk
    j bitmap_store_pixel
bitmap_red_disk:
    li $t0, 0x00951E17       # red outline
    bgt $t3, 16, bitmap_store_pixel
    li $t0, 0x00EF3025       # red fill
    j bitmap_king_mark
bitmap_black_disk:
    li $t0, 0x00414A52       # black outline
    bgt $t3, 16, bitmap_store_pixel
    li $t0, 0x00171719       # black fill
# Chi ve tam vang neu quan la vua R/B.
bitmap_king_mark:
    # Gold center distinguishes kings from ordinary pieces.
    beq $s4, 'R', bitmap_gold
    bne $s4, 'B', bitmap_store_pixel
bitmap_gold:
    bgt $t3, 4, bitmap_store_pixel
    li $t0, 0x00FFD45C
# Ghi word mau RGB vao dia chi pixel da tinh.
bitmap_store_pixel:
    # Address = tile origin + local y*512 + local x*4.
    sll $t1, $s6, 9  # y*512 byte
    sll $t2, $s7, 2  # x*4 byte
    addu $t1, $t1, $t2
    addu $t1, $s5, $t1
    sw $t0, 0($t1)  # ve mot pixel logic
    addiu $s7, $s7, 1
    j bitmap_pixel_col
bitmap_next_pixel_row:
    addiu $s6, $s6, 1
    j bitmap_pixel_row

# Danh so o toi tu 1..32; tach hang chuc va don vi.
bitmap_tile_label:
    # Number only playable squares, 1..32 in current player's view.
    addu $t0, $s1, $s2
    andi $t0, $t0, 1
    beqz $t0, bitmap_next_col
    sll $t0, $s1, 2
    srl $t1, $s2, 1
    addu $t0, $t0, $t1
    addiu $s4, $t0, 1       # reuse s4 after drawing the piece
    addiu $a0, $s5, 5636    # y=11, x=1 (11*512+4)
    blt $s4, 10, bitmap_single_digit

    # Two digits; compute tens and ones separately.
    li $t0, 10
    divu $s4, $t0
    mflo $a1
    mfhi $s6                # ones saved across the digit call
    jal bitmap_draw_digit
    addiu $a0, $s5, 5652    # y=11, x=5
    move $a1, $s6
    jal bitmap_draw_digit
    j bitmap_next_col
bitmap_single_digit:
    move $a1, $s4
    jal bitmap_draw_digit
bitmap_next_col:
    addiu $s2, $s2, 1
    j bitmap_tile_col
bitmap_next_row:
    addiu $s1, $s1, 1
    j bitmap_tile_row

bitmap_render_done:
    lw $s0, 0($sp)
    lw $s1, 4($sp)
    lw $s2, 8($sp)
    lw $s3, 12($sp)
    lw $s4, 16($sp)
    lw $s5, 20($sp)
    lw $s6, 24($sp)
    lw $s7, 28($sp)
    lw $ra, 36($sp)
    addiu $sp, $sp, 40
    jr $ra

# bitmap_draw_digit(a0 = top-left pixel address, a1 = digit 0..9)
# Draw a white 3x5 bitmap glyph. Transparent background.
# Leaf function; clobbers only temporary registers.
# $a0=dia chi pixel goc, $a1=so 0..9; ve glyph 3x5.
bitmap_draw_digit:
    la $t0, bitmap_digits
    sll $t1, $a1, 2
    addu $t1, $t1, $a1     # digit*5
    addu $t0, $t0, $t1
    move $t2, $a0
    li $t3, 0
    li $t8, 0x00FFFFFF
bitmap_digit_row:
    bge $t3, 5, bitmap_digit_done
    lbu $t4, 0($t0)
    li $t5, 4              # mask for leftmost bit
    move $t6, $t2
# Doc tung bit glyph; bit 1 ve trang, bit 0 giu nen.
bitmap_digit_col:
    beqz $t5, bitmap_digit_next_row
    and $t7, $t4, $t5
    beqz $t7, bitmap_digit_skip
    sw $t8, 0($t6)
bitmap_digit_skip:
    addiu $t6, $t6, 4
    srl $t5, $t5, 1
    j bitmap_digit_col
bitmap_digit_next_row:
    addiu $t0, $t0, 1
    addiu $t2, $t2, 512
    addiu $t3, $t3, 1
    j bitmap_digit_row
bitmap_digit_done:
    jr $ra

# load_position: read a custom board from an ASCII text file.
# First non-whitespace character: b/r (side to move).
# Next 32: board in fixed Black-side order. Max file size 1024 bytes.
# Return $v0=1 on success, 0 on failure. Board only changed on success.
# Nhap duong dan; $v0=1 neu nap thanh cong, 0 neu loi.
load_position:
    addiu $sp, $sp, -28
    sw $s0, 0($sp)
    sw $s1, 4($sp)
    sw $s2, 8($sp)
    sw $s3, 12($sp)
    sw $s4, 16($sp)
    sw $s5, 20($sp)
    sw $s6, 24($sp)
    la $a0, pfilename
    li $v0, 4
    syscall
    la $a0, position_filename
    li $a1, 1024
    li $v0, 8
    syscall
    la $t0, position_filename
    li $t2, 0
# Cat CR/LF khoi duong dan truoc khi mo file.
lp_filename_loop:
    lbu $t1, 0($t0)
    beqz $t1, lp_filename_end
    beq $t1, 10, lp_filename_cut
    beq $t1, 13, lp_filename_cut
    addiu $t0, $t0, 1
    addiu $t2, $t2, 1
    j lp_filename_loop
lp_filename_cut:
    sb $zero, 0($t0)
# Mo file chi doc bang syscall 13, kiem tra descriptor.
lp_filename_end:
    beqz $t2, lp_fail
    bge $t2, 1023, lp_fail
    la $a0, position_filename
    li $a1, 0           # read-only
    li $a2, 0
    li $v0, 13          # open
    syscall
    bltz $v0, lp_fail
    move $s0, $v0      # file descriptor
    li $s1, 0          # bytes read
    li $s2, 0          # non-whitespace bytes
    li $s3, 0          # red pieces
    li $s4, 0          # black pieces
    la $s6, position_stage
# Syscall 14 doc 1 byte; $s1=tong byte, $s2=byte co nghia.
lp_read:
    move $a0, $s0
    la $a1, position_byte
    li $a2, 1
    li $v0, 14          # read one byte
    syscall
    bltz $v0, lp_close_fail
    beqz $v0, lp_eof
    addiu $s1, $s1, 1
    bgt $s1, 1024, lp_close_fail
    lbu $t0, position_byte
    beq $t0, 32, lp_read
    beq $t0, 9, lp_read
    beq $t0, 10, lp_read
    beq $t0, 13, lp_read
    bge $s2, 33, lp_close_fail  # du lieu qua dai
    bnez $s2, lp_piece
    beq $t0, 'b', lp_store
    beq $t0, 'r', lp_store
    j lp_close_fail
# Kiem tra ky tu quan; $s3=so quan Do, $s4=so quan Den.
lp_piece:
    beq $t0, '0', lp_store
    beq $t0, 'b', lp_black_man
    beq $t0, 'B', lp_black
    beq $t0, 'r', lp_red_man
    beq $t0, 'R', lp_red
    j lp_close_fail
# Tu choi tot Den o hang phong vua (vi tri file 1..4).
lp_black_man:
    ble $s2, 4, lp_close_fail  # man already on promotion row
lp_black:
    addiu $s4, $s4, 1
    bgt $s4, 12, lp_close_fail
    j lp_store
# Tu choi tot Do o hang phong vua (vi tri file 29..32).
lp_red_man:
    bge $s2, 29, lp_close_fail
lp_red:
    addiu $s3, $s3, 1
    bgt $s3, 12, lp_close_fail
# Luu ky tu vao buffer tam position_stage, chua sua board.
lp_store:
    addu $t1, $s6, $s2
    sb $t0, 0($t1)
    addiu $s2, $s2, 1
    j lp_read
# Kiem tra du 33 ky tu va ban khong rong; dong file.
lp_eof:
    bne $s2, 33, lp_close_fail
    addu $t0, $s3, $s4
    beqz $t0, lp_close_fail
    move $a0, $s0
    li $v0, 16          # close
    syscall
    # Commit validated board and side to move.
    la $t0, board
    addiu $t1, $s6, 1
    li $t2, 32
# Sao chep 32 ky tu da kiem tra vao ban co that.
lp_copy:
    lbu $t3, 0($t1)
    sb $t3, 0($t0)
    addiu $t0, $t0, 1
    addiu $t1, $t1, 1
    addiu $t2, $t2, -1
    bnez $t2, lp_copy
    lbu $t0, 0($s6)
    li $t1, 'b'
    xor $t0, $t0, $t1
    sltiu $t0, $t0, 1
    sw $t0, blackTurn  # ben dang di
    # checkers already reset history, drawAgreed and quietPlies;
    # main resets seenCount before entering the turn loop.
    li $v0, 1
    j lp_return
# Neu loi sau khi mo file, dong descriptor truoc khi tra 0.
lp_close_fail:
    move $a0, $s0
    li $v0, 16
    syscall
lp_fail:
    li $v0, 0
# Khoi phuc thanh ghi va tra ket qua nap file.
lp_return:
    lw $s0, 0($sp)
    lw $s1, 4($sp)
    lw $s2, 8($sp)
    lw $s3, 12($sp)
    lw $s4, 16($sp)
    lw $s5, 20($sp)
    lw $s6, 24($sp)
    addiu $sp, $sp, 28
    jr $ra
