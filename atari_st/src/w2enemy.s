| World 2's enemies (bank 2 $9B17 on: the walkers' slots $A597, the second group $9F30, the shot $A327, the
| stage's item $AA07). They are World 1's kinds in new clothes: the same slots, samples, hits and ends
| (enemies.s), but the camera moves sideways, so each loses the camera's step from its x ($9F17) where
| World 1's gain it on their y.
| Done: the snakes (type $10), the pop-up ($18) and its shot, the second group's $20 and $50. Not yet:
| $48, the second group's $28, $38, $40 and platform ($78), the item.

w2_enemies:
        bsr.s   w2_walkers                      | $A597
        bsr     w2_group                        | $9F30
        bra     w2_shot                         | $A327

| $A597: with all four slots free they get the type of the camera's screen ($BCF9 by $04D1), at most four
| times running ($DCD1); else each slot runs.
w2_walkers:
        lea     V_EN(%a5),%a2
        move.b  E_FL(%a2),%d0
        or.b    8+E_FL(%a2),%d0
        or.b    16+E_FL(%a2),%d0
        or.b    24+E_FL(%a2),%d0
        bne.s   5f
        bsr     w2_screen
        move.l  V_WTYPES(%a5),%a0
        move.b  0(%a0,%d0.w),%d0
        lsl.b   #3,%d0
        move.b  %d0,%d1                         | $DCD1
        and.b   #0xF8,%d1
        move.b  V_TYPECNT+1(%a5),%d2
        and.b   #0xF8,%d2
        cmp.b   %d1,%d2
        bne.s   3f
        move.b  V_TYPECNT+1(%a5),%d2
        and.b   #7,%d2
        cmp.b   #3,%d2
        bcc.s   9f                              | four times already
        addq.b  #1,V_TYPECNT+1(%a5)
        bra.s   4f
3:      move.b  %d1,V_TYPECNT+1(%a5)
4:      move.b  %d0,E_FL(%a2)
        move.b  %d0,8+E_FL(%a2)
        move.b  %d0,16+E_FL(%a2)
        move.b  %d0,24+E_FL(%a2)
9:      rts
5:      moveq   #0,%d7                          | $A5E7: each slot
6:      move.w  %d7,%d0
        lsl.w   #3,%d0
        lea     V_EN(%a5),%a2
        add.w   %d0,%a2
        lea     V_ESPR(%a5),%a3
        move.w  %d7,%d0
        lsl.w   #2,%d0
        add.w   %d0,%a3
        move.w  #0xFFFF,(%a3)                   | nothing to draw unless set below
        bsr.s   w2_snake
        addq.w  #1,%d7
        cmp.w   #4,%d7
        bne.s   6b
        bra     w2_popups                       | $A22C

| $A5F8: a snake (type $10). a2 = slot, a3 = its pictures, d7 = slot number (kept)
w2_snake:
        move.b  E_FL(%a2),%d0
        move.b  %d0,%d1
        and.b   #0xF8,%d1
        cmp.b   #0x10,%d1
        bne.s   9f
        move.w  V_SCROLLED(%a5),%d1             | $9F17
        sub.b   %d1,E_X(%a2)
        and.b   #7,%d0
        beq.s   1f
        cmp.b   #1,%d0
        bne     dying_noscroll                  | $DEEA
        bsr     esamples                        | alive: $E08B; gone at the edges ($DF67)
        cmp.b   #0xF8,E_Y(%a2)
        bcc     remove
        cmp.b   #0xFC,E_X(%a2)
        bcc     remove
        bra     walker_live                     | hits, touching Pit, walking, the picture: as World 1's
| $A65B: waiting: it looks at a place that goes down the screen with the frame counter, a column a slot,
| and comes out where a jar ($6F) is under it
1:      move.w  %d7,%d0
        lsl.b   #6,%d0
        add.b   FC(%a5),%d0
        move.b  %d0,%d1
        and.b   #0xF0,%d1
        move.b  %d1,E_Y(%a2)
        lsl.b   #4,%d0
        move.b  %d0,E_X(%a2)
        bsr     esamples
        cmp.b   #0x6F,ES3(%a5)
        bne.s   9f
        move.b  #0x0D,E_TG(%a2)                 | $A5D6
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        addq.b  #4,E_X(%a2)
        addq.b  #1,E_FL(%a2)
