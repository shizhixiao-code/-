# Pisa Tower egg-drop threshold search for MARS 4.5.
# All address loading and computation use instructions listed in the lab sheet.
# The syscall instruction is additionally required for MARS console I/O.

.data
prompt_floors:    .asciiz "Input the number of floors N: "
prompt_threshold: .asciiz "Input the hidden threshold K (0 <= K <= N): "
label_threshold:  .asciiz "Detected threshold: "
label_drops:      .asciiz "\nTotal drops: "
label_eggs:       .asciiz "\nTotal eggs used: "
label_broken:     .asciiz "\nBroken eggs: "
label_last:       .asciiz "\nLast egg broken (1=yes, 0=no): "
newline:          .asciiz "\n"

.text
.globl main
main:
    # Read N into $s0.
    addiu $v0, $zero, 4
    lui   $a0, 0x1001
    ori   $a0, $a0, 0x0000
    syscall
    addiu $v0, $zero, 5
    syscall
    addu  $s0, $v0, $zero

    # Read the hidden threshold K into $s1.
    addiu $v0, $zero, 4
    lui   $a0, 0x1001
    ori   $a0, $a0, 0x001f
    syscall
    addiu $v0, $zero, 5
    syscall
    addu  $s1, $v0, $zero

    # Register allocation:
    # $s2=low, $s3=high, $s4=drops, $s5=broken eggs,
    # $s6=last broken flag, $s7=detected threshold.
    addiu $s2, $zero, 1
    addu  $s3, $s0, $zero
    addu  $s4, $zero, $zero
    addu  $s5, $zero, $zero
    addu  $s6, $zero, $zero
    addu  $s7, $zero, $zero

search_loop:
    # Stop when low > high.
    slt   $t0, $s3, $s2
    bne   $t0, $zero, search_done

    # middle = low + (high - low) / 2
    subu  $t1, $s3, $s2
    srl   $t1, $t1, 1
    addu  $t2, $s2, $t1
    addiu $s4, $s4, 1

    # The egg breaks exactly when middle > K.
    slt   $t3, $s1, $t2
    bne   $t3, $zero, egg_breaks

egg_survives:
    addu  $s7, $t2, $zero
    addiu $s2, $t2, 1
    addu  $s6, $zero, $zero
    j     search_loop

egg_breaks:
    addiu $s5, $s5, 1
    addiu $s3, $t2, -1
    addiu $s6, $zero, 1
    j     search_loop

search_done:
    # Distinct eggs used = broken eggs + 1 when the final egg survives.
    addu  $t4, $s5, $zero
    bne   $s6, $zero, eggs_ready
    addiu $t4, $t4, 1

eggs_ready:
    # Print the results. $t4 must be preserved across the syscalls below.
    addu  $s0, $t4, $zero

    addiu $v0, $zero, 4
    lui   $a0, 0x1001
    ori   $a0, $a0, 0x004c
    syscall
    addiu $v0, $zero, 1
    addu  $a0, $s7, $zero
    syscall

    addiu $v0, $zero, 4
    lui   $a0, 0x1001
    ori   $a0, $a0, 0x0061
    syscall
    addiu $v0, $zero, 1
    addu  $a0, $s4, $zero
    syscall

    addiu $v0, $zero, 4
    lui   $a0, 0x1001
    ori   $a0, $a0, 0x0070
    syscall
    addiu $v0, $zero, 1
    addu  $a0, $s0, $zero
    syscall

    addiu $v0, $zero, 4
    lui   $a0, 0x1001
    ori   $a0, $a0, 0x0083
    syscall
    addiu $v0, $zero, 1
    addu  $a0, $s5, $zero
    syscall

    addiu $v0, $zero, 4
    lui   $a0, 0x1001
    ori   $a0, $a0, 0x0092
    syscall
    addiu $v0, $zero, 1
    addu  $a0, $s6, $zero
    syscall

    addiu $v0, $zero, 4
    lui   $a0, 0x1001
    ori   $a0, $a0, 0x00b3
    syscall

    addiu $v0, $zero, 10
    syscall
