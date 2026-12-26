| The fortress's boss room (kind $F: room $37; bank 5 $830D): the centurions Pit has freed ($9707) and
| their arrows ($9964), the boss ($A812) and his three fireballs ($AA83). The slots are the NES's: the
| centurions $70, $80, $90 (V_LAIR + $10, $20, $30), the fireballs $A0, $A8, $B0 (+ $40, $48, $50, 8 bytes
| each), the boss $B8 (+ $58: y, flags, target, x, x speed, y speed, timer).
BOSS    = V_LAIR+0x58
B_T     = 6

f_bossroom:
        bsr     f_cents
        bsr     f_carrows
        move.w  V_FNUM(%a5),%d0                 | (World 2's: $B001; World 3's: $B801)
        subq.w  #1,%d0
        beq     f_boss2
        bpl     f_boss3
        bsr     f_boss
        bsr     f_fballs                        | ($A801 runs $AA83 twice a frame)
        bra     f_fballs

| ---- the centurions ($96A0, $9716) -----------------------------------------------------------------
| While none is in the room and some are left ($0156), up to three come in at the top above Pit. Each
| keeps its own place beside and above him ($9762, $97AA) and flies there ($DBF8); one the boss or a
| fireball touches ($97F7: flags $81) falls out of the room.
f_cents:
        lea     V_LAIR+0x10(%a5),%a2
        move.b  E_FL(%a2),%d0
        or.b    16+E_FL(%a2),%d0
        or.b    32+E_FL(%a2),%d0
        bne.s   3f
        move.w  V_CENT(%a5),%d0
        beq.s   3f
        tst.b   %d0
        bpl.s   0f
        clr.w   V_CENT(%a5)                     | ($96CA)
        bra.s   3f
0:      cmp.w   #1,%d0
        beq.s   2f
        cmp.w   #2,%d0
        beq.s   1f
        bsr.s   f_cin
1:      lea     V_LAIR+0x20(%a5),%a2
        bsr.s   f_cin
2:      lea     V_LAIR+0x30(%a5),%a2
        bsr.s   f_cin
3:      lea     V_LAIR+0x10(%a5),%a2
        lea     V_CPIC(%a5),%a3
        moveq   #1,%d7                          | ($9754: slot $70 is 1, $80 0, $90 2)
        bsr.s   f_c1
        lea     V_LAIR+0x20(%a5),%a2
        lea     V_CPIC+4(%a5),%a3
        moveq   #0,%d7
        bsr.s   f_c1
        lea     V_LAIR+0x30(%a5),%a2
        lea     V_CPIC+8(%a5),%a3
        moveq   #2,%d7
        bra.s   f_c1
f_cin:                                          | $96D0
        clr.b   E_Y(%a2)
        clr.b   E_VY(%a2)
        clr.b   7(%a2)
        move.b  PX(%a5),E_X(%a2)
        subq.w  #1,V_CENT(%a5)
        move.b  #0x80,E_FL(%a2)
        move.b  #0xD5,E_TG(%a2)
        move.b  #0x20,E_VX(%a2)
        tst.b   XS(%a5)
        bpl.s   9f
        move.b  #0xDB,E_TG(%a2)
        move.b  #0xE0,E_VX(%a2)
9:      rts
f_c1:                                           | $9716
        move.b  E_FL(%a2),%d0
        beq     9f
        and.b   #7,%d0
        cmp.b   #1,%d0
        bne.s   2f
        cmp.b   #0xF8,E_Y(%a2)                  | $9740: struck: down 2 a frame and out
        bcc.s   1f
        addq.b  #2,E_Y(%a2)
        move.b  #1,(%a3)
        move.b  E_Y(%a2),1(%a3)
        move.b  E_X(%a2),2(%a3)
        rts
1:      st      (%a3)
        bra     f_gone                          | $DD55
2:      lea     cent_dx(%pc),%a0
        add.w   %d7,%a0
        move.b  PX(%a5),%d0                     | $9762: beside Pit, ahead of him
        move.b  (%a0),%d1
        tst.b   XS(%a5)
        bmi.s   3f
        add.b   %d1,%d0
        bra.s   4f
3:      sub.b   %d1,%d0
4:      move.b  E_TG(%a2),%d2
        and.b   #0xF0,%d2
        sub.b   E_X(%a2),%d0
        bcs.s   5f
        cmp.b   #8,%d0
        bcs.s   6f
        or.b    3(%a0),%d2
        bra.s   6f
5:      cmp.b   #0xF0,%d0
        bcc.s   6f
        or.b    6(%a0),%d2
6:      move.b  %d2,E_TG(%a2)
        move.b  PY(%a5),%d0                     | $97AA: above him, between two lines
        sub.b   9(%a0),%d0
        sub.b   E_Y(%a2),%d0
        bcs.s   7f
        moveq   #0x40,%d1
        bra.s   8f
7:      move.b  PY(%a5),%d0
        sub.b   12(%a0),%d0
        sub.b   E_Y(%a2),%d0
        bcc.s   81f
        move.b  #0xB0,%d1
8:      and.b   #0x0F,%d2
        or.b    %d1,%d2
        move.b  %d2,E_TG(%a2)
81:     move.l  %a3,-(%sp)
        bsr     move_obj_far                        | $DBF8
        move.l  (%sp)+,%a3
        moveq   #14,%d0                         | $972D: poses $64-$67, by the frame and Pit's facing
        btst    #3,FC(%a5)
        bne.s   82f
        addq.b  #2,%d0
82:     tst.b   XS(%a5)
        bmi.s   83f
        addq.b  #1,%d0
83:     move.b  %d0,(%a3)
        move.b  E_Y(%a2),1(%a3)
        move.b  E_X(%a2),2(%a3)
9:      rts
cent_dx:        .byte   0x18,0x10,0x08          | $9799
cent_r:         .byte   0x06,0x04,0x03          | $9793
cent_l:         .byte   0x09,0x0A,0x0B          | $9796
cent_lo:        .byte   0x18,0x30,0x48          | $97D6
cent_hi:        .byte   0x10,0x28,0x40          | $97D9
        .even

| $9964: each centurion shoots when Pit does (B pressed), the way Pit faces, while its arrow is not flying
f_carrows:
        lea     V_CARR(%a5),%a2
        lea     V_LAIR+0x10(%a5),%a4
        moveq   #2,%d7
1:      tst.b   1(%a2)
        bmi.s   3f
        btst    #6,V_NEW+1(%a5)
        beq.s   3f
        move.b  #0x80,2(%a2)
        move.b  E_Y(%a4),(%a2)
        move.b  E_X(%a4),3(%a2)
        move.b  #0x84,%d0
        tst.b   XS(%a5)
        bpl.s   2f
        move.b  #0x8C,%d0
2:      move.b  %d0,1(%a2)
3:      movem.l %d7/%a2/%a4,-(%sp)
        bsr     arrow_far                           | $D6A3
        movem.l (%sp)+,%d7/%a2/%a4
        addq.w  #4,%a2
        lea     16(%a4),%a4
        dbra    %d7,1b
        rts

| $97F7: a centurion at the boss or fireball a2 (|dy| < 12, |dx| < 8): it is struck. Z set then.
b_cent:
        lea     V_LAIR+0x10(%a5),%a0
        bsr     arrow_hit_far
        beq.s   1f
        lea     16(%a0),%a0
        bsr     arrow_hit_far
        beq.s   1f
        lea     16(%a0),%a0
        bsr     arrow_hit_far
        bne.s   9f
