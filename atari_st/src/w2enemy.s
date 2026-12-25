| World 2's enemies are an overlay (OVLW.DAT, pack 26: ovl_load from w2_start): read into ovl_area
| for World 2's stages only. What other parts of the game call stays in the program (at the end).
.ifdef DISKDATA
        .section .text.ovlw,"ax"                | (the play build only: elsewhere in the program as before)
ovlw_start:
.endif
| World 2's enemies (bank 2 $9B17 on: the walkers' slots $A597, the second group $9F30, the shot $A327, the
| stage's item $AA07). They are World 1's kinds in new clothes: the same slots, samples, hits and ends
| (enemies.s), but the camera moves sideways, so each loses the camera's step from its x ($9F17) where
| World 1's gain it on their y.
| Done: the snakes (type $10), the pop-up ($18) and its shot, the second group's $20, $28 and $50.
| Not yet: $48, the second group's $38, $40 and platform ($78), the item.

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
        bsr     w2_tall                         | $A6F1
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
        bsr     hammer_form                     | $A2BA: $DF9A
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
        far     stage_table,%a0                 | $9DD6: its hit points, and no flash ($0708,x: the next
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
        bsr     sample_at_far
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
2:      move.w  #9,V_SHOTPIC(%a5)               | $A37B: $A9; type $48's (flags bit 0): $F5
        btst    #0,1(%a2)
        beq.s   9f
        move.w  #15,V_SHOTPIC(%a5)
9:      rts
8:      clr.b   1(%a2)
        move.b  #0xF8,(%a2)
        rts

| $04D1, the screen the types are taken by: $1B (the camera's screen and one) as the frame before left
| it (the NES sets it when it builds a screen or a column, after the frame's objects)
| $9F30: the second group (V_G2, as $0760-$079F). With all four slots free they get the type of the
| camera's screen ($BC3F by $04D1; 13: none), at most four times running ($DCD5), and wait at (154, 247);
| else each runs by its type.
w2_group:
        bsr     w2_fixed_place                  | $A936
        lea     V_G2(%a5),%a2
        move.b  E_FL(%a2),%d0
        or.b    16+E_FL(%a2),%d0
        or.b    32+E_FL(%a2),%d0
        or.b    48+E_FL(%a2),%d0
        bne.s   5f
        bsr     w2_screen
        move.w  V_WCOLS(%a5),%d1                | (the group's list follows the walkers': screens + 2 each)
        lsr.w   #4,%d1
        addq.w  #2,%d1
        add.w   %d1,%d0
        move.l  V_WTYPES(%a5),%a0
        move.b  0(%a0,%d0.w),%d0
        cmp.b   #13,%d0
        beq.s   9f
        lsl.b   #3,%d0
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
        bne.s   3f
        bsr     w2_rock
        bra.s   2f
3:      cmp.b   #0x28,%d0
        bne.s   3f
        bsr     w2_frog
        bra.s   2f
3:      cmp.b   #0x40,%d0
        bne.s   3f
        bsr     w2_flyer
        bra.s   2f
3:      cmp.b   #0x38,%d0
        bne.s   3f
        bsr     w2_thief
        bra.s   2f
3:      cmp.b   #0x78,%d0
        bne.s   2f
        bsr     w2_plat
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
        bsr     hammer_form                     | $A018: $DF9A
        bsr     w2h_hop                         | $A08A
        move.b  E_VY(%a2),%d0                   | $DC12, $DC01
        lea     E_Y(%a2),%a0
        bsr     step_pos
        move.b  E_VX(%a2),%d0
        lea     E_X(%a2),%a0
        bsr     step_pos
        move.b  #0xFE,(%a3)                     | $A0B2: pose 4
        move.b  #30,1(%a3)
        move.b  E_X(%a2),%d0
        subq.b  #4,%d0
        move.b  %d0,2(%a3)
        tst.b   G_FL(%a2)                       | $DD16
        beq.s   9b
        subq.b  #1,G_FL(%a2)
        rts

| $A08A: its timer ($0706): from $80 up one a frame while rising (the y speed is its top nibble), at $F8
| it turns (timer and both speeds 1), then up to $78 while falling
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
        bsr     hammer_form                     | $A576: $DF9A
        move.b  #0x60,E_TG(%a2)                 | $A58B
        bsr     move_obj                        | $DBF8
        move.b  #0xFC,(%a3)                     | $A591: pose $63 of $C4CD
        move.b  #31,1(%a3)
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

| $A3D7: type $28, a hopper that comes in from the right: it starts at (154, 247) going left with a hop
| when the camera's low byte has its slot's number in bits 5-6; it hops (timer $0706 as type $50's, three
| a frame), lands on a block row with ground under it, rests, and hops at Pit again in its frame of every
| 128. Three hit points. a2 = it, a3 = its picture, d7 = its number.
w2_frog:
        bsr     esamples                        | $E08B
        move.w  V_SCROLLED(%a5),%d1             | $9F17
        sub.b   %d1,E_X(%a2)
        cmp.b   #0xF8,E_X(%a2)                  | $DD40
        bcc     g_gone
        cmp.b   #0xF8,E_Y(%a2)
        bcc     g_gone
        move.b  E_FL(%a2),%d0
        and.w   #7,%d0
        beq     w2f_wait
        cmp.w   #1,%d0
        bne     dying_noscroll                  | $DD9D
        bsr     hit_all                         | $D9C8, $DA1F
        beq     w2g_hit
        bsr     touch_pit                       | $DA41
        bsr     hammer_form                     | $A401: $DF9A
        bsr     w2f_hop                         | $A4BE
        move.b  E_VY(%a2),%d0                   | $DC12, $DC01
        lea     E_Y(%a2),%a0
        bsr     step_pos
        move.b  E_VX(%a2),%d0
        lea     E_X(%a2),%a0
        bsr     step_pos
        moveq   #6,%d0                         | $A4E6: poses $52/$53 of $C4CD; resting, $50/$51 on
        tst.b   6(%a2)                          | frames with bit 3 clear; the odd one going right
        bne.s   1f
        btst    #3,FC(%a5)
        bne.s   1f
        moveq   #4,%d0
1:      tst.b   E_VX(%a2)
        bmi.s   2f
        addq.b  #1,%d0
2:      move.b  #0xFC,(%a3)
        move.b  %d0,1(%a3)
        move.b  E_X(%a2),%d0
        subq.b  #4,%d0
        move.b  %d0,2(%a3)
        tst.b   G_FL(%a2)                       | $DD16
        beq.s   9f
        subq.b  #1,G_FL(%a2)
9:      rts

w2f_hop:
        move.b  6(%a2),%d0
        bmi.s   1f
        bne.s   2f
        move.w  %d7,%d1                         | $A4C5: resting
        lsl.b   #4,%d1
        add.b   FC(%a5),%d1
        and.b   #0x7F,%d1
        bne.s   9f
        move.b  #0x40,E_VX(%a2)
        move.b  PX(%a5),%d1
        cmp.b   E_X(%a2),%d1
        bcc.s   3f
        move.b  #0xB0,E_VX(%a2)
3:      move.b  #0x80,6(%a2)
9:      rts
w2f_rise:
1:      addq.b  #3,%d0                          | $A4A0: rising
        move.b  %d0,6(%a2)
        cmp.b   #0xF8,%d0
        bcc.s   4f
        and.b   #0xF0,%d0
        move.b  %d0,E_VY(%a2)
        rts
4:      move.b  #1,6(%a2)
        clr.b   E_VY(%a2)
        rts
w2f_fall:
2:      moveq   #0,%d1                          | $A464: falling; landed on a block row with ground
        move.b  E_Y(%a2),%d1                    | under it ($D2BF)
        add.w   V_CAM(%a5),%d1
        and.w   #0x0C,%d1
        cmp.w   #8,%d1
        bne.s   5f
        cmp.b   #0x40,ES3(%a5)
        bcc.s   6f
        cmp.b   #0x40,ES4(%a5)
        bcc.s   6f
5:      cmp.b   #0x78,%d0
        bcc.s   7f
        addq.b  #3,%d0
7:      move.b  %d0,6(%a2)
        and.b   #0xF0,%d0
        move.b  %d0,E_VY(%a2)
        rts
6:      clr.b   6(%a2)                          | $A48A
        clr.b   E_VY(%a2)
        tst.b   E_VX(%a2)
        smi     E_VX(%a2)
        rts

| $A425, $A3A4
w2f_wait:
        move.w  %d7,%d0
        lsl.b   #5,%d0
        moveq   #0x60,%d1
        and.b   V_CX+1(%a5),%d1
        cmp.b   %d0,%d1
        bne.s   9f
        move.b  #0x0D,E_TG(%a2)
        clr.b   E_VY(%a2)
        move.b  #0xD0,E_VX(%a2)
        lea     stage_table(%pc),%a0            | $9DD6
        add.l   #w2_hp-stage_table,%a0
        move.b  5(%a0),G_HP(%a2)
        clr.b   G_FL(%a2)
        move.b  #0x9A,E_Y(%a2)
        move.b  #0xF7,E_X(%a2)
        move.b  #0x80,6(%a2)
        addq.b  #1,E_FL(%a2)
9:      rts

| $9E39: type $40, the flyer: in its frame of every 128 (its slot's address) it starts at (160, 240) going
| left and up, flies across between lines $30 and $60 turning at x $B0 and $30, and going right, on every
| fourth stretch of 256 frames, dives when it is over Pit (turning 16 pixels past him). The camera's step
| is not taken off its x while it flies (only at its end, $9E4C). a2 = it, a3 = its picture, d7 = its number.
w2_flyer:
        cmp.b   #0xF8,E_X(%a2)                  | $DD40
        bcc     g_gone
        cmp.b   #0xF8,E_Y(%a2)
        bcc     g_gone
        move.b  E_FL(%a2),%d0
        and.w   #7,%d0
        beq     w2fl_wait
        cmp.w   #3,%d0
        bne.s   1f
        move.w  V_SCROLLED(%a5),%d1             | $9E4C: $9F17, $DD9D
        sub.b   %d1,E_X(%a2)
        bra     dying_noscroll
1:      moveq   #0x30,%d4
        cmp.w   #2,%d0
        beq.s   3f
        moveq   #0x60,%d5                       | $9E52: across
        move.b  E_TG(%a2),%d0
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcc.s   2f
        move.b  #0xB0,%d3
        bsr     steer_right                     | $C76D
        move.b  V_FC(%a5),%d0                   | $9EF5: the dive
        and.b   #3,%d0
        cmp.b   #3,%d0
        bne.s   5f
        move.b  PX(%a5),%d0
        sub.b   E_X(%a2),%d0
        bcc.s   11f
        not.b   %d0
11:     cmp.b   #4,%d0
        bcc.s   5f
        and.b   #0xF8,E_FL(%a2)
        or.b    #2,E_FL(%a2)
        bra.s   5f
2:      moveq   #0x30,%d3                       | $9E9F
        bsr     steer_left                      | $C78D
        bra.s   5f
3:      move.w  #0xF8,%d5                       | $9EB1: the dive
        move.b  E_TG(%a2),%d0
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcc.s   4f
        move.b  PX(%a5),%d3
        add.b   #0x10,%d3
        bsr     steer_right
        bra.s   5f
4:      move.b  PX(%a5),%d3                     | $9ED0
        sub.b   #0x10,%d3
        bsr     steer_left
5:      bsr     hit_all                         | $9E6D: $D9C8, $DA1F
        beq     g_hit3                          | $9E87: state 3 when its hit points are out
        bsr     touch_pit                       | $DA41
        bsr     hammer_form                     | $9E7A: $DF9A
        bsr     move_obj                        | $DBF8
        moveq   #8,%d0                         | $9F23: pose $54, $55 when its x speed is not negative
        tst.b   E_VX(%a2)
        bmi.s   6f
        moveq   #9,%d0
6:      move.b  #0xFC,(%a3)
        move.b  %d0,1(%a3)
        move.b  E_X(%a2),%d0
        subq.b  #4,%d0
        move.b  %d0,2(%a3)
        tst.b   G_FL(%a2)                       | $DD16
        beq.s   9f
        subq.b  #1,G_FL(%a2)
9:      rts
w2fl_wait:                                      | $9EE6
        move.w  %d7,%d0
        lsl.b   #4,%d0
        add.b   #0x60,%d0
        add.b   FC(%a5),%d0
        and.b   #0x7F,%d0
        bne.s   9b
        move.b  #0xA0,E_Y(%a2)                  | $9E0E
        moveq   #0x10,%d0
        and.b   V_RNG+1(%a5),%d0
        add.b   #0xCA,%d0
        move.b  %d0,E_TG(%a2)
        move.b  #0xF0,E_X(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        lea     stage_table(%pc),%a0            | $9DD6
        add.l   #w2_hp-stage_table,%a0
        move.b  8(%a0),G_HP(%a2)
        clr.b   G_FL(%a2)
        addq.b  #1,E_FL(%a2)
        rts


| $A0EC: type $38, the thief: it comes in at the right edge (x $F0, line = the frame counter * 16) when the
| camera's low byte has its slot's number in bits 5-6 and that place is free with ground under it; it hops
| left (type $28's timer; a hop every 32 frames, its length and height by the random byte). Nothing harms
| it: an arrow that hits it is gone. Touching Pit it takes his last weapon away ($A16B: the weapon's state
| gets bit 7, which the weapons' switch shows as lost) and may do so again 127 frames later.
| a2 = it, a3 = its picture, d7 = its number.
w2_thief:
        move.w  V_SCROLLED(%a5),%d1             | $9F17
        sub.b   %d1,E_X(%a2)
        cmp.b   #0xF8,E_X(%a2)                  | $DD40
        bcc     g_gone
        cmp.b   #0xF8,E_Y(%a2)
        bcc     g_gone
        move.b  E_FL(%a2),%d0
        and.w   #7,%d0
        beq     w2t_wait
        cmp.w   #1,%d0
        bne     dying_noscroll                  | $DD9D
        bsr     esamples                        | $E0BF
        bsr     hit_all                         | $D9C8, $DA1F
        bne.s   1f
        move.b  #0xF8,(%a0)                     | $A12D: the arrow goes (a crystal's hit: just no move)
        rts
1:      bsr     heart_taken                     | $D9BE: Pit within 12 lines and 8 pixels
        bne.s   2f
        bsr     w2t_steal
2:      move.b  6(%a2),%d0                      | $A43D
        bmi.s   3f
        bne.s   4f
        move.w  %d7,%d1                         | resting: a hop every 32 frames
        lsl.b   #4,%d1
        add.b   FC(%a5),%d1
        and.b   #0x1F,%d1
        bne.s   5f
        moveq   #0x1F,%d1
        and.b   V_RNG+1(%a5),%d1
        add.b   #0xA0,%d1
        move.b  %d1,E_VX(%a2)
        moveq   #0x3F,%d1
        and.b   V_RNG+1(%a5),%d1
        add.b   #0x80,%d1
        move.b  %d1,6(%a2)
        bra.s   5f
3:      bsr     w2f_rise
        bra.s   5f
4:      bsr     w2f_fall
5:      move.b  E_VY(%a2),%d0                   | $DC12, $DC01
        lea     E_Y(%a2),%a0
        bsr     step_pos
        move.b  E_VX(%a2),%d0
        lea     E_X(%a2),%a0
        bsr     step_pos
        moveq   #0,%d0                         | $A210: poses $64-$67 of $C4CD: +1 not going left, +2 on
        tst.b   E_VX(%a2)                       | frames with bit 4 clear
        bmi.s   6f
        addq.b  #1,%d0
6:      btst    #4,FC(%a5)
        bne.s   7f
        addq.b  #2,%d0
7:      move.b  #0xFC,(%a3)
        move.b  %d0,1(%a3)
        move.b  E_X(%a2),%d0
        subq.b  #4,%d0
        move.b  %d0,2(%a3)
        tst.b   G_FL(%a2)                       | $DD16
        beq.s   9f
        subq.b  #1,G_FL(%a2)
9:      rts

w2t_wait:                                       | $A136
        move.w  %d7,%d0
        lsl.b   #5,%d0
        moveq   #0x60,%d1
        and.b   V_CX+1(%a5),%d1
        cmp.b   %d0,%d1
        bne.s   9f
        move.b  FC(%a5),%d0                     | $A0CC
        lsl.b   #4,%d0
        move.b  %d0,E_Y(%a2)
        move.b  #0xF0,E_X(%a2)
        bsr     esamples
        cmp.b   #0x40,ES3(%a5)
        bcs.s   9f
        cmp.b   #0x40,ES5(%a5)
        bcc.s   9f
        move.b  #0x0D,E_TG(%a2)                 | $A0B7
        move.b  #0xFF,E_VX(%a2)
        clr.b   E_VY(%a2)
        clr.b   6(%a2)
        lea     stage_table(%pc),%a0            | $9DD6
        add.l   #w2_hp-stage_table,%a0
        move.b  7(%a0),G_HP(%a2)
        clr.b   G_FL(%a2)
        subq.b  #8,E_Y(%a2)
        addq.b  #1,E_FL(%a2)
9:      rts

| $A936: the moving platforms' places: each slot of the second group has 8 entries in $BDB3 (stage, screen,
| the camera's low byte); when one matches, the slot becomes a platform at (128, 248) going up, whatever
| was in it. $FF ends a slot's list.
w2_fixed_place:
        far     w2_fixed,%a0
        lea     V_G2(%a5),%a2
        bsr     w2_screen
        move.w  %d0,%d4
        move.b  V_CX+1(%a5),%d5                 | $FE
        move.b  V_STAGE+1(%a5),%d2
        subq.b  #4,%d2
        moveq   #3,%d6
1:      moveq   #7,%d3
        move.l  %a0,%a1
2:      move.b  (%a1),%d0
        cmp.b   #0xFF,%d0
        beq.s   4f
        cmp.b   %d2,%d0
        bne.s   3f
        cmp.b   1(%a1),%d4
        bne.s   3f
        cmp.b   2(%a1),%d5
        bne.s   3f
        move.b  #0x78,E_FL(%a2)
        move.b  #0xC0,E_TG(%a2)
        move.b  #0x80,E_Y(%a2)
        move.b  #0xF8,E_X(%a2)
3:      addq.w  #4,%a1
        dbra    %d3,2b
4:      lea     32(%a0),%a0
        lea     16(%a2),%a2
        dbra    %d6,1b
        rts

| $A9A4: the moving platform (type $78): it goes up and down between lines $40 and $C0 and off with the
| picture at the left (x under 8). Pit stands on it as on World 1's ($E0E3). a2 = it, a3 = its picture.
w2_plat:
        move.w  V_SCROLLED(%a5),%d1             | $9F17
        sub.b   %d1,E_X(%a2)
        cmp.b   #8,E_X(%a2)
        bcs     g_gone                          | $DD55
        clr.b   E_VX(%a2)                       | $A9CC
        move.b  E_TG(%a2),%d0
        and.b   #0xF0,%d0
        cmp.b   #0x80,%d0
        bcc.s   2f
        cmp.b   #0xC0,E_Y(%a2)                  | going down: up again from line $C0
        bcc.s   3f
1:      move.b  #0x30,E_TG(%a2)
        bra.s   4f
2:      cmp.b   #0x40,E_Y(%a2)                  | going up: down again above line $40
        bcs.s   1b
3:      move.b  #0xC0,E_TG(%a2)
4:      bsr     move_obj                        | $DBF8
        move.b  #0xFD,(%a3)                     | drawn by draw_plats ($A9F4: pose $1B)
        rts

| $A6F1: type $48, two pictures high, in the walkers' slot 0 with its head in slot 2 (all four slots get
| the type; the others only hold it). Waiting, it looks at the right edge (x $F7), at a line that goes down
| with the frame counter, and comes in where that place is free with ground under it. It walks towards
| Pit, turning at edges and walls, falls when there is no ground, and once in 128 frames throws a shot
| his way (the pop-up's slot, flags $71). Ten hit points; arrows hit it 8 lines higher and by $D979. A hit
| clears the head's slot ($DDC1: its flags and the slot's after it). It ends as the big ones.
w2_tall:
        lea     V_EN(%a5),%a2
        lea     V_ESPR(%a5),%a3
        moveq   #0,%d7
        move.b  E_FL(%a2),%d0
        move.b  %d0,%d1
        and.b   #0xF8,%d1
        cmp.b   #0x48,%d1
        bne     9f
        move.w  V_SCROLLED(%a5),%d1             | $9F17
        sub.b   %d1,E_X(%a2)
        and.w   #7,%d0
        beq     w2ta_wait
        cmp.w   #1,%d0
        beq.s   1f
        bsr     dying_noscroll                  | $A776: $DD9D, and the head's slot goes
0:      lea     V_EN+16(%a5),%a2
        bra     g_gone
1:      bsr     esamples                        | $E08B
        cmp.b   #0xF8,E_Y(%a2)                  | $AAA7: off the picture: both slots go
        bcc.s   2f
        cmp.b   #0xFC,E_X(%a2)
        bcs.s   3f
2:      bsr     g_gone
        bra.s   0b
3:      subq.b  #8,E_Y(%a2)
        bsr     hit_arrows6                     | $D9F4, $DA1F
        seq     %d1
        addq.b  #8,E_Y(%a2)
        tst.b   %d1
        beq.s   5f
        move.b  #0xF8,(%a0)                     | $A741
        move.l  %a2,-(%sp)                      | $DDC1
        lea     16(%a2),%a2
        bsr     g_gone
        move.l  (%sp)+,%a2
        snd     0,0x80                          | $9DD0
        tst.b   8(%a2)                          | $DCE1 (its flash timer is $0708,x: the next slot's y)
        bne.s   9f
        bsr     arrow_power
        sub.b   %d0,7(%a2)
        beq.s   4f
        bcs.s   4f
        move.b  #16,8(%a2)
9:      rts
4:      addq.b  #1,E_FL(%a2)                    | $A642
        move.b  #0xFF,E_TG(%a2)
        snd     1,0x08
        bra     score_kill
5:      bsr     touch_pit                       | $DA41
        bsr     hammer_form                     | $A72E: $DF9D
        bsr     w2ta_walk                       | $A7C4
        bsr     move_obj                        | $DBF8
        lea     16(%a2),%a0                     | $A812: the head, 16 lines up, a line lower on frames
        move.b  E_Y(%a2),%d0                    | with bit 4 set
        sub.b   #16,%d0
        btst    #4,FC(%a5)
        beq.s   6f
        addq.b  #1,%d0
6:      move.b  %d0,E_Y(%a0)
        move.b  E_X(%a2),E_X(%a0)
        clr.b   E_TG(%a0)
        tst.b   8(%a2)                          | $A785: after a hit it flashes (here: blinks)
        beq.s   7f
        subq.b  #1,8(%a2)
        btst    #1,8(%a2)
        bne.s   8f
7:      moveq   #34,%d0                         | poses $44/$46 by frame counter bit 4, the head $42; +1
        btst    #4,FC(%a5)                      | when its x speed is not negative
        beq.s   6f
        addq.b  #2,%d0
6:      moveq   #32,%d1
        tst.b   E_VX(%a2)
        bmi.s   6f
        addq.b  #1,%d0
        addq.b  #1,%d1
6:      move.b  #0xFC,(%a3)
        move.b  %d0,1(%a3)
        move.b  E_X(%a2),%d0
        subq.b  #4,%d0
        move.b  %d0,2(%a3)
        move.b  #0xFC,8(%a3)
        move.b  %d1,9(%a3)
        move.b  %d0,10(%a3)
8:      lea     V_SHOT(%a5),%a0                 | $A85C: its shot, once in 128 frames
        move.b  1(%a0),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x70,%d0
        beq.s   9f
        move.b  FC(%a5),%d0
        add.b   #0xC0,%d0
        and.b   #0x7F,%d0
        bne.s   9f
        move.b  #0x71,1(%a0)
        move.b  E_Y(%a2),%d0
        sub.b   #0x0E,%d0
        move.b  %d0,(%a0)
        move.b  E_X(%a2),%d0
        move.b  %d0,3(%a0)
        move.b  #0x0D,2(%a0)
        cmp.b   PX(%a5),%d0
        bcc.s   9f
        move.b  #0x04,2(%a0)
9:      rts

w2ta_walk:
        move.b  E_TG(%a2),%d0                   | $A7A5: towards Pit
        and.b   #0xF0,%d0
        move.b  E_X(%a2),%d1
        cmp.b   PX(%a5),%d1
        bcs.s   1f
        or.b    #0x0D,%d0
        bra.s   2f
1:      or.b    #0x02,%d0
2:      move.b  %d0,E_TG(%a2)
        moveq   #0,%d1                          | $D2BF: on a block row with ground under it, else it falls
        move.b  E_Y(%a2),%d1
        add.w   V_CAM(%a5),%d1
        and.w   #0x0C,%d1
        cmp.w   #8,%d1
        bne.s   8f
        cmp.b   #0x40,ES3(%a5)
        bcc.s   3f
        cmp.b   #0x40,ES4(%a5)
        bcs.s   8f
3:      clr.b   E_VY(%a2)
        move.b  E_TG(%a2),%d0
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcc.s   5f
        cmp.b   #0x40,ES3(%a5)                  | going right: back at an edge or a wall
        bcs.s   7f
        cmp.b   #0x40,ES5(%a5)
        bcc.s   7f
6:      move.b  #0x02,E_TG(%a2)
        rts
5:      cmp.b   #0x40,ES4(%a5)
        bcs.s   6b
        cmp.b   #0x40,ES6(%a5)
        bcc.s   6b
7:      move.b  #0x0D,E_TG(%a2)
        rts
8:      move.b  #0x50,E_TG(%a2)
        rts

w2ta_wait:                                      | $A78A
        move.b  FC(%a5),%d0                     | $A6DF
        lsl.b   #4,%d0
        subq.b  #8,%d0
        move.b  %d0,E_Y(%a2)
        move.b  #0xF7,E_X(%a2)
        bsr     esamples
        cmp.b   #0x40,ES5(%a5)
        bcc.s   9f
        cmp.b   #0x40,ES3(%a5)
        bcs.s   9f
        move.b  #0x0D,E_TG(%a2)                 | $A6D7
        lea     stage_table(%pc),%a0            | $9DD6
        add.l   #w2_hp-stage_table,%a0
        move.b  9(%a0),7(%a2)
        clr.b   8(%a2)
        addq.b  #1,E_FL(%a2)
9:      rts

| Kept in the program: w2_screen (item.s), w2h_hop (the sky's enemies), w2t_steal (World 3's thief).
        .text
w2_screen:
        move.w  V_CX(%a5),%d0
        sub.w   V_SCROLLED(%a5),%d0
        lsr.w   #8,%d0
        addq.w  #1,%d0
        rts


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


w2t_steal:                                      | $A16B
        tst.b   G_FL(%a2)
        bne.s   9f
        move.b  #0x7F,G_FL(%a2)
        snd     1,0x20
        moveq   #2,%d1
        lea     V_WKIND(%a5),%a0
1:      move.b  0(%a0,%d1.w),%d0
        move.b  %d0,%d2
        and.b   #0xF0,%d2
        bne.s   2f
        and.w   #0x0F,%d0
        bne.s   3f
2:      dbra    %d1,1b
9:      rts
3:      lea     V_WEAP(%a5),%a0
        and.b   #0x0F,-1(%a0,%d0.w)
        or.b    #0x80,-1(%a0,%d0.w)
        rts