9:      rts

| $A22C: the pop-up (type $18) in slots 0 and 2: World 1's (popup.s) with a longer round. It comes up
| beside Pit once in 256 frames, is open to arrows and touch while its timer ($0706) is $80-$BF and spits
| its shot then, and is gone when the timer has run round. It has a hit point ($BE96) and ends as the big
| ones do ($DD9D); gone, it frees the slot after it too ($DD55 clears $0709,x), which is how slots 1 and
| 3, given the type with it, come free again.
w2_popups:
        lea     V_EN(%a5),%a2
        lea     V_ESPR(%a5),%a3
        moveq   #0,%d7
        bsr.s   w2_popup
        lea     V_EN+16(%a5),%a2
        lea     V_ESPR+8(%a5),%a3
        moveq   #1,%d7
w2_popup:
        move.b  E_FL(%a2),%d0
        move.b  %d0,%d1
        and.b   #0xF8,%d1
        cmp.b   #0x18,%d1
        bne     9f
        move.w  #0xFFFF,(%a3)
        move.w  V_SCROLLED(%a5),%d1             | $9F17
        sub.b   %d1,E_X(%a2)
        and.w   #7,%d0
        beq     w2p_wait
        cmp.w   #1,%d0
        bne     dying_noscroll                  | $DD9D
        cmp.b   #0xF8,E_X(%a2)                  | $A29F: $DD40
        bcc     j_gone
        cmp.b   #0xF8,E_Y(%a2)
        bcc     j_gone
        move.b  6(%a2),%d0
        cmp.b   #0x80,%d0
        bcs.s   2f
        cmp.b   #0xC0,%d0
        bcc.s   2f
        bsr     hit_all                         | $D9C8, $DA1F
        bne.s   1f
        move.b  #0xF8,(%a0)                     | $A414: the arrow goes; its one hit point too ($DCE1)
        snd     0,0x80                          | ($9DD0)
        addq.b  #1,E_FL(%a2)                    | $A642
        move.b  #0xFF,E_TG(%a2)
        snd     1,0x08
        bra     score_kill
1:      bsr     touch_pit                       | $DA41
2:      addq.b  #1,6(%a2)                       | $A2BD, $A2CC
        move.b  6(%a2),%d0
        cmp.b   #0xFF,%d0
        beq     j_gone                          | $DD55
        moveq   #11,%d1                         | pose $0A: coming up
        cmp.b   #0x40,%d0
        bcs.s   4f
        cmp.b   #0x80,%d0
        bcs.s   3f
        cmp.b   #0xC0,%d0
        bcc.s   3f
        bsr.s   w2p_shoot                       | $A2F0: open, poses $0C/$0D
        moveq   #13,%d1
3:      btst    #3,FC(%a5)                      | (else poses $0A/$0B)
        bne.s   4f
        addq.b  #1,%d1
4:      move.b  #0xFE,(%a3)
        move.b  %d1,1(%a3)
        move.b  E_X(%a2),%d0
        subq.b  #4,%d0
        move.b  %d0,2(%a3)
9:      rts

| $A2F7: the shot leaves from 16 lines up when its slot is free, the way of Pit
w2p_shoot:
        lea     V_SHOT(%a5),%a0
        move.b  1(%a0),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x70,%d0
        beq.s   9f
        move.b  #0x70,1(%a0)
        move.b  E_Y(%a2),%d0
        sub.b   #0x10,%d0
        move.b  %d0,(%a0)
        move.b  E_X(%a2),%d0
        move.b  %d0,3(%a0)
        move.b  #0x05,2(%a0)
        cmp.b   PX(%a5),%d0
        bcs.s   9f
        move.b  #0x0D,2(%a0)
9:      rts

