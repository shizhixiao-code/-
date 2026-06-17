# Directed functional test covering all 31 implemented MIPS instructions.
start:
    addi  $1,  $0, 5
    addiu $2,  $0, -3
    add   $3,  $1, $1
    addu  $4,  $2, $1
    sub   $5,  $1, $2
    subu  $6,  $2, $1
    and   $7,  $1, $3
    or    $8,  $1, $3
    xor   $9,  $1, $3
    nor   $10, $1, $3
    slt   $11, $2, $1
    sltu  $12, $2, $1
    sll   $13, $1, 2
    srl   $14, $10, 4
    sra   $15, $10, 4
    sllv  $16, $1, $1
    srlv  $17, $13, $1
    srav  $18, $2, $1
    andi  $19, $10, 0x00ff
    ori   $20, $0, 0x1234
    xori  $21, $20, 0x00ff
    lui   $22, 0x1234
    slti  $23, $2, 0
    sltiu $24, $1, -1
    sw    $20, 0($0)
    lw    $25, 0($0)
    addiu $26, $0, 0
    beq   $25, $20, beq_ok
    addiu $26, $0, 1
beq_ok:
    bne   $1, $2, bne_ok
    addiu $26, $0, 2
bne_ok:
    jal   subroutine
after_jal:
    sw    $27, 4($0)
    j     done
subroutine:
    addiu $27, $0, 0x55
    jr    $31
done:
    sw    $26, 8($0)
    sw    $25, 12($0)
halt:
    j     halt