1:      move.b  #0x81,E_FL(%a0)
        snd     0,0x80                          | $9801
        moveq   #0,%d0
9:      rts

| ---- the boss ($A812) -------------------------------------------------------------------------------
| States (flags & 7): 0 placed at (168, 208); 1 a frame; 2 he walks left ($D0, taken when the frame counter
| is 0) and leaps (the timer: from $80 up it rises, y speed its high nibble, then falls until he stands on
| a block); level with Pit's x, or left of x $20, 3: he runs right ($40) to x $D0 and turns. An arrow
| ($D9C8: Pit's two, the first two centurions', the hammer) costs him health ($AB31) and lifts him 16
| lines; none left: 4, he bursts ($9A86), 5 the treasure lies there for 256 frames, then the stage ends.
f_boss:
        lea     BOSS(%a5),%a2
        bsr     esamples_far                        | $E0BF
        moveq   #7,%d0
        and.b   E_FL(%a2),%d0
        add.w   %d0,%d0
        move.w  1f(%pc,%d0.w),%d0
        jmp     1f(%pc,%d0.w)
1:      .word   b_0-1b, b_1-1b, b_2-1b, b_3-1b, b_4-1b, b_5-1b, b_6-1b, b_6-1b
b_0:    move.b  #0xD0,E_X(%a2)                  | $A82B
        move.b  #0xA8,E_Y(%a2)
        move.b  #2,E_TG(%a2)
        st      E_VX(%a2)
        clr.b   E_VY(%a2)
        move.b  #0x81,E_FL(%a2)
        move.b  #0xC0,B_T(%a2)
        bra     b_draw
b_1:    addq.b  #1,E_FL(%a2)                    | $A84D
        clr.b   B_T(%a2)
        bra     b_draw
b_2:    move.b  B_T(%a2),%d0                    | $A91E
        bmi.s   b_up
        bne.s   b_fall
        bsr     b_walk
        bsr     b_leap
        bra     b_common
b_3:    cmp.b   #0xD0,E_X(%a2)                  | $A886
        bcs.s   1f
        subq.b  #1,E_FL(%a2)
        move.b  #0xD0,E_VX(%a2)
b_6:    rts
1:      move.b  #0x40,E_VX(%a2)
        move.b  B_T(%a2),%d0                    | $A92B
        bmi.s   b_up
        bne.s   b_fall
        bsr     b_leap
        bra     b_common
b_up:   addq.b  #2,%d0                          | $A910: rising
        cmp.b   #0xF8,%d0
        bcs.s   b_tvy
        move.b  #8,B_T(%a2)
        bra     b_common
b_fall: move.b  E_Y(%a2),%d1                    | $A8E2: on a block's top line ($D2BF) with a block under him
        add.b   #0xEE,%d1
        and.b   #0x0C,%d1
        cmp.b   #8,%d1
        bne.s   1f
        cmp.b   #0x40,ES3(%a5)
        bcc.s   2f
        cmp.b   #0x40,ES4(%a5)
        bcc.s   2f
1:      cmp.b   #0x78,%d0
        bcc.s   b_tvy
        addq.b  #2,%d0
b_tvy:  move.b  %d0,B_T(%a2)
        and.b   #0xF0,%d0
        move.b  %d0,E_VY(%a2)
        bra.s   b_common
2:      clr.b   B_T(%a2)
        clr.b   E_VY(%a2)
| $A85B: struck by an arrow; else the centurions, Pit, and the move
b_common:
        bsr     b_hit
        beq.s   b_struck
        bsr     b_cent                          | $97F7
        bsr     touch_pit_far                       | $DA41
        lea     BOSS(%a5),%a2
        move.b  E_VY(%a2),%d0                   | $DC12, $DC01
        lea     E_Y(%a2),%a0
        bsr     step_pos_far
        move.b  E_VX(%a2),%d0
        lea     E_X(%a2),%a0
        bsr     step_pos_far
| $A9A6: his picture: the legs change with frame counter bit 5 (bit 4 while he runs), facing as he goes
b_draw:
        moveq   #7,%d0
        and.b   E_FL(%a2),%d0
        moveq   #5,%d1
        cmp.b   #3,%d0
        bne.s   1f
        moveq   #4,%d1
1:      moveq   #0,%d0
        btst    %d1,FC(%a5)
        bne.s   2f
        moveq   #2,%d0
2:      tst.b   E_VX(%a2)
        bmi.s   3f
        addq.w  #1,%d0
3:      move.w  %d0,V_BPIC(%a5)
        move.b  E_Y(%a2),V_BPY(%a5)
        move.b  E_X(%a2),V_BPX(%a5)
        rts
| $A86F, $AB31: 5 for the hammer or a centurion's arrow, strength + 1 for Pit's own
b_struck:
        snd     4,0x04                          | $A877
        moveq   #5,%d0
        tst.w   V_HAM(%a5)
        bne.s   2f
        lea     V_ARR(%a5),%a1
        cmp.l   %a1,%a0
        beq.s   1f
        addq.w  #4,%a1
        cmp.l   %a1,%a0
        bne.s   2f
1:      move.b  V_STR+1(%a5),%d0
        addq.b  #1,%d0
2:      move.b  V_BOSSHP+1(%a5),%d1
        sub.b   %d0,%d1
        bcs.s   3f
        beq.s   3f
        move.b  %d1,V_BOSSHP+1(%a5)
        bra.s   5f
3:      and.b   #0xF0,E_FL(%a2)                 | $AB55: none left
        or.b    #4,E_FL(%a2)
        clr.b   V_BOSSHP+1(%a5)
        move.l  %a0,-(%sp)
        move.b  #0x80,%d0                       | 8000 to score and skill ($E319, $E328)
        bsr     points
        lea     V_SCORE(%a5),%a0
        bsr     add3
        lea     V_SKILL(%a5),%a0
        bsr     add3
        move.l  (%sp)+,%a0
        move.w  #5,V_BDP(%a5)                   | $9A34: his sprites away, the burst's five rounds
        move.w  #-1,V_BPIC(%a5)
        move.l  %a0,-(%sp)
        bsr     bd_clear
        move.l  (%sp)+,%a0
        lea     V_BDD(%a5),%a1
        moveq   #3,%d0
4:      move.l  #0xF8F8F8F8,(%a1)+
        dbra    %d0,4b
        bra.s   6f                              | (that arrow flies on: $9A34 has used the Y register)
5:      move.b  #0xF8,(%a0)                     | the arrow goes; he is thrown 16 lines up
6:      sub.b   #0x10,E_Y(%a2)
        rts
| $D9C8: Z set when an arrow hits him, a0 that one (Pit's, the flames, the hammer; the first two
| centurions' arrows are the NES's slots $40 and $44)
b_hit:
        bsr     hit_arrows_far
        beq.s   9f
        tst.w   V_HAM(%a5)
        bne.s   8f
        lea     V_CARR(%a5),%a0
        bsr     arrow_hit_far
        beq.s   9f
        addq.w  #4,%a0
        bsr     arrow_hit_far
9:      rts
8:      moveq   #1,%d0
        rts
| $A935: back at the right edge he starts again; level with Pit, or at the left, he turns to run
b_walk:
        move.b  E_X(%a2),%d0
        cmp.b   #0xD8,%d0
        bcc.s   4f
        cmp.b   PX(%a5),%d0
        beq.s   3f
        bcc.s   1f
        moveq   #0x20,%d1
        bra.s   2f
1:      cmp.b   #0x20,%d0
        bcs.s   3f
        move.b  #0xD0,%d1