| $A24D: in its frame of every 256 (slot 0: 0, slot 2: -32) it takes Pit's line and his x plus $20 or -$20
| (the random byte's top bit) and its own offset (0 or $10); it comes up there when Pit is on the ground
| and the ground under it is solid
w2p_wait:
        move.w  %d7,%d1
        lsl.b   #4,%d1                          | $01: 0 or $10
        move.b  %d1,%d0
        add.b   %d0,%d0
        add.b   FC(%a5),%d0
        bne.s   9f
        moveq   #0x20,%d0
        btst    #7,V_RNG+1(%a5)
        beq.s   1f
        move.b  #0xE0,%d0
1:      add.b   %d0,%d1
        move.b  PY(%a5),E_Y(%a2)
        move.b  PX(%a5),%d0
        add.b   %d1,%d0
        move.b  %d0,E_X(%a2)
        tst.b   V_ST+1(%a5)                     | $1E & $C0: Pit in the air or dropping
        bne.s   9f
        bsr     esamples                        | $E0BF
        cmp.b   #0x40,ES3(%a5)
        bcs.s   9f
        cmp.b   #0x40,ES4(%a5)
        bcs.s   9f
        addq.b  #1,E_FL(%a2)
        clr.b   6(%a2)
        lea     stage_table(%pc),%a0            | $9DD6: its hit points, and no flash ($0708,x: the next
        add.l   #w2_hp-stage_table,%a0          | slot's first byte)
        move.b  3(%a0),7(%a2)
        clr.b   8(%a2)
9:      rts

| $A327: the shot (V_SHOT as $07F0: y, flags, direction, x): gone off the edge or in a block; passes
| through Pit, hurting him and pushing him right; 2 pixels a frame
w2_shot:
        lea     V_SHOT(%a5),%a2
        move.w  #0xFFFF,V_SHOTPIC(%a5)
        move.b  1(%a2),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x70,%d0
        bne.s   9f
        cmp.b   #0xF8,(%a2)
        bcc.s   8f
        cmp.b   #0xF8,3(%a2)
        bcc.s   8f
        move.b  (%a2),%d2                       | arrow_block ($E06D): the block at (y + 6, x + 4)
        addq.b  #6,%d2
        move.b  3(%a2),%d3
        addq.b  #4,%d3
        bsr     sample_at
        move.w  V_SCROLLED(%a5),%d1             | $9F17
        sub.b   %d1,3(%a2)
        cmp.b   #0x40,%d0
        bcc.s   8f
        bsr     shot_touch                      | $DA41
        tst.w   V_PITDEAD(%a5)
        bne.s   8f
        moveq   #0x0F,%d0                       | $A364
        and.b   2(%a2),%d0
        cmp.b   #8,%d0
        bcc.s   1f
        addq.b  #2,3(%a2)
        bra.s   2f
1:      subq.b  #2,3(%a2)
2:      move.b  #9,V_SHOTPIC(%a5)               | $A37B: $A9
9:      rts
8:      clr.b   1(%a2)
        move.b  #0xF8,(%a2)
        rts

| $04D1, the screen the types are taken by: $1B (the camera's screen and one) as the frame before left
| it (the NES sets it when it builds a screen or a column, after the frame's objects)
w2_screen:
        move.w  V_CX(%a5),%d0
        sub.w   V_SCROLLED(%a5),%d0
        lsr.w   #8,%d0
        addq.w  #1,%d0
        rts

| $9F30: the second group (V_G2, as $0760-$079F). With all four slots free they get the type of the
| camera's screen ($BC3F by $04D1; 13: none), at most four times running ($DCD5), and wait at (154, 247);
| else each runs by its type.
w2_group:
        lea     V_G2(%a5),%a2
        move.b  E_FL(%a2),%d0
        or.b    16+E_FL(%a2),%d0
        or.b    32+E_FL(%a2),%d0
        or.b    48+E_FL(%a2),%d0
        bne.s   5f
        bsr.s   w2_screen
        move.w  V_WCOLS(%a5),%d1                | (the group's list follows the walkers': screens + 2 each)
        lsr.w   #4,%d1
        addq.w  #2,%d1
        add.w   %d1,%d0
        move.l  V_WTYPES(%a5),%a0
        move.b  0(%a0,%d0.w),%d0
        cmp.b   #13,%d0
        beq.s   9f
        lsl.b   #3,%d0
        cmp.b   #0x50,%d0                       | (for now only the kinds that are done are given: the
        beq.s   0f                              | others would stand waiting for ever)
        cmp.b   #0x20,%d0
        bne.s   9f
0:
        move.b  %d0,%d1                         | $DCD5
        and.b   #0xF8,%d1
        move.b  V_TYPECNT2+1(%a5),%d2
        and.b   #0xF8,%d2
        cmp.b   %d1,%d2
        bne.s   3f
        move.b  V_TYPECNT2+1(%a5),%d2
        and.b   #7,%d2
        cmp.b   #3,%d2
        bcc.s   9f
        addq.b  #1,V_TYPECNT2+1(%a5)
        bra.s   4f
3:      move.b  %d1,V_TYPECNT2+1(%a5)
4:      moveq   #3,%d1
6:      move.b  %d0,E_FL(%a2)
        move.b  #0x9A,E_Y(%a2)
        move.b  #0xF7,E_X(%a2)
        lea     16(%a2),%a2
        dbra    %d1,6b
9:      rts
5:      moveq   #0,%d7
1:      move.w  %d7,%d0
        lsl.w   #4,%d0
        lea     V_G2(%a5),%a2
        add.w   %d0,%a2
        lea     V_G2PIC(%a5),%a3
        move.w  %d7,%d0
        lsl.w   #2,%d0
        add.w   %d0,%a3
        move.w  #0xFFFF,(%a3)
        move.b  E_FL(%a2),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x50,%d0
        bne.s   3f
        bsr.s   w2_hopper
        bra.s   2f
3:      cmp.b   #0x20,%d0
        bne.s   2f
        bsr     w2_rock
2:      addq.w  #1,%d7
        cmp.w   #4,%d7
        bne.s   1b
        rts

| $9FEE: type $50: it comes up from the bottom (y $F0) at x $40, $60, $80 or $A0 when the frame counter
| is its slot's number * 32, rises for 120 frames, slower and slower, and falls again; it never lands.
| Two hit points ($BE96). a2 = it, a3 = its picture, d7 = its number.
w2_hopper:
        bsr     esamples                        | $E0BF
        move.w  V_SCROLLED(%a5),%d1             | $9F17
        sub.b   %d1,E_X(%a2)
        cmp.b   #0xF8,E_X(%a2)                  | $DD40
        bcc     g_gone
        cmp.b   #0xF8,E_Y(%a2)
        bcc     g_gone
        move.b  E_FL(%a2),%d0
        and.w   #7,%d0
        beq     w2h_wait
        cmp.w   #1,%d0
        bne     dying_noscroll                  | $DD9D
        bsr     hit_all                         | $D9C8, $DA1F
        bne.s   2f
w2g_hit:                                        | (the second group's hit: $A414, $A419)
        move.b  #0xF8,(%a0)
        snd     0,0x80                          | $9DD0
        tst.b   G_FL(%a2)                       | $DCE1
        bne.s   9f
        bsr     arrow_power
        sub.b   %d0,G_HP(%a2)
        beq.s   3f
        bcs.s   3f
        move.b  #16,G_FL(%a2)
9:      rts
3:      addq.b  #1,E_FL(%a2)                    | $A642
        move.b  #0xFF,E_TG(%a2)
        snd     1,0x08
        bra     score_kill
2:      bsr     touch_pit                       | $DA41
        bsr.s   w2h_hop                         | $A08A
        move.b  E_VY(%a2),%d0                   | $DC12, $DC01
        lea     E_Y(%a2),%a0
        bsr     step_pos
        move.b  E_VX(%a2),%d0
        lea     E_X(%a2),%a0
        bsr     step_pos
        move.b  #0xFE,(%a3)                     | $A0B2: pose 4
        move.b  #21,1(%a3)
        move.b  E_X(%a2),%d0
        subq.b  #4,%d0
        move.b  %d0,2(%a3)
        tst.b   G_FL(%a2)                       | $DD16
        beq.s   9b
        subq.b  #1,G_FL(%a2)
        rts

| $A08A: its timer ($0706): from $80 up one a frame while rising (the y speed is its top nibble), at $F8
| it turns (timer and both speeds 1), then up to $78 while falling
w2h_hop:
        move.b  6(%a2),%d0
        bmi.s   1f
        bne.s   2f
        move.w  %d7,%d1                         | $A091: resting (it never is: for the record)
        lsl.b   #4,%d1
        add.b   FC(%a5),%d1
        and.b   #0x3F,%d1
        bne.s   9f
        move.b  #0x40,E_VX(%a2)
        move.b  PX(%a5),%d1
        cmp.b   E_X(%a2),%d1
        bcc.s   3f
        move.b  #0xB0,E_VX(%a2)
3:      move.b  #0x80,6(%a2)
9:      rts
1:      addq.b  #1,%d0                          | $A070
        move.b  %d0,6(%a2)
        cmp.b   #0xF8,%d0
        bcc.s   4f
        and.b   #0xF0,%d0
        move.b  %d0,E_VY(%a2)
        rts
4:      move.b  #1,6(%a2)                       | $A083
        move.b  #1,E_VX(%a2)
        move.b  #1,E_VY(%a2)
        rts
2:      cmp.b   #0x78,%d0                       | $A051
        bcc.s   5f
        addq.b  #1,%d0
5:      move.b  %d0,6(%a2)
        and.b   #0xF0,%d0
        move.b  %d0,E_VY(%a2)
        rts

| $A03C, $9FBC: it starts
w2h_wait:
        move.w  %d7,%d0
        lsl.b   #5,%d0
        cmp.b   FC(%a5),%d0
        bne.s   9f
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        move.b  #0x80,6(%a2)
        lea     stage_table(%pc),%a0
        add.l   #w2_hp-stage_table,%a0
        move.b  10(%a0),G_HP(%a2)
        clr.b   G_FL(%a2)
        move.b  #0xF0,E_Y(%a2)
        add.b   #0x40,%d0
        move.b  %d0,E_X(%a2)
        addq.b  #1,E_FL(%a2)
9:      rts

| $A516: type $20, a rock out of the sky: in its frame of every 128 (its slot's number * 16) it starts at
| the top, at x = the random byte's low seven bits + its slot's number * 32, and falls (target $60); two
| hit points. a2 = it, a3 = its picture, d7 = its number.
w2_rock:
        move.w  V_SCROLLED(%a5),%d1             | $9F17
        sub.b   %d1,E_X(%a2)
        cmp.b   #0xF8,E_X(%a2)                  | $DD40
        bcc     g_gone
        cmp.b   #0xF8,E_Y(%a2)
        bcc     g_gone
        move.b  E_FL(%a2),%d0
        and.w   #7,%d0
        beq.s   1f
        cmp.w   #1,%d0
        bne     dying_noscroll                  | $DD9D
        bsr     hit_all                         | $D9C8, $DA1F
        beq     w2g_hit
        bsr     touch_pit                       | $DA41
        move.b  #0x60,E_TG(%a2)                 | $A58B
        bsr     move_obj                        | $DBF8
        move.b  #0xFC,(%a3)                     | $A591: pose $63 of $C4CD
        move.b  #22,1(%a3)
        move.b  E_X(%a2),%d0
        subq.b  #4,%d0
        move.b  %d0,2(%a3)
        tst.b   G_FL(%a2)                       | $DD16
        beq.s   9f
        subq.b  #1,G_FL(%a2)
9:      rts
1:      move.w  %d7,%d1                         | $A533
        lsl.b   #4,%d1
        move.b  %d1,%d0
        add.b   FC(%a5),%d0
        and.b   #0x7F,%d0
        bne.s   9b
        add.b   %d1,%d1
        moveq   #0x7F,%d0
        and.b   V_RNG+1(%a5),%d0
        add.b   %d1,%d0
        move.b  %d0,E_X(%a2)
        clr.b   E_Y(%a2)
        clr.b   E_TG(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        lea     stage_table(%pc),%a0            | $9DD6
        add.l   #w2_hp-stage_table,%a0
        move.b  4(%a0),G_HP(%a2)
        clr.b   G_FL(%a2)
        addq.b  #1,E_FL(%a2)
        rts
