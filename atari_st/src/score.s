| Score and skill (`score` $0131, `skill` $0134: 3 bytes each, low first, as on the NES). Nothing shows
| them during play; the score corridor and the end of a world use them.
| $E2E5: points by a value: under 3 -> 100, 3-4 -> 300, 5-15 -> 500, 16-31 -> 1000, 32-63 -> 2000,
| 64-127 -> 4000, 128 and over -> 8000 (10 is only reached through $E2DE's 0 case)

| an enemy ended (a2): score and skill both get the points of its hearts' worth ($859E, $E319, $E328)
score_kill:
        moveq   #0,%d0
        move.b  E_FL(%a2),%d0
        lsr.b   #3,%d0
        lea     enemy_hearts(%pc),%a0
        move.b  0(%a0,%d0.w),%d0
        bsr.s   points
        lea     V_SCORE(%a5),%a0
        bsr.s   add3
        lea     V_SKILL(%a5),%a0
        bra.s   add3

| d0.b = a value -> d1.l = its points ($E2E5)
points:
        moveq   #7,%d2
        cmp.b   #0x80,%d0
        bcc.s   1f
        moveq   #6,%d2
        cmp.b   #0x40,%d0
        bcc.s   1f
        moveq   #5,%d2
        cmp.b   #0x20,%d0
        bcc.s   1f
        moveq   #4,%d2
        cmp.b   #0x10,%d0
        bcc.s   1f
        moveq   #3,%d2
        cmp.b   #5,%d0
        bcc.s   1f
        moveq   #2,%d2
        cmp.b   #3,%d0
        bcc.s   1f
        moveq   #1,%d2
1:      add.w   %d2,%d2
        moveq   #0,%d1
        move.w  point_table(%pc,%d2.w),%d1
        rts
point_table:
        .word   10,100,300,500,1000,2000,4000,8000

| (a0): 3 bytes, low first, += d1, held at 9,999,999 ($98967F) as the NES does ($E332)
add3:
        moveq   #0,%d2
        move.b  2(%a0),%d2
        swap    %d2
        move.b  1(%a0),%d2
        lsl.w   #8,%d2
        move.b  (%a0),%d2
        add.l   %d1,%d2
        cmp.l   #0x98967F,%d2
        bls.s   1f
        move.l  #0x98967F,%d2
1:      move.b  %d2,(%a0)
        lsr.l   #8,%d2
        move.b  %d2,1(%a0)
        lsr.l   #8,%d2
        move.b  %d2,2(%a0)
        rts

| An arrow shot: skill loses 10 ($D3EC: $E36F with 0, which $E2DE makes 10). Keeps all registers.
skill_arrow:
        movem.l %d0-%d2/%a0,-(%sp)
        moveq   #10,%d1
        bsr.s   skill_sub
        movem.l (%sp)+,%d0-%d2/%a0
        rts

| Pit hurt: skill loses 300, not below 0 ($E36F with 3)
skill_hurt:
        moveq   #3,%d0
        bsr     points
skill_sub:
        lea     V_SKILL(%a5),%a0
        moveq   #0,%d2
        move.b  2(%a0),%d2
        swap    %d2
        move.b  1(%a0),%d2
        lsl.w   #8,%d2
        move.b  (%a0),%d2
        sub.l   %d1,%d2
        bcc.s   1f
        moveq   #0,%d2
1:      move.b  %d2,(%a0)
        lsr.l   #8,%d2
        move.b  %d2,1(%a0)
        lsr.l   #8,%d2
        move.b  %d2,2(%a0)
        rts