2:      tst.b   FC(%a5)
        bne.s   9f
        move.b  %d1,E_VX(%a2)
9:      rts
3:      addq.b  #1,E_FL(%a2)
        rts
4:      and.b   #0xF8,E_FL(%a2)
        or.b    #1,E_FL(%a2)
        move.b  #0xD0,E_X(%a2)
        move.b  #0x40,B_T(%a2)
        rts
| $A972: on the floor a leap every 128 frames (random bit 6 clear); on a ledge above Pit he steps off, else
| leaps by the random byte every 64 frames
b_leap:
        move.b  E_Y(%a2),%d0
        cmp.b   #0xA0,%d0
        bcc.s   2f
        cmp.b   PY(%a5),%d0
        bcc.s   1f
        move.b  #1,B_T(%a2)
        rts
1:      move.b  FC(%a5),%d0
        add.b   #0xB8,%d0
        and.b   #0x3F,%d0
        bne.s   9f
        moveq   #0x3F,%d0
        and.b   V_RNG+1(%a5),%d0
        add.b   #0xA0,%d0
        move.b  %d0,B_T(%a2)
        rts
2:      moveq   #0x7F,%d0
        and.b   FC(%a5),%d0
        bne.s   9f
        btst    #6,V_RNG+1(%a5)
        bne.s   9f
        move.b  #0x80,B_T(%a2)
9:      rts

| $9A86: the burst: eight pieces fly from where he was, straight ones by r1 (+$03DB a frame), slanting
| ones by r2 (+$02BC), five rounds: each ends when r1 reaches its length ($9BA2) or all pieces are out
b_4:    move.w  V_BDP(%a5),%d0
        bne.s   1f
        addq.b  #1,E_FL(%a2)                    | $A8A9: then the treasure (pose $68)
        clr.b   B_T(%a2)
        move.w  #4,V_BPIC(%a5)
        move.b  E_Y(%a2),V_BPY(%a5)
        move.b  E_X(%a2),V_BPX(%a5)
        rts
1:
bd_step:                                        | (d0 = rounds left, a2 the slot it flies from)
        snd     0,0x20                          | $9A8F: each frame of it
        lea     bd_len-1(%pc),%a0
        move.b  0(%a0,%d0.w),%d6
        add.w   #0x03DB,V_BDR(%a5)
        add.w   #0x02BC,V_BDR+2(%a5)
        lea     V_BDPC(%a5),%a3
        moveq   #7,%d7
2:      move.w  %d7,%d5
        add.w   %d5,%d5
        cmp.b   #0xF8,0(%a3,%d5.w)
        bcc.s   5f
        move.b  E_Y(%a2),%d1                    | $9B06: its line
        move.w  %d7,%d2
        bsr     bd_off
        bcc.s   3f
        move.b  #0xF8,%d1
        bset    %d7,V_BDM(%a5)
3:      move.b  %d1,0(%a3,%d5.w)
        move.b  E_X(%a2),%d1                    | $9B17: its x, a quarter turn on
        move.w  %d7,%d2
        addq.w  #2,%d2
        and.w   #7,%d2
        bsr.s   bd_off
        bcc.s   4f
        move.b  #0xF8,0(%a3,%d5.w)
        bra.s   5f
4:      move.b  %d1,1(%a3,%d5.w)
        bra.s   6f
5:      bset    %d7,V_BDM(%a5)
6:      dbra    %d7,2b
        lea     V_BDPC(%a5),%a0                 | $9B64: as they are shown
        lea     V_BDD(%a5),%a1
        move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        cmp.b   V_BDR(%a5),%d6
        bls.s   7f
        cmp.b   #0xFF,V_BDM(%a5)
        bne.s   9f
7:      subq.w  #1,V_BDP(%a5)
        beq.s   9f                              | (the last round leaves them as they are)
bd_clear:                                       | $9A76
        lea     V_BDR(%a5),%a0
        clr.l   (%a0)+
        clr.w   (%a0)+
        clr.l   (%a0)+
        clr.l   (%a0)+
        clr.l   (%a0)+
        clr.l   (%a0)+
9:      rts
bd_len:         .byte   0xFF,0x40,0x40,0x20,0x20        | $9BA2
bd_kind:        .byte   0,1,2,1,0,1,2,1                 | $9B89: r1, r2, none
bd_sign:        .byte   1,1,0,0,0,0,0,1                 | $9B91: 1 less, 0 more
        .even
| d1 +/- the radius of direction d2; carry set when it leaves the byte
bd_off: moveq   #0,%d4
        move.b  bd_kind(%pc,%d2.w),%d3
        cmp.b   #2,%d3
        beq.s   1f
        move.b  V_BDR(%a5),%d4
        tst.b   %d3
        beq.s   1f
        move.b  V_BDR+2(%a5),%d4
1:      move.b  bd_sign(%pc,%d2.w),%d3
        bne.s   2f
        add.b   %d4,%d1
        rts
2:      sub.b   %d4,%d1
        rts

| $A8B8: the treasure's 256 frames, then the stage's end: the first sacred treasure ($0153), the exit ($CAC8)
b_5:    subq.b  #1,B_T(%a2)
        bne.s   9f
        move.b  #0xF8,E_Y(%a2)
        move.w  #-1,V_BPIC(%a5)
        move.b  #0x80,B_T(%a2)
        addq.b  #1,E_FL(%a2)
        move.b  #1,V_SNAP+21(%a5)
        move.w  #1,V_NEXT(%a5)
9:      rts

| ---- his fireballs ($AA83) --------------------------------------------------------------------------
| Three, with y speeds $A0, $B0 and 0: each leaves his head when the frame counter plus its slot is 0 in
| 256, towards the side he goes; gone at the edges, on a centurion or on Pit, whom it hurts. The NES runs
| them twice a frame, so they fly at twice their speeds.
f_fballs:
        lea     V_LAIR+0x40(%a5),%a2
        lea     V_FBP(%a5),%a3
        move.b  #0xA0,%d6
        move.b  #0xA0,%d5
        bsr.s   f_fball
        lea     V_LAIR+0x48(%a5),%a2
        lea     V_FBP+4(%a5),%a3
        move.b  #0xB0,%d6
        move.b  #0xA8,%d5
        bsr.s   f_fball
        lea     V_LAIR+0x50(%a5),%a2
        lea     V_FBP+8(%a5),%a3
        moveq   #0,%d6
        move.b  #0xB0,%d5
f_fball:
        bsr     b_cent                          | $97F7
        beq     8f
        moveq   #7,%d0
        and.b   E_FL(%a2),%d0
        bne.s   2f
        add.b   FC(%a5),%d5                     | $AAAB
        bne.s   9f
        moveq   #0x0F,%d0
        and.b   BOSS+E_FL(%a5),%d0
        cmp.b   #4,%d0
        bcc.s   9f
        move.b  BOSS+E_Y(%a5),%d0
        subq.b  #4,%d0
        btst    #6,V_RNG+1(%a5)
        bne.s   1f
        subq.b  #8,%d0
1:      move.b  %d0,E_Y(%a2)
        move.b  BOSS+E_X(%a5),E_X(%a2)
        move.b  #0xA0,E_VX(%a2)
        tst.b   BOSS+E_VX(%a5)
        bmi.s   11f
        move.b  #0x50,E_VX(%a2)
11:     move.b  %d6,E_VY(%a2)
        move.b  #9,E_FL(%a2)
        snd     4,0x04                          | $AAE6
