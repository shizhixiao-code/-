# Binary-search validation model for N=100 floors and hidden threshold K=67.
# Results are stored at data-memory byte addresses 0, 4, 8, 12 and 16.
start:
    addiu $1,  $0, 100       # N
    addiu $2,  $0, 67        # K
    addiu $3,  $0, 1         # low
    addu  $4,  $1, $0        # high
    addu  $5,  $0, $0        # drops
    addu  $6,  $0, $0        # broken eggs
    addu  $7,  $0, $0        # last_broken
    addu  $8,  $0, $0        # result

search_loop:
    slt   $9,  $4, $3
    bne   $9,  $0, search_done
    subu  $10, $4, $3
    srl   $10, $10, 1
    addu  $11, $3, $10       # middle
    addiu $5,  $5, 1
    slt   $12, $2, $11       # K < middle means the egg breaks
    bne   $12, $0, egg_breaks

egg_survives:
    addu  $8,  $11, $0
    addiu $3,  $11, 1
    addu  $7,  $0, $0
    j     search_loop

egg_breaks:
    addiu $6,  $6, 1
    addiu $4,  $11, -1
    addiu $7,  $0, 1
    j     search_loop

search_done:
    addu  $13, $6, $0
    bne   $7,  $0, store_results
    addiu $13, $13, 1

store_results:
    sw    $8,  0($0)         # detected threshold
    sw    $5,  4($0)         # total drops
    sw    $13, 8($0)         # total eggs used
    sw    $6,  12($0)        # broken eggs
    sw    $7,  16($0)        # last egg broken
halt:
    j     halt