9:      rts
2:      cmp.b   #0xF0,E_Y(%a2)                  | $AAEC
        bcc.s   8f
        cmp.b   #0xF8,E_X(%a2)
        bcc.s   8f
        bsr     b_cent
        tst.b   INV(%a5)
        bne.s   3f
        movem.l %a2-%a3,-(%sp)
        fcall   touch_pit_far                   | $DA41 (fcall: out of reach in the sky's test build)
        movem.l (%sp)+,%a2-%a3
        tst.b   INV(%a5)
        bne.s   8f
3:      move.b  E_VY(%a2),%d0                   | $DC12, $DC01
        lea     E_Y(%a2),%a0
        fcall   step_pos_far
        move.b  E_VX(%a2),%d0
        lea     E_X(%a2),%a0
        fcall   step_pos_far
        clr.b   (%a3)                           | $AB10
        move.b  E_Y(%a2),1(%a3)
        move.b  E_X(%a2),2(%a3)
        rts
8:      clr.b   E_FL(%a2)                       | $DF67
        move.b  #0xF8,E_Y(%a2)
        st      (%a3)
        rts

| a room built: nothing of the boss room's
boss_clear:
        lea     V_CARR(%a5),%a0
        move.l  #0xF8000000,(%a0)+
        move.l  #0xF8000000,(%a0)+
        move.l  #0xF8000000,(%a0)+
        move.w  #-1,V_BPIC(%a5)
        clr.w   V_BDP(%a5)
        bsr     bd_clear
        lea     V_CPIC(%a5),%a0
        moveq   #5,%d0
1:      move.l  #-1,(%a0)+
        dbra    %d0,1b
b2_hide:
        move.w  #-1,V_B2HP(%a5)                 | (World 2's boss: nothing shown)
        lea     V_B2P(%a5),%a0
        moveq   #11,%d0
2:      move.w  #0xF800,(%a0)+
        dbra    %d0,2b
        rts

| ---- the pictures (before Pit's: he is in front) ----------------------------------------------------
| The boss: three pictures 16 wide and 24 lines from line y - 15 (slots 26-28), from x - 8 when he faces
| left, x - 24 right; the treasure 16 lines from (y - 8, x - 4). His burst's pieces (slots 21-25, 32-34)
| and the fireballs (29-31): 8 lines from (y + 1, x). The centurions (12-14), their arrows (18-20).
draw_boss:
        cmp.w   #2,V_FNUM(%a5)                  | (Pandora: draw_boss3)
        beq     draw_boss3
        move.w  V_BPIC(%a5),%d4
        bmi     3f
        moveq   #0,%d3
        move.b  V_BPY(%a5),%d3
        moveq   #0,%d2
        move.b  V_BPX(%a5),%d2
        move.l  V_FPIC(%a5),%a0
        cmp.w   #4,%d4
        bne.s   1f
        add.l   V_FTR(%a5),%a0                  | the treasure
        subq.w  #8,%d3
        fcall   nes_row_far
        move.w  %d2,%d0
        subq.w  #4,%d0
        moveq   #16,%d6
        moveq   #26,%d1
        fcall   draw_sprite_far
        bra.s   3f
1:      move.w  %d4,%d0
        mulu    #720,%d0
        add.l   #FORT_BOSS,%d0
        add.l   %d0,%a0
        sub.w   #15,%d3
        fcall   nes_row_far
        subq.w  #8,%d2
        btst    #0,%d4
        beq.s   11f
        sub.w   #16,%d2
11:     moveq   #26,%d5
2:      cmp.w   #256,%d2                        | (a picture off the side: not drawn)
        bcc.s   21f
        move.w  %d2,%d0
        moveq   #24,%d6
        move.w  %d5,%d1
        movem.l %d2-%d3/%d5/%a0,-(%sp)
        fcall   draw_sprite_far
        movem.l (%sp)+,%d2-%d3/%d5/%a0
21:     lea     240(%a0),%a0
        add.w   #16,%d2
        addq.w  #1,%d5
        cmp.w   #29,%d5
        bne.s   2b
3:      move.w  V_FNUM(%a5),%d0                 | (World 2's boss: his head and body, his burst)
        beq.s   30f
        subq.w  #1,%d0
        bne.s   5f
        bsr     draw_boss2
        bra.s   5f
30:     moveq   #7,%d0                          | the burst
        and.b   BOSS+E_FL(%a5),%d0
        cmp.b   #4,%d0
        bne.s   5f
        lea     V_BDD(%a5),%a2
        moveq   #0,%d7
4:      moveq   #21,%d1
        add.w   %d7,%d1
        cmp.w   #5,%d7
        bcs.s   41f
        addq.w  #6,%d1
41:     moveq   #0,%d4
        bsr     db_ball
        addq.w  #2,%a2
        addq.w  #1,%d7
        cmp.w   #8,%d7
        bne.s   4b
5:      lea     V_FBP(%a5),%a2                  | the fireballs: tile $3B, $3A on frames with bit 2 set
        moveq   #0,%d7
6:      tst.b   (%a2)
        bne.s   61f
        moveq   #29,%d1
        add.w   %d7,%d1
        moveq   #0,%d4
        btst    #2,FC(%a5)
        beq.s   60f
        moveq   #80,%d4
60:     addq.w  #1,%a2
        bsr     db_ball
        subq.w  #1,%a2
61:     addq.w  #4,%a2
        addq.w  #1,%d7
        cmp.w   #3,%d7
        bne.s   6b
db_cents:
        lea     V_CPIC(%a5),%a2                 | the centurions
        moveq   #0,%d7
7:      moveq   #0,%d0
        move.b  (%a2),%d0
        bmi.s   72f
        moveq   #0,%d3
        move.b  1(%a2),%d3
        subq.w  #8,%d3
        move.l  V_FPIC(%a5),%a0
        cmp.b   #1,%d0
        bne.s   71f
        add.l   V_FTR(%a5),%a0                  | struck: upside down, a line lower
        lea     160(%a0),%a0
        addq.w  #1,%d3
        bra.s   711f
71:     mulu    #160,%d0
        add.l   %d0,%a0
711:    fcall   nes_row_far
        moveq   #0,%d0
        move.b  2(%a2),%d0
        subq.b  #4,%d0
        moveq   #16,%d6
        moveq   #12,%d1
        add.w   %d7,%d1
        movem.l %d7/%a2,-(%sp)
        fcall   draw_sprite_far
        movem.l (%sp)+,%d7/%a2
72:     addq.w  #4,%a2
        addq.w  #1,%d7
        cmp.w   #3,%d7
        bne.s   7b
        lea     V_CARR(%a5),%a2                 | their arrows (as Pit's)
        moveq   #0,%d7
8:      move.b  1(%a2),%d0
        bpl.s   82f
        and.w   #0x0E,%d0
        moveq   #0,%d1
        cmp.w   #4,%d0
        bne.s   81f
        moveq   #80,%d1
81:     cmp.w   #0x0C,%d0
        bne.s   811f
        move.w  #160,%d1
811:    lea     stage_table(%pc),%a0
        add.l   #arrow_gfx-stage_table,%a0
        add.w   %d1,%a0
        moveq   #0,%d3
        move.b  (%a2),%d3
        addq.w  #1,%d3
        add.w   V_CAM(%a5),%d3                  | (nes_row: out of reach in the sky's test build)
        sub.w   V_DISP(%a5),%d3
        moveq   #0,%d0
        move.b  3(%a2),%d0
        moveq   #8,%d6
        moveq   #18,%d1
        add.w   %d7,%d1
        movem.l %d7/%a2,-(%sp)
        fcall   draw_sprite_far
        movem.l (%sp)+,%d7/%a2
82:     addq.w  #4,%a2
        addq.w  #1,%d7
        cmp.w   #3,%d7
        bne.s   8b
        rts
| a fireball's picture (d4: 0 or 80 into the two) at (a2): y, x; save slot d1; not when y is $F0 or more
db_ball:
        cmp.b   #0xF0,(%a2)
        bcc.s   9f
        moveq   #0,%d3
        move.b  (%a2),%d3
        addq.w  #1,%d3
        fcall   nes_row_far
        move.l  V_FPIC(%a5),%a0
        add.l   V_FBD(%a5),%a0                  | (FORT_FB, or World 2's boss's piece)
        add.w   %d4,%a0
        moveq   #0,%d0
        move.b  1(%a2),%d0
        moveq   #8,%d6
        movem.l %d7/%a2,-(%sp)
        fcall   draw_sprite_far
        movem.l (%sp)+,%d7/%a2
9:      rts

| Pandora: two pictures 16 wide and 32 lines from (y - 7, x - 8) (slots 26, 27) while she is seen, or the
| treasure; the little ones 16 x 16 from (y + 1, x) (28, 29) while she lives; her burst's pieces; then the
| centurions and their arrows
draw_boss3:
        move.w  V_BPIC(%a5),%d4
        bmi     3f
        moveq   #0,%d3
        move.b  V_BPY(%a5),%d3
        moveq   #0,%d2
        move.b  V_BPX(%a5),%d2
        move.l  V_FPIC(%a5),%a0
        cmp.w   #4,%d4
        bne.s   1f
        add.l   V_FTR(%a5),%a0                  | the treasure (16 lines from y - 8, x - 4)
        subq.w  #8,%d3
        fcall   nes_row_far
        move.w  %d2,%d0
        subq.w  #4,%d0
        moveq   #16,%d6
        moveq   #26,%d1
        fcall   draw_sprite_far
        bra.s   3f
1:      move.w  %d4,%d0
        mulu    #640,%d0
        add.l   #FORT3_BOSS,%d0
        add.l   %d0,%a0
        subq.w  #7,%d3
        fcall   nes_row_far
        subq.w  #8,%d2
        moveq   #26,%d5
2:      cmp.w   #256,%d2                        | (a picture off the side: not drawn)
        bcc.s   21f
        move.w  %d2,%d0
        moveq   #32,%d6
        move.w  %d5,%d1
        movem.l %d2-%d3/%d5/%a0,-(%sp)
        fcall   draw_sprite_far
        movem.l (%sp)+,%d2-%d3/%d5/%a0
21:     lea     320(%a0),%a0
        add.w   #16,%d2
        addq.w  #1,%d5
        cmp.w   #28,%d5
        bne.s   2b
3:      moveq   #7,%d0
        and.b   P3+E_FL(%a5),%d0
        cmp.b   #2,%d0
        bne.s   5f
        lea     V_H2(%a5),%a2                   | the little ones
        moveq   #28,%d7
4:      moveq   #7,%d0
        and.b   E_FL(%a2),%d0
        cmp.b   #1,%d0
        bne.s   41f
        moveq   #0,%d3
        move.b  E_Y(%a2),%d3
        addq.w  #1,%d3
        fcall   nes_row_far
        move.l  V_FPIC(%a5),%a0
        add.l   #FORT3_BOSS+1280,%a0
        moveq   #0,%d0
        move.b  E_X(%a2),%d0
        moveq   #16,%d6
        move.w  %d7,%d1
        movem.l %d7/%a2,-(%sp)
        fcall   draw_sprite_far
        movem.l (%sp)+,%d7/%a2
41:     lea     V_LAIR(%a5),%a2
        addq.w  #1,%d7
        cmp.w   #30,%d7
        bne.s   4b
        bra.s   7f
5:      cmp.b   #3,%d0                          | the burst
        bne.s   7f
        lea     V_BDD(%a5),%a2
        moveq   #0,%d7
6:      moveq   #21,%d1
        add.w   %d7,%d1
        cmp.w   #5,%d7
        bcs.s   61f
        addq.w  #6,%d1
61:     moveq   #0,%d4
        bsr     db_ball
        addq.w  #2,%a2
        addq.w  #1,%d7
        cmp.w   #8,%d7
        bne.s   6b
7:      bra     db_cents

| ---- World 2's boss (kind $F, room $2E; bank 5 $B001) ------------------------------------------------
| A head that bounces through the room on a curve and drags twelve pieces of body behind it. Its slot is
| $0750 (V_H2: y, flags, -, x, -, -, timer, way ($0707: 0 left), -, ..., flash ($070C), y's fraction
| ($070D), y speed ($070E/$070F, low first)); the body is twelve places at $07A0 on (V_LAIR + $40: four
| bytes each, y twice, x twice), each the one before it a step later, and $07D4 (V_LAIR + $74) is the slot
| each piece is tried against Pit and the centurions with. Everything moves on even frames only.
| States: 0 placed ($B02B), 1 alive ($B0DC), 2 the burst ($B227), 3 the treasure ($B242).
H2_W    = 7                                     | $0707: the way he goes (0 left)
H2_FL   = 0x0C                                  | $070C: after a hit (its palette writes are left out: no-ops)
B2SEG   = V_LAIR+0x40
B2D4    = V_LAIR+0x74

| ---- World 3's boss, Pandora (kind $F, room $07; bank 5 $B801, $B8A9) -------------------------------
| Slot $07A0 (V_LAIR + $40: y, flags, -, x, x speed, y speed, timer, way, flash). She flies one of eight
| ways ($B899/$B8A1), a pixel on even frames, turning back at the room's sides ($B912, $B869), and takes
| a way at random ($EF) when her timer comes round. She is seen only half the time: her palette ($B983)
| is black while frame counter bit 7 is clear, or after a hit (flash $40) on frames with bit 1 clear.
| Two little ones (slots $0750 and $0760: V_H2, V_LAIR) come from her every 64 frames, 32 apart, and fly
| the same way, a pixel every frame. States: 0 placed ($B8BD), 1 a frame, 2 alive ($B8E0), 3 the burst
| ($BA36), 4 the treasure ($BA85).
P3      = V_LAIR+0x40
P3_T    = 6
P3_W    = 7
P3_FL   = 8

f_boss3:
        lea     P3(%a5),%a2
        moveq   #7,%d0
        and.b   E_FL(%a2),%d0
        beq.s   p3_0
        cmp.b   #2,%d0
        bcs.s   p3_1
        beq.s   p3_2
        cmp.b   #4,%d0
        bcs     p3_3
        beq     p3_4
        rts
p3_0:   move.b  #0x10,E_Y(%a2)                  | $B8BD: at (16, $D0), going down and left
        move.b  #0xD0,E_X(%a2)
        clr.b   P3_T(%a2)
        clr.b   P3_FL(%a2)
        move.b  #0x80,E_FL(%a2)
        move.b  #5,P3_W(%a2)
        bsr     p3_speed
p3_1:   addq.b  #1,E_FL(%a2)                    | $B8DC
        rts

p3_2:   tst.b   P3_FL(%a2)                      | $B8E0
        beq.s   1f
        subq.b  #1,P3_FL(%a2)
1:      addq.b  #1,P3_T(%a2)
        bne.s   2f
        bsr     p3_rnd                          | $B9D0
2:      bsr     p3_turn                         | $B912
        btst    #0,FC(%a5)                      | $B94A: on even frames
        bne.s   3f
        bsr     p3_move
3:      moveq   #0,%d0                          | $B965: the picture (pose by timer bit 4)
        btst    #4,P3_T(%a2)
        beq.s   4f
        moveq   #1,%d0
4:      tst.b   P3_FL(%a2)                      | $B983: seen or not
        beq.s   5f
        subq.b  #1,P3_FL(%a2)
        btst    #1,FC(%a5)
        bne.s   6f
        bra.s   7f
5:      tst.b   FC(%a5)
        bmi.s   6f
7:      moveq   #-1,%d0
6:      move.w  %d0,V_BPIC(%a5)
        move.b  E_Y(%a2),V_BPY(%a5)
        move.b  E_X(%a2),V_BPX(%a5)
        bsr     b_hit                           | $B9B3: an arrow ($D9C8)
        bne.s   8f
        lea     P3(%a5),%a2
        move.b  #0x40,P3_FL(%a2)
        bsr     p3_struck                       | $B9DA
        beq.s   81f
        move.b  #0xF8,(%a0)
81:     snd     3,0x08
8:      lea     P3(%a5),%a2
        bsr.s   p3_cent                         | $B9CA
        lea     V_H2(%a5),%a2                   | $B8FF: the little ones
        bsr.s   p3_little
        lea     V_LAIR(%a5),%a2
p3_little:
        moveq   #7,%d0
        and.b   E_FL(%a2),%d0
        beq.s   p3_l0
        cmp.b   #1,%d0
        bne.s   9f
        addq.b  #1,P3_T(%a2)                    | $BAAD
        bne.s   1f
        bsr     p3_rnd
1:      bsr     p3_turn
        bsr     p3_move                         | ($B950: every frame)
p3_cent:
        move.l  %a2,-(%sp)
        bsr.s   b_cent_long
        move.l  (%sp)+,%a2
        far     touch_pit_far,%a0
        jmp     (%a0)                           | $DA41
9:      rts
b_cent_long:
        far     b_cent,%a0
        jmp     (%a0)
p3_l0:  move.b  FC(%a5),%d0                     | $BA4B: in frames 32 (slot $50) or 0 (slot $60) of 64
        moveq   #0x1F,%d1
        and.b   %d0,%d1
        bne.s   9b
        and.b   #0x20,%d0
        lea     V_H2(%a5),%a1
        cmp.l   %a1,%a2
        bne.s   1f
        eor.b   #0x20,%d0
1:      tst.b   %d0
        bne.s   9b
        clr.b   P3_T(%a2)
        move.b  P3+E_Y(%a5),E_Y(%a2)
        move.b  P3+E_X(%a5),E_X(%a2)
        move.b  #0x81,E_FL(%a2)
p3_rnd: moveq   #7,%d0                          | $B9D0: a way at random
        and.b   V_EF(%a5),%d0
        move.b  %d0,P3_W(%a2)
p3_speed:                                       | $B93C: the way's speeds
        moveq   #0,%d0
        move.b  P3_W(%a2),%d0
        move.b  p3_vy(%pc,%d0.w),E_VY(%a2)
        move.b  p3_vx(%pc,%d0.w),E_VX(%a2)
        rts
p3_vy:  .byte   0xFF,0xFF,0x00,0x01,0x01,0x01,0x00,0xFF         | $B899
p3_vx:  .byte   0x00,0x01,0x01,0x01,0x00,0xFF,0xFF,0xFF         | $B8A1
p3_move:                                        | $B950
        move.b  E_VY(%a2),%d0
        add.b   %d0,E_Y(%a2)
        move.b  E_VX(%a2),%d0
        add.b   %d0,E_X(%a2)
        rts
| $B912: at x $E0 or more, under 8, at line $A0 or more or under 8 the way is turned back ($B869)
p3_turn:
        moveq   #0,%d1
        move.b  E_X(%a2),%d0
        cmp.b   #0xE0,%d0
        bcc.s   1f
        moveq   #8,%d1
        cmp.b   #8,%d0
        bcs.s   1f
        moveq   #16,%d1
        move.b  E_Y(%a2),%d0
        cmp.b   #0xA0,%d0
        bcc.s   1f
        moveq   #24,%d1
        cmp.b   #8,%d0
        bcc.s   9f
1:      add.b   P3_W(%a2),%d1
        move.b  p3_back(%pc,%d1.w),P3_W(%a2)
        bra.s   p3_speed
9:      rts
p3_back:.byte   0,7,6,5,4,5,6,7, 0,1,2,3,4,3,2,1, 0,1,2,1,0,7,6,7, 4,3,2,3,4,5,6,5
        .even

| $B9DA: 5 for the hammer or a centurion's arrow, strength + 1 for Pit's own; Z set at none left: 8000
| points, the burst from where she is (tile $F0, $9A34), the little ones gone ($9A7D; that arrow flies on)
p3_struck:
        moveq   #5,%d0
        tst.w   V_HAM(%a5)
        bne.s   2f
        lea     V_ARR(%a5),%a1
        cmp.l   %a1,%a0
        beq.s   1f
        addq.w  #4,%a1
        cmp.l   %a1,%a0
        bne.s   2f
1:      move.b  V_STR+1(%a5),%d0
        addq.b  #1,%d0
2:      move.b  V_BOSSHP+1(%a5),%d1
        sub.b   %d0,%d1
        bcs.s   3f
        beq.s   3f
        move.b  %d1,V_BOSSHP+1(%a5)
        rts                                     | (Z clear)
3:      clr.b   V_BOSSHP+1(%a5)
        move.b  #0x80,%d0                       | $E319, $E328
        lea     ovlf_start(%pc),%a1
        add.l   #points-ovlf_start,%a1
        jsr     (%a1)
        lea     V_SCORE(%a5),%a0
        lea     ovlf_start(%pc),%a1
        add.l   #add3-ovlf_start,%a1
        jsr     (%a1)
        lea     V_SKILL(%a5),%a0
        lea     ovlf_start(%pc),%a1
        add.l   #add3-ovlf_start,%a1
        jsr     (%a1)
        lea     P3(%a5),%a2
        move.b  #0x80,P3_T(%a2)
        addq.b  #1,E_FL(%a2)
        move.w  #-1,V_BPIC(%a5)                 | ($9A69: her sprites away)
        move.w  #5,V_BDP(%a5)
        bsr     bd_clear
        lea     V_BDD(%a5),%a1
        moveq   #3,%d0
4:      move.l  #0xF8F8F8F8,(%a1)+
        dbra    %d0,4b
        lea     V_H2(%a5),%a0                   | $BA2E: $0750-$076F cleared
        moveq   #7,%d0
5:      clr.l   (%a0)+
        dbra    %d0,5b
        lea     V_LAIR(%a5),%a0
        moveq   #3,%d0
6:      clr.l   (%a0)+
        dbra    %d0,6b
        moveq   #0,%d0                          | (Z set)
        rts

| $BA36: the burst's rounds, then the treasure where she was (pose $68)
p3_3:   move.w  V_BDP(%a5),%d0
        beq.s   1f
        bra     bd_step
1:      clr.b   P3_T(%a2)
        addq.b  #1,E_FL(%a2)
        move.w  #4,V_BPIC(%a5)
        move.b  E_Y(%a2),V_BPY(%a5)
        move.b  E_X(%a2),V_BPX(%a5)
        rts

| $BA85: 256 frames, then the third sacred treasure ($0155) and the exit ($CAC8 with door $29)
p3_4:   subq.b  #1,P3_T(%a2)
        bne.s   9f
        move.b  #0xF8,E_Y(%a2)
        move.w  #-1,V_BPIC(%a5)
        addq.b  #1,E_FL(%a2)
        move.b  #1,V_SNAP+23(%a5)
        move.w  #1,V_NEXT(%a5)
9:      rts

f_boss2:
        lea     V_H2(%a5),%a2
        moveq   #7,%d0
        and.b   E_FL(%a2),%d0
        beq.s   b2_0
        cmp.b   #2,%d0
        bcs     b2_1
        beq     b2_2
        cmp.b   #3,%d0
        beq     b2_3
        rts
b2_0:   bsr.s   b2_place                        | $B02B
        move.b  #0x81,E_FL(%a2)
        move.b  #0x81,B2D4+E_FL(%a5)
        clr.b   H2_FL(%a2)
        lea     B2SEG(%a5),%a0                  | $07A0-$07CF: none
        moveq   #47,%d0
1:      move.b  #0xF8,(%a0)+
        dbra    %d0,1b
        bsr     b2_head
        bra     b2_body
b2_place:                                       | $B054: at the right, going left
        move.b  #0xF0,E_X(%a2)
        move.b  #0xF4,B2SEG+2(%a5)
        clr.b   H2_W(%a2)
b2_bounce:                                      | $B068: at line $A0 with a y speed of -8
        move.b  #0xA0,E_Y(%a2)
        move.b  #0xA4,B2SEG+1(%a5)
        clr.b   0x0D(%a2)
        clr.b   0x0E(%a2)
        move.b  #0xF8,0x0F(%a2)
        rts

b2_1:   btst    #0,FC(%a5)                      | $B0DC: on even frames only
        bne.s   9f
        bsr.s   b2_move                         | $B0F2
        bsr     b2_head                         | $B15D
        bsr     b2_hits                         | $B185
        lea     V_H2(%a5),%a2
        tst.b   H2_FL(%a2)                      | $B270
        beq.s   1f
        subq.b  #1,H2_FL(%a2)
1:      bra     b2_body                         | $B083
9:      rts

| $B0F2: the first piece takes where his neck is; a pixel a step across, turning at x $10 and $E0; the y
| speed grows $40 a step (8.8), and at line $A0 or below he bounces up again
b2_move:
        move.b  E_Y(%a2),%d0
        addq.b  #4,%d0
        move.b  %d0,B2SEG+1(%a5)
        move.b  E_X(%a2),%d0
        tst.b   H2_W(%a2)
        bne.s   1f
        addq.b  #8,%d0
1:      move.b  %d0,B2SEG+2(%a5)
        tst.b   H2_W(%a2)
        bne.s   2f
        subq.b  #1,E_X(%a2)
        cmp.b   #0x10,E_X(%a2)
        bcc.s   3f
        addq.b  #1,H2_W(%a2)
        bra.s   3f
2:      addq.b  #1,E_X(%a2)
        cmp.b   #0xE0,E_X(%a2)
        bcs.s   3f
        subq.b  #1,E_X(%a2)
        subq.b  #1,H2_W(%a2)
3:      moveq   #0,%d0
        move.b  0x0F(%a2),%d0
        lsl.w   #8,%d0
        move.b  0x0E(%a2),%d0
        add.w   #0x40,%d0
        move.b  %d0,0x0E(%a2)
        move.w  %d0,%d1
        lsr.w   #8,%d1
        move.b  %d1,0x0F(%a2)
        moveq   #0,%d1
        move.b  E_Y(%a2),%d1
        lsl.w   #8,%d1
        move.b  0x0D(%a2),%d1
        add.w   %d0,%d1
        move.b  %d1,0x0D(%a2)
        lsr.w   #8,%d1
        move.b  %d1,E_Y(%a2)
        cmp.b   #0xA0,%d1
        bcc     b2_bounce
        rts

| $B15D: the head's picture: the second pose while frame counter bit 4 is clear, the last two going right
b2_head:
        moveq   #0,%d0
        btst    #4,FC(%a5)
        bne.s   1f
        moveq   #1,%d0
1:      tst.b   H2_W(%a2)
        beq.s   2f
        addq.w  #2,%d0
2:      move.w  %d0,V_B2HP(%a5)
        move.b  E_Y(%a2),V_B2HY(%a5)
        move.b  E_X(%a2),V_B2HX(%a5)
        rts

| $B185: an arrow (or the hammer) on the head; then the centurions and Pit
b2_hits:
        bsr     b_hit                           | $D9C8
        bne.s   1f
        move.b  #0xF8,(%a0)
        snd     4,0x02
        lea     V_H2(%a5),%a2
        move.b  #0x20,H2_FL(%a2)
        bsr.s   b2_struck                       | $B1A4
1:      lea     V_H2(%a5),%a2
        bsr     b_cent                          | $97F7
        lea     V_H2(%a5),%a2
        lea     ovlf_start(%pc),%a1
        add.l   #touch_pit-ovlf_start,%a1
        jmp     (%a1)                           | $DA41

| $B1A4: 5 for the hammer or a centurion's arrow, strength + 1 for Pit's own; at none left 8000 points,
| the body away, and the burst from where his head was (slot $A0 = the first piece's place)
b2_struck:
        moveq   #5,%d0
        tst.w   V_HAM(%a5)
        bne.s   2f
        lea     V_ARR(%a5),%a1
        cmp.l   %a1,%a0
        beq.s   1f
        addq.w  #4,%a1
        cmp.l   %a1,%a0
        bne.s   2f
1:      move.b  V_STR+1(%a5),%d0
        addq.b  #1,%d0
2:      move.b  V_BOSSHP+1(%a5),%d1
        sub.b   %d0,%d1
        bcs.s   3f
        beq.s   3f
        move.b  %d1,V_BOSSHP+1(%a5)
        rts
3:      clr.b   V_BOSSHP+1(%a5)
        move.b  #0x80,%d0                       | $E319, $E328
        fcall   points
        lea     V_SCORE(%a5),%a0
        fcall   add3
        lea     V_SKILL(%a5),%a0
        fcall   add3
        lea     V_H2(%a5),%a2
        move.b  #0x80,6(%a2)
        move.b  #0x82,E_FL(%a2)                 | $B01B
        lea     B2SEG(%a5),%a0                  | $B1EA: $07A0-$07DF cleared
        moveq   #15,%d0
4:      clr.l   (%a0)+
        dbra    %d0,4b
        move.b  E_Y(%a2),B2SEG(%a5)             | $B1F7: slot $A0 where he was
        move.b  E_X(%a2),B2SEG+3(%a5)
        move.w  #5,V_BDP(%a5)                   | $9A34: five rounds
        bsr     bd_clear
        lea     V_BDD(%a5),%a1
        moveq   #3,%d0
5:      move.l  #0xF8F8F8F8,(%a1)+
        dbra    %d0,5b
        bra     b2_hide                         | ($9A6D: his sprites away)

| $B083: each piece takes the place of the one before it (from the last), is shown there and tried against
| the centurions and Pit as slot $07D4, whose x (Pit may have pushed it) it keeps
b2_body:
        moveq   #11,%d7
        lea     B2SEG+11*4(%a5),%a3
        lea     V_B2P+11*2(%a5),%a4
1:      lea     B2D4(%a5),%a2
        move.b  2(%a3),%d0
        move.b  %d0,E_X(%a2)
        move.b  %d0,6(%a3)
        move.b  %d0,7(%a3)
        move.b  %d0,1(%a4)
        move.b  1(%a3),%d0
        move.b  %d0,E_Y(%a2)
        move.b  %d0,5(%a3)
        move.b  %d0,4(%a3)
        move.b  %d0,(%a4)
        movem.l %d7/%a3-%a4,-(%sp)
        bsr     b_cent                          | $97F7
        lea     B2D4(%a5),%a2
        lea     ovlf_start(%pc),%a1
        add.l   #touch_pit-ovlf_start,%a1
        jsr     (%a1)                           | $DA41
        movem.l (%sp)+,%d7/%a3-%a4
        move.b  B2D4+E_X(%a5),%d0
        move.b  %d0,7(%a3)
        move.b  %d0,6(%a3)
        subq.w  #4,%a3
        subq.w  #2,%a4
        dbra    %d7,1b
        moveq   #7,%d0                          | (after his end nothing of it is shown)
        and.b   V_H2+E_FL(%a5),%d0
        cmp.b   #1,%d0
        bne     b2_hide
        rts

| $B227: the burst's rounds from slot $A0, then the treasure there (pose $68)
b2_2:   move.w  V_BDP(%a5),%d0
        beq.s   1f
        lea     B2SEG(%a5),%a2
        bra     bd_step
1:      clr.b   6(%a2)
        addq.b  #1,E_FL(%a2)
        move.w  #4,V_BPIC(%a5)
        move.b  B2SEG(%a5),V_BPY(%a5)
        move.b  B2SEG+3(%a5),V_BPX(%a5)
        rts

| $B242: 256 frames, then the second sacred treasure ($0154) and the exit ($CAC8 with door $29)
b2_3:   subq.b  #1,6(%a2)
        bne.s   9f
        move.b  #0xF8,B2SEG(%a5)
        move.w  #-1,V_BPIC(%a5)
        addq.b  #1,E_FL(%a2)
        move.b  #1,V_SNAP+22(%a5)
        move.w  #1,V_NEXT(%a5)
9:      rts

| the head (16 x 16 from y + 1, x; slot 26), the body's pieces (8 x 8 from y + 1, x; slots 21-25, 27-33),
| and in state 2 the burst (as the first boss's)
draw_boss2:
        move.w  V_B2HP(%a5),%d0
        bmi.s   1f
        mulu    #160,%d0
        move.l  V_FPIC(%a5),%a0
        add.l   #FORT2_BOSS,%a0
        add.l   %d0,%a0
        moveq   #0,%d3
        move.b  V_B2HY(%a5),%d3
        addq.w  #1,%d3
        fcall   nes_row_far
        moveq   #0,%d0
        move.b  V_B2HX(%a5),%d0
        moveq   #16,%d6
        moveq   #26,%d1
        fcall   draw_sprite_far
1:      lea     V_B2P(%a5),%a2
        moveq   #0,%d7
2:      moveq   #21,%d1
        add.w   %d7,%d1
        cmp.w   #5,%d7
        bcs.s   3f
        addq.w  #1,%d1
3:      moveq   #0,%d4
        move.l  V_FPIC(%a5),%a0                 | (db_ball's picture is V_FBD: the same piece)
        bsr     db_ball
        addq.w  #2,%a2
        addq.w  #1,%d7
        cmp.w   #12,%d7
        bne.s   2b
        moveq   #7,%d0
        and.b   V_H2+E_FL(%a5),%d0
        cmp.b   #2,%d0
        bne.s   9f
        lea     V_BDD(%a5),%a2                  | the burst's pieces (slots 21-25, 32-34)
        moveq   #0,%d7
4:      moveq   #21,%d1
        add.w   %d7,%d1
        cmp.w   #5,%d7
        bcs.s   5f
        addq.w  #6,%d1
5:      moveq   #0,%d4
        bsr     db_ball
        addq.w  #2,%a2
        addq.w  #1,%d7
        cmp.w   #8,%d7
        bne.s   4b
9:      rts

| (in this file, the overlay's last, so that the boss's calls stay in reach in the test build)
| The next room's picture, made a step a frame while Pit goes out (47 frames; the picture stands still
| meanwhile: fort_show): into buffer 1 (the clean copy, not shown), then into the two of 3, 2 and 0 not
| shown; fort_pdone (fortress.s) copies it into the last when the room is built. About 18 frames.
fort_pre:
        move.w  V_FPRE(%a5),%d7
        bmi     9f
        addq.w  #1,V_FPRE(%a5)
        subq.w  #1,%d7
        bpl.s   1f
        move.w  V_K(%a5),V_FPX(%a5)             | 0: the buffer shown, the blocks
        fcall   fort_unpack
        rts
1:      subq.w  #2,%d7                          | 1, 2: buffer 1's window black, 100 lines a step
        bpl.s   2f
        addq.w  #2,%d7
        bsr     fp_win1
        mulu    #100*LINE,%d7
        add.l   %d7,%a0
        move.w  #100*LINE/16-1,%d0
        moveq   #0,%d1
11:     move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        dbra    %d0,11b
9:      rts
2:      sub.w   #10,%d7                         | 3-12: 20 lines a step
        bpl.s   3f
        add.w   #10,%d7
        mulu    #20,%d7
        move.w  V_DISP(%a5),%d6
        add.w   %d7,%d6
        moveq   #19,%d5
21:     move.w  %d6,%d0
        moveq   #1,%d1
        fcall   render_line_far
        addq.w  #1,%d6
        dbra    %d5,21b
        rts
3:      bne.s   4f                              | 13: the status, its words and its centurion
        lea     V_HUDA(%a5),%a1
        clr.l   (%a1)+
        clr.l   (%a1)+
        clr.l   (%a1)+
        clr.l   (%a1)+
        bsr     fp_win1
        move.l  V_WIN(%a5),-(%sp)
        move.l  %a0,V_WIN(%a5)
        fcall   draw_hud_far
        lea     V_HUDA(%a5),%a1
        clr.l   (%a1)+
        clr.l   (%a1)+
        clr.l   (%a1)+
        clr.l   (%a1)+
        fcall   fort_status1                    | (its words, in buffer 1 only)
        moveq   #14,%d0
        moveq   #39,%d1
        moveq   #46,%d2
        move.w  #199,%d3
        bsr     f_pic16
        move.l  (%sp)+,V_WIN(%a5)
        rts
4:      cmp.w   #4,%d7                          | 14-17: into the two buffers not shown, 100 lines a step
        bne.s   41f
        move.w  #-1,V_FPRE(%a5)
41:     subq.w  #1,%d7
        move.w  %d7,%d6
        lsr.w   #1,%d6
        lea     fp_bufs(%pc),%a0
        move.w  V_FPX(%a5),%d0
        lsl.w   #1,%d0
        add.w   %d0,%a0
        move.b  0(%a0,%d6.w),%d1                | (the n-th of 3, 2, 0 that is not the one shown)
        ext.w   %d1
        move.w  V_DISP(%a5),%d0
        fcall   window_far
        move.l  %a0,%a1
        bsr     fp_win1
        and.w   #1,%d7
        mulu    #100*LINE,%d7
        add.l   %d7,%a0
        add.l   %d7,%a1
        move.w  #100*LINE/16-1,%d0
42:     move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        dbra    %d0,42b
        rts
fp_win1:
        moveq   #1,%d1
        move.w  V_DISP(%a5),%d0
        fcall   window_far
        rts
fp_bufs:                                        | by the buffer shown (0-3): the other two of 3, 2, 0
        .byte   3,2, 0,0, 3,0, 2,0
