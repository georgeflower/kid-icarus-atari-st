| The sky world's two enemy groups, the $07F0 shot and its boss.  The NES runs the groups in
| bank 3 at $A79B/$A1FD, then the shot at $A637; the boss starts at screen 14, column $FC.

        .macro  sky_call sym
        bsr     \sym\()_far
        .endm
        .macro  sky_tail sym
        bra     \sym\()_far
        .endm

sky_enemies:
        tst.b   V_SKYEND(%a5)
        bne.s   9f
        move.w  V_SKYSC(%a5),%d0
        move.w  V_CX(%a5),%d1
        lsr.w   #8,%d1
        add.w   %d1,%d0
        cmp.w   #14,%d0
        bcs.s   1f
        cmp.b   #0xFC,V_CX+1(%a5)
        bcs.s   2f
        bra     sky_boss
1:      bsr     sky_first
        bsr     sky_second
2:      bsr     sky_projectile
9:      rts

| The NES keeps $04D1 at screen 12 while recycling the sky's map.
sky_screen:
        move.w  V_SKYSC(%a5),%d0
        move.w  V_CX(%a5),%d1
        lsr.w   #8,%d1
        add.w   %d1,%d0
        addq.w  #1,%d0
        cmp.w   #12,%d0
        bls.s   1f
        moveq   #12,%d0
1:      rts

| $A79B: all four walker slots receive the screen's type, at most four times in succession.
sky_first:
        lea     V_EN(%a5),%a0
        move.b  E_FL(%a0),%d0
        or.b    8+E_FL(%a0),%d0
        or.b    16+E_FL(%a0),%d0
        or.b    24+E_FL(%a0),%d0
        bne.s   2f
        bsr.s   sky_screen
        move.l  V_WTYPES(%a5),%a0
        moveq   #0,%d1
        move.b  0(%a0,%d0.w),%d1
        lsl.b   #3,%d1
        move.b  %d1,%d2
        and.b   #0xF8,%d2
        move.b  V_TYPECNT+1(%a5),%d3
        and.b   #0xF8,%d3
        cmp.b   %d2,%d3
        bne.s   1f
        move.b  V_TYPECNT+1(%a5),%d3
        and.b   #7,%d3
        cmp.b   #3,%d3
        bcc.s   9f
        addq.b  #1,V_TYPECNT+1(%a5)
        bra.s   3f
1:      move.b  %d2,V_TYPECNT+1(%a5)
3:      lea     V_EN(%a5),%a0
        moveq   #3,%d3
4:      move.b  %d1,E_FL(%a0)
        lea     8(%a0),%a0
        dbra    %d3,4b
        rts
2:      moveq   #0,%d7
        move.b  E_FL(%a0),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x48,%d0
        beq.s   sky48_group
1:      move.w  %d7,%d0
        lsl.w   #3,%d0
        lea     V_EN(%a5),%a2
        add.w   %d0,%a2
        lea     V_ESPR(%a5),%a3
        move.w  %d7,%d0
        lsl.w   #2,%d0
        add.w   %d0,%a3
        move.w  #0xFFFF,(%a3)
        move.b  E_FL(%a2),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x48,%d0
        bne.s   3f
        bsr     sky48
3:      addq.w  #1,%d7
        cmp.w   #4,%d7
        bne.s   1b
9:      rts

sky48_group:
        move.w  #0xFFFF,V_ESPR(%a5)
        move.w  #0xFFFF,V_ESPR+4(%a5)
        move.w  #0xFFFF,V_ESPR+8(%a5)
        move.w  #0xFFFF,V_ESPR+12(%a5)
        lea     V_EN(%a5),%a2
        lea     V_ESPR(%a5),%a3
        bsr     sky48
        lea     V_EN+8(%a5),%a2
        lea     V_ESPR+4(%a5),%a3
        bsr     sky48_aux1
        lea     V_EN+16(%a5),%a2
        lea     V_ESPR+8(%a5),%a3
        bsr     sky48_aux2
        clr.b   V_EN+25(%a5)
        move.w  #0xFFFF,V_ESPR+12(%a5)
        rts

| The type-$48 slots enter at the top and move across the screen.  Their additional object slots are
| advanced by the second and third handlers in the NES routine; all share the same collision helpers here.
sky48:
        move.b  E_FL(%a2),%d0
        and.w   #7,%d0
        beq.s   sky48_wait
        cmp.w   #1,%d0
        beq.s   sky48_live
        cmp.w   #2,%d0
        beq.w   sky48_fall
        cmp.w   #3,%d0
        beq.w   sky48_final
        sky_tail dying
sky48_wait:
        move.b  FC(%a5),%d0
        lsl.b   #4,%d0
        subq.b  #8,%d0
        move.b  %d0,E_Y(%a2)
        move.b  #0xE8,E_X(%a2)
        sky_call esamples
        cmp.b   #0x40,ES5(%a5)
        bcc.s   1f
        cmp.b   #0x40,ES3(%a5)
        bcs.s   1f
        move.b  #0x0D,E_TG(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        addq.b  #1,E_FL(%a2)
        addq.b  #1,V_EN+9(%a5)
        addq.b  #1,V_EN+17(%a5)
1:      rts
sky48_live:
        sky_call esamples
        move.w  V_SCROLLED(%a5),%d0
        add.b   %d0,E_Y(%a2)
        move.w  V_SCROLLED(%a5),%d0
        sub.b   %d0,E_X(%a2)
        cmp.b   #0xF8,E_Y(%a2)
        bcc.w   sky48_remove
        cmp.b   #0xF8,E_X(%a2)
        bcc.w   sky48_remove
        sky_call hit_all
        bne.s   1f
        move.b  #0xF8,(%a0)
        and.b   #0xF8,E_FL(%a2)
        or.b    #2,E_FL(%a2)
        addq.b  #1,V_EN+9(%a5)
        addq.b  #1,V_EN+17(%a5)
        move.b  #0xFF,E_TG(%a2)
        snd     1,0x08
        addq.b  #1,V_SKYKILL(%a5)
        cmp.b   #0xF0,V_SKYKILL(%a5)
        bls.s   9f
        move.b  #0xF0,V_SKYKILL(%a5)
9:      sky_tail score_kill
1:      sky_call touch_pit
        move.b  FC(%a5),%d0
        and.b   #0x7F,%d0
        bne.s   2f
        move.b  E_X(%a2),%d0
        cmp.b   V_PX+1(%a5),%d0
        bcs.s   1f
        move.b  #0x02,E_TG(%a2)
        bra.s   2f
1:      move.b  #0x0D,E_TG(%a2)
2:      sky_call hammer_form
        sky_call move_obj
        move.b  FC(%a5),%d0
        and.b   #3,%d0
        add.b   #0x90,%d0
        move.b  %d0,1(%a3)
        move.b  E_X(%a2),%d0
        subq.b  #8,%d0
        move.b  %d0,2(%a3)
        move.b  #0xFE,(%a3)
        rts
sky48_remove:
        clr.b   V_EN+1(%a5)
        clr.b   V_EN+9(%a5)
        clr.b   V_EN+17(%a5)
        move.b  #0xF8,V_EN(%a5)
        move.b  #0xF8,V_EN+8(%a5)
        move.b  #0xF8,V_EN+16(%a5)
        rts
sky48_fall:
        sky_call touch_pit
        cmp.b   #0x18,E_Y(%a2)
        bcs.s   1f
        subq.b  #2,E_Y(%a2)
        bra.s   2f
1:      and.b   #0xF8,E_FL(%a2)
        or.b    #3,E_FL(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        move.b  #0x40,E_TG(%a2)
2:      moveq   #SKY_PIC_90,%d0
        move.b  FC(%a5),%d1
        and.w   #3,%d1
        add.w   %d1,%d0
        move.b  E_X(%a2),%d1
        subq.b  #8,%d1
        move.b  %d1,2(%a3)
        move.b  #0xFE,(%a3)
        rts
sky48_final:
        sky_call hit_all
        bne.s   1f
        and.b   #0xF8,E_FL(%a2)
        or.b    #4,E_FL(%a2)
        move.b  #0xFF,E_TG(%a2)
        sky_tail score_kill
1:      sky_call touch_pit
        sky_call move_obj
        moveq   #SKY_PIC_90,%d0
        move.b  FC(%a5),%d1
        and.w   #3,%d1
        add.w   %d1,%d0
        move.b  E_X(%a2),%d1
        subq.b  #8,%d1
        move.b  %d1,2(%a3)
        move.b  #0xFE,(%a3)
        rts

sky48_aux1:
        move.w  V_SCROLLED(%a5),%d0             | $A1CF
        sub.b   %d0,E_X(%a2)
        move.b  E_FL(%a2),%d0
        and.w   #7,%d0
        beq.s   sky48_aux_wait
        cmp.w   #1,%d0
        beq.s   sky48_aux_follow1
        cmp.w   #2,%d0
        beq.w   sky48_aux_rise1
        cmp.w   #3,%d0
        beq.w   sky48_aux_live1
        sky_tail dying_noscroll
sky48_aux2:
        move.w  V_SCROLLED(%a5),%d0             | $A1CF
        sub.b   %d0,E_X(%a2)
        move.b  E_FL(%a2),%d0
        and.w   #7,%d0
        beq.s   sky48_aux_wait
        cmp.w   #1,%d0
        beq.w   sky48_aux_follow2
        cmp.w   #2,%d0
        beq.w   sky48_aux_rise2
        cmp.w   #3,%d0
        beq.w   sky48_aux_live2
        sky_tail dying_noscroll
sky48_aux_wait:
        move.b  #0xF8,E_Y(%a2)
        rts
sky48_aux_follow1:
        move.b  V_EN(%a5),%d0
        subq.b  #8,%d0
        move.b  %d0,E_Y(%a2)
        move.b  V_EN+3(%a5),E_X(%a2)
        bra.w   sky48_aux_draw
sky48_aux_follow2:
        move.b  V_EN(%a5),%d0
        sub.b   #16,%d0
        move.b  %d0,E_Y(%a2)
        move.b  V_EN+3(%a5),E_X(%a2)
        bra.w   sky48_aux_draw
sky48_aux_rise1:
        sky_call touch_pit
        cmp.b   #0x18,E_Y(%a2)
        bcs.s   1f
        addq.b  #1,E_X(%a2)
        subq.b  #2,E_Y(%a2)
        bra.s   sky48_aux_draw
1:      and.b   #0xF8,E_FL(%a2)
        or.b    #3,E_FL(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        clr.b   E_TG(%a2)
        rts
sky48_aux_rise2:
        sky_call touch_pit
        cmp.b   #0x18,E_Y(%a2)
        bcs.s   1f
        subq.b  #1,E_X(%a2)
        subq.b  #2,E_Y(%a2)
        bra.s   sky48_aux_draw
1:      and.b   #0xF8,E_FL(%a2)
        or.b    #3,E_FL(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        clr.b   E_TG(%a2)
        rts
sky48_aux_live1:
sky48_aux_live2:
        sky_call hit_all
        bne.s   1f
        move.b  #0xF8,(%a0)
        and.b   #0xF8,E_FL(%a2)
        or.b    #4,E_FL(%a2)
        move.b  #0xFF,E_TG(%a2)
        sky_tail score_kill
1:      sky_call touch_pit
        sky_call move_obj
sky48_aux_draw:
        moveq   #SKY_PIC_90,%d0
        move.b  FC(%a5),%d1
        and.w   #3,%d1
        add.w   %d1,%d0
        move.b  E_X(%a2),%d1
        subq.b  #8,%d1
        move.b  %d1,2(%a3)
        move.b  #0xFE,(%a3)
        rts

| $A1FD: assign the screen's type to the four 16-byte slots, then run each slot.
sky_second:
        lea     V_G2(%a5),%a0
        move.b  E_FL(%a0),%d0
        or.b    16+E_FL(%a0),%d0
        or.b    32+E_FL(%a0),%d0
        or.b    48+E_FL(%a0),%d0
        bne.s   2f
        bsr     sky_screen
        move.l  V_STYPE2(%a5),%a0
        moveq   #0,%d1
        move.b  0(%a0,%d0.w),%d1
        cmp.b   #13,%d1
        beq.w   9f
        lsl.b   #3,%d1
        move.b  %d1,%d2
        and.b   #0xF8,%d2
        move.b  V_TYPECNT2+1(%a5),%d3
        and.b   #0xF8,%d3
        cmp.b   %d2,%d3
        bne.s   1f
        move.b  V_TYPECNT2+1(%a5),%d3
        and.b   #7,%d3
        cmp.b   #3,%d3
        bcc.w   9f
        addq.b  #1,V_TYPECNT2+1(%a5)
        bra.s   3f
1:      move.b  %d2,V_TYPECNT2+1(%a5)
3:      lea     V_G2(%a5),%a0
        moveq   #3,%d3
4:      move.b  %d1,E_FL(%a0)
        move.b  #0x9A,E_Y(%a0)
        move.b  #0xF7,E_X(%a0)
        lea     16(%a0),%a0
        dbra    %d3,4b
        move.b  PY(%a5),%d0
        sub.b   #0x18,%d0
        move.b  %d0,V_SKYTOP(%a5)
        add.b   #0x30,%d0
        move.b  %d0,V_SKYBOT(%a5)
        rts
2:      moveq   #0,%d7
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
        cmp.b   #0x20,%d0
        beq.s   3f
        cmp.b   #0x30,%d0
        beq.s   3f
        cmp.b   #0x38,%d0
        beq.s   3f
        cmp.b   #0x40,%d0
        beq.s   3f
        cmp.b   #0x50,%d0
        beq.s   3f
        bra.s   4f
3:      bsr     sky_g2_object
4:      addq.w  #1,%d7
        cmp.w   #4,%d7
        bne.s   1b
9:      rts

sky_g2_object:
        sky_call esamples
        move.w  V_SCROLLED(%a5),%d0
        sub.b   %d0,E_X(%a2)
        move.b  E_FL(%a2),%d0
        and.w   #7,%d0
        beq     sky_g2_wait
        cmp.w   #3,%d0
        bcc     sky_dying_noscroll
        cmp.b   #0xF8,E_X(%a2)
        bcc     sky_gone
        cmp.b   #0xF8,E_Y(%a2)
        bcc     sky_gone
        sky_call hit_all
        bne.s   1f
        move.b  #0xF8,(%a0)
        tst.b   G_FL(%a2)
        bne.s   9f
        sky_call arrow_power
        sub.b   %d0,G_HP(%a2)
        bhi.s   2f
        and.b   #0xF8,E_FL(%a2)
        or.b    #3,E_FL(%a2)
        move.b  #0xFF,E_TG(%a2)
        snd     1,0x08
        addq.b  #1,V_SKYKILL(%a5)
        cmp.b   #0xF0,V_SKYKILL(%a5)
        bls.s   9f
        move.b  #0xF0,V_SKYKILL(%a5)
9:      sky_tail score_kill
2:      move.b  #16,G_FL(%a2)
        rts
1:      sky_call touch_pit
sky_call hammer_form
        bsr     sky_g2_ai
        sky_call move_obj
        move.b  FC(%a5),%d0
        lsr.b   #3,%d0
        and.b   #1,%d0
        move.b  %d0,1(%a3)
        move.b  E_X(%a2),%d0
        subq.b  #8,%d0
        move.b  %d0,2(%a3)
        move.b  #0xFE,(%a3)
        tst.b   G_FL(%a2)
        beq.s   9f
        subq.b  #1,G_FL(%a2)
9:      rts

sky_g2_wait:
        move.b  E_FL(%a2),%d1
        and.b   #0xF8,%d1
        cmp.b   #0x20,%d1
        beq.w   sky_rock_wait
        cmp.b   #0x30,%d1
        beq.w   sky_g2_type30_wait
        cmp.b   #0x40,%d1
        beq.w   sky_g2_fly_wait
        cmp.b   #0x38,%d1
        beq.w   sky_g2_thief_wait
        cmp.b   #0x50,%d1
        beq.w   sky_g2_hopper_wait
        move.w  %d7,%d0
        lsl.w   #4,%d0
        add.w   #0x60,%d0
        add.b   FC(%a5),%d0
        and.b   #0x7F,%d0
        bne.s   9f
        move.b  E_FL(%a2),%d0
        and.b   #0xF8,%d0
        moveq   #0,%d1
        move.b  %d0,%d1
        lsr.b   #3,%d1
        move.l  V_ETAB(%a5),%a0
        move.b  32(%a0,%d1.w),G_HP(%a2)
        clr.b   G_FL(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        cmp.b   #0x20,%d0
        beq.s   1f
        cmp.b   #0x50,%d0
        beq.s   2f
        move.b  #0x08,E_Y(%a2)
        move.b  #0x80,E_X(%a2)
        move.b  #0x44,E_TG(%a2)
        bra.s   3f
1:      move.b  V_RNG+1(%a5),%d1
        and.b   #0x7F,%d1
        add.b   %d1,E_X(%a2)
        clr.b   E_Y(%a2)
        move.b  #0x60,E_TG(%a2)
        bra.s   3f
2:      move.b  #0xF0,E_Y(%a2)
        move.w  %d7,%d1
        lsl.b   #6,%d1
        add.b   #0x40,%d1
        move.b  %d1,E_X(%a2)
        move.b  #0x80,6(%a2)
3:      addq.b  #1,E_FL(%a2)
9:      rts

| $A1A6/$A08B: types $30 and $40 enter from the right at Pit's height.
sky_g2_fly_wait:
        move.w  %d7,%d0
        lsl.w   #4,%d0
        add.w   #0x60,%d0
        add.b   FC(%a5),%d0
        and.b   #0x7F,%d0
        bne.s   9f
        move.b  V_SKYTOP(%a5),%d0
        add.b   #0x18,%d0
        move.b  %d0,E_Y(%a2)
        move.b  #0xF7,E_X(%a2)
        move.b  #0x5A,E_TG(%a2)
        move.b  #0xA0,E_VX(%a2)
        move.b  #0x40,E_VY(%a2)
        moveq   #0,%d0
        move.b  E_FL(%a2),%d0
        and.w   #0xF8,%d0
        lsr.w   #3,%d0
        move.l  V_ETAB(%a5),%a0
        move.b  32(%a0,%d0.w),G_HP(%a2)
        clr.b   G_FL(%a2)
        addq.b  #1,E_FL(%a2)
9:      rts

| Type $30 uses the slot's fixed entry height and comes in at x=8.
sky_g2_type30_wait:
        move.w  %d7,%d0
        lsl.w   #4,%d0
        add.w   #0x60,%d0
        add.b   FC(%a5),%d0
        and.b   #0x7F,%d0
        bne.s   9f
        lea     sky_g2_y(%pc),%a0
        move.b  0(%a0,%d7.w),E_Y(%a2)
        move.b  #8,E_X(%a2)
        move.b  #6,E_TG(%a2)
        move.b  #0x40,E_VX(%a2)
        clr.b   E_VY(%a2)
        moveq   #0,%d0
        move.b  E_FL(%a2),%d0
        and.w   #0xF8,%d0
        lsr.w   #3,%d0
        move.l  V_ETAB(%a5),%a0
        move.b  32(%a0,%d0.w),G_HP(%a2)
        clr.b   G_FL(%a2)
        addq.b  #1,E_FL(%a2)
9:      rts
        .even
sky_g2_y:
        .byte   0x30,0x60,0x90,0xC0
        .even

| $A3E8: type $38 enters when its slot's two-frame phase meets the camera.
sky_g2_thief_wait:
        move.w  %d7,%d0
        lsl.w   #5,%d0
        add.w   #0x20,%d0
        cmp.b   V_CX+1(%a5),%d0
        bne.s   9f
        move.b  #0x80,E_Y(%a2)
        move.b  #0xF0,E_X(%a2)
        move.b  #0xB0,E_TG(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        moveq   #0,%d0
        move.b  E_FL(%a2),%d0
        and.w   #0xF8,%d0
        lsr.w   #3,%d0
        move.l  V_ETAB(%a5),%a0
        move.b  32(%a0,%d0.w),G_HP(%a2)
        clr.b   G_FL(%a2)
        addq.b  #1,E_FL(%a2)
9:      rts

| $A39C/$A2B4: type $50 drops from the bottom once per slot phase.
sky_g2_hopper_wait:
        move.w  %d7,%d0
        lsl.w   #5,%d0
        cmp.b   FC(%a5),%d0
        bne.s   9f
        moveq   #0,%d0
        move.b  E_FL(%a2),%d0
        and.w   #0xF8,%d0
        lsr.w   #3,%d0
        move.l  V_ETAB(%a5),%a0
        move.b  32(%a0,%d0.w),G_HP(%a2)
        clr.b   G_FL(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        move.b  #0x80,6(%a2)
        move.b  #0xF0,E_Y(%a2)
        move.w  %d7,%d0
        lsl.w   #5,%d0
        add.w   #0x40,%d0
        move.b  %d0,E_X(%a2)
        clr.b   E_VX(%a2)
        addq.b  #1,E_FL(%a2)
9:      rts

| $A6E0: type $20 rocks sit at line $30; their launch phase is one of four 16-frame offsets.
sky_rock_wait:
move.b  #0x30,E_Y(%a2)
move.w  %d7,%d0
lsl.w   #4,%d0
and.w   #0x30,%d0
move.b  FC(%a5),%d1
and.b   #0x3F,%d1
cmp.b   %d1,%d0
beq.s   1f
rts
1:
move.b  V_CX+1(%a5),%d1
not.b   %d1
add.b   #0xD8,%d1
move.b  %d1,E_X(%a2)
move.b  #0x06,E_TG(%a2)
clr.b   E_VX(%a2)
clr.b   E_VY(%a2)
clr.b   G_FL(%a2)
move.l  V_ETAB(%a5),%a0
move.b  36(%a0),G_HP(%a2)
addq.b  #1,E_FL(%a2)
rts

| Enemy movement differs by kind. Types $30/$40 steer around Pit, type $20 falls, and type $50 hops.
sky_g2_ai:
        move.b  E_FL(%a2),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x50,%d0
        beq.w   sky_g2_hop_ai
        cmp.b   #0x30,%d0
        beq.w   sky_g2_fly_ai
        cmp.b   #0x40,%d0
        beq.w   sky_g2_fly_ai
        cmp.b   #0x20,%d0
        beq.w   sky_rock_ai
        cmp.b   #0x38,%d0
        beq.w   sky_g2_thief_ai
        move.b  #0x60,E_TG(%a2)
        move.b  PX(%a5),%d0
        cmp.b   E_X(%a2),%d0
        bcc.s   9f
        move.b  #0x6F,E_TG(%a2)
9:      rts
sky_rock_ai:
        lea     V_G2(%a5),%a0
        moveq   #3,%d1
sky_rock_check_slot:
        cmpa.l  %a2,%a0
        beq.s   sky_rock_next_slot
        cmp.b   #0x21,E_FL(%a0)
        bne.s   sky_rock_next_slot
        move.b  E_Y(%a2),%d0
        addq.b  #7,%d0
        move.b  E_Y(%a0),%d2
        sub.b   %d0,%d2
        bcc.s   1f
        not.b   %d2
1:      cmp.b   #0x0C,%d2
        bcc.s   sky_rock_next_slot
        move.b  E_X(%a0),%d0
        sub.b   E_X(%a2),%d0
        bcc.s   2f
        not.b   %d0
2:      cmp.b   #8,%d0
        bcc.s   sky_rock_next_slot
        bra.s   sky_rock_stop
sky_rock_next_slot:
        lea     16(%a0),%a0
        dbra    %d1,sky_rock_check_slot
        move.b  ES3(%a5),%d0
        cmp.b   #0x40,%d0
        bcc.s   sky_rock_stop
        move.b  ES4(%a5),%d0
        cmp.b   #0x40,%d0
        bcc.s   sky_rock_stop
        move.b  #0x60,E_TG(%a2)
        rts
sky_rock_stop:
        clr.b   E_TG(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        rts
sky_g2_fly_ai:
        move.b  E_TG(%a2),%d0
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcc.s   1f
        move.b  #0xC0,%d3
moveq   #0,%d4
move.b  V_SKYTOP(%a5),%d4
moveq   #0,%d5
move.b  V_SKYBOT(%a5),%d5
        sky_call steer_right
        rts
1:      moveq   #8,%d3
        moveq   #0,%d4
move.b  V_SKYTOP(%a5),%d4
        moveq   #0,%d5
move.b  V_SKYBOT(%a5),%d5
        sky_call steer_left
        rts
sky_g2_hop_ai:
        sky_call w2h_hop
        rts
sky_g2_thief_ai:
        moveq   #-8,%d3
moveq   #0x30,%d4
moveq   #-64,%d5
sky_call steer_right
move.b  E_TG(%a2),%d0
and.b   #0xF0,%d0
bmi.s   5f
move.b  #0x60,E_TG(%a2)
rts
5:      move.b  #0x90,E_TG(%a2)
rts

| The shared $07F0 type-$70 shot moves two pixels in its facing direction and disappears at walls.
sky_projectile:
        lea     V_SHOT(%a5),%a2
        move.b  E_FL(%a2),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x70,%d0
        bne.s   9f
        cmp.b   #0xF8,E_Y(%a2)
        bcc.s   sky_shot_gone
        cmp.b   #0xF8,E_X(%a2)
        bcc.s   sky_shot_gone
        move.b  E_Y(%a2),%d2
        addq.b  #6,%d2
        move.b  E_X(%a2),%d3
        addq.b  #4,%d3
        sky_call w2_sample
        cmp.b   #0x40,%d0
        bcc.s   sky_shot_gone
        move.w  V_SCROLLED(%a5),%d0
        sub.b   %d0,E_X(%a2)
        move.b  E_TG(%a2),%d0
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcc.s   1f
        addq.b  #2,E_X(%a2)
        bra.s   2f
1:      subq.b  #2,E_X(%a2)
2:      cmp.b   #0x80,E_TG(%a2)
        bcc.s   3f
        subq.b  #1,E_Y(%a2)
3:      sky_call touch_pit
        rts
sky_shot_gone:
        clr.b   E_FL(%a2)
        move.b  #0xF8,E_Y(%a2)
9:      rts

| The boss enters at screen 14, column $FC. Its health is the flags byte of slot $07C4; the NES decrements
| that byte by Pit's strength damage and advances $81 through the death/burst/treasure states.
sky_boss:
        tst.b   V_SKYREADY(%a5)
        bne.s   sky_boss_ready
        bsr     sky_boss_load
sky_boss_ready:
        tst.b   V_SKYSTATE(%a5)
        bne.s   sky_boss_active
        bsr     sky_boss_init
sky_boss_active:
        cmp.b   #1,V_SKYSTATE(%a5)
        bne.w   sky_boss_states
        cmp.b   #0xB8,V_PX+1(%a5)
        bcs.s   1f
        subq.b  #2,V_PX+1(%a5)
1:      bsr     sky_medusa_rays
        bsr     sky_medusa_projectiles
        bsr     sky_medusa_flash
        lea     V_SKYBOSS(%a5),%a2
        sky_call hit_all
        bne.w   sky_boss_done
        move.b  #0xF8,(%a0)
        moveq   #0,%d0
        move.b  V_STR+1(%a5),%d0
        and.w   #7,%d0
        far     sky_boss_damage,%a1
        move.b  0(%a1,%d0.w),%d0
        sub.b   %d0,E_FL(%a2)
        scs     %d1
        move.b  E_FL(%a2),V_SKYHP(%a5)
        clr.b   V_SKYHP+1(%a5)
        move.b  #16,V_SKYBOSS+4(%a5)
        tst.b   %d1
        beq.w   sky_boss_done
        move.b  #0xFF,E_TG(%a2)
        move.b  #0xFF,V_SKYHP+1(%a5)
        moveq   #1,%d0
        bsr     points_far
        lea     V_SCORE(%a5),%a0
        bsr     add3_far
        move.b  #2,V_SKYSTATE(%a5)
        clr.w   V_FC(%a5)
        bra.s   sky_boss_done

sky_boss_states:
        cmp.b   #2,V_SKYSTATE(%a5)
        bne.s   2f
        tst.b   V_FC(%a5)
        beq.s   sky_boss_done
        move.b  #3,V_SKYSTATE(%a5)
        move.b  #0xFF,V_SKYBOSS+4(%a5)
        bra.s   sky_boss_done
2:      cmp.b   #3,V_SKYSTATE(%a5)
        bne.s   3f
        bsr     sky_medusa_flash
        moveq   #0,%d0
        move.b  FC(%a5),%d0
        and.b   #3,%d0
        tst.b   %d0
        bne.s   4f
        snd     4,0x01
4:
        cmp.b   #1,V_SKYBOSS+4(%a5)
        bne.s   sky_boss_done
        move.b  #4,V_SKYSTATE(%a5)
        snd     4,0x20
        bra.s   sky_boss_done
3:      cmp.b   #4,V_SKYSTATE(%a5)
        bne.s   sky_boss_done
        cmp.b   #0xF4,V_PX+1(%a5)
        bcs.s   sky_boss_done
        move.b  #0x80,V_SKYEND(%a5)
sky_boss_done:
        lea     V_SKYBOSS(%a5),%a2
        move.b  E_FL(%a2),V_SKYHP(%a5)
        bsr     sky_boss_sync
        rts

| $AEF2: rotate Medusa's rays, then update their y/x coordinates from the ROM's sine table.
sky_medusa_rays:
        subq.b  #1,V_SKYOBJ+2(%a5)
        addq.b  #1,V_SKYOBJ+1(%a5)
        bne.w   1f
.ifdef TEST_SKY_ENEMIES
        bsr     test_sky_random
.else
        bsr     random_far
.endif
        moveq   #0x10,%d1
        lsr.b   #1,%d0
        bcc.s   2f
        moveq   #8,%d1
        lsr.b   #1,%d0
        bcc.s   3f
        moveq   #0,%d1
        bra.s   3f
2:      lsr.b   #1,%d0
        bcc.s   3f
        moveq   #0,%d1
3:      move.b  %d1,V_SKYOBJ+3(%a5)
1:      cmp.b   #0xE0,V_SKYOBJ+1(%a5)
bcc.w   sky_medusa_rays_end
        btst    #6,V_SKYOBJ(%a5)
beq.s   sky_medusa_rays_end
        move.b  V_SKYOBJ+2(%a5),V_SKYOBJ+7(%a5)
        cmp.b   #0xC0,V_SKYOBJ+2(%a5)
        bcc.s   4f
        moveq   #0,%d0
        move.b  V_SKYOBJ+1(%a5),%d0
        add.b   V_SKYOBJ+3(%a5),%d0
        and.w   #0x00FF,%d0
        far     sky_boss_sine,%a0
        move.b  0(%a0,%d0.w),V_SKYOBJ+4(%a5)
        bra.s   5f
4:      move.b  #0xF8,V_SKYOBJ+4(%a5)
5:      lea     V_SKYOBJ+8(%a5),%a2
        moveq   #2,%d2
        moveq   #12,%d3
6:      move.b  V_SKYOBJ+2(%a5),%d0
        add.b   %d2,%d0
        move.b  %d0,3(%a2)
        cmp.b   #0xC0,%d0
        bcc.s   7f
        moveq   #0,%d0
        move.b  V_SKYOBJ+1(%a5),%d0
        sub.b   %d2,%d0
        add.b   V_SKYOBJ+3(%a5),%d0
        and.w   #0x00FF,%d0
        far     sky_boss_sine,%a0
        move.b  0(%a0,%d0.w),(%a2)
        bra.s   8f
7:      move.b  #0xF8,(%a2)
8:      addq.w  #4,%a2
        addq.b  #2,%d2
        subq.w  #1,%d3
        bne.s   6b
9:      bsr     sky_medusa_ray_collision
        rts
sky_medusa_rays_end:
        rts

sky_medusa_ray_collision:
        movem.l %d6/%a2,-(%sp)
        lea     V_SKYOBJ+4(%a5),%a2
        bsr.s   1f
        lea     V_SKYOBJ+8(%a5),%a2
        moveq   #11,%d6
2:      bsr.s   1f
        lea     4(%a2),%a2
        dbra    %d6,2b
        movem.l (%sp)+,%d6/%a2
        rts
1:      bsr     sky_medusa_collision
        tst.b   %d0
        bne.s   3f
        moveq   #3,%d1
        bsr     sky_medusa_hit_pit
3:      rts

| $AFF9/$B08A: four 8.8 projectiles aimed at Pit. Each NES slot is nine bytes.
sky_medusa_projectiles:
        moveq   #0,%d0
        move.b  FC(%a5),%d0
        and.b   #0x1F,%d0
        bne.s   1f
        moveq   #0,%d0
        move.b  FC(%a5),%d0
        lsr.b   #5,%d0
        and.w   #3,%d0
        mulu    #9,%d0
        lea     V_SKYOBJ+64(%a5),%a2
        adda.w  %d0,%a2
        bsr     sky_medusa_spawn
1:      lea     V_SKYOBJ+64(%a5),%a2
        moveq   #3,%d7
2:      move.b  1(%a2),%d0
        beq.s   5f
        bmi.s   5f
        move.b  2(%a2),%d0
        add.b   6(%a2),%d0
        scs     %d2
        move.b  %d0,2(%a2)
        and.b   #1,%d2
        move.b  (%a2),%d0
        add.b   5(%a2),%d0
        add.b   %d2,%d0
        move.b  %d0,(%a2)
        move.b  4(%a2),%d0
        add.b   8(%a2),%d0
        scs     %d2
        move.b  %d0,4(%a2)
        and.b   #1,%d2
        move.b  3(%a2),%d0
        add.b   7(%a2),%d0
        add.b   %d2,%d0
        move.b  %d0,3(%a2)
        cmp.b   #0xF0,(%a2)
        bcc.s   4f
        cmp.b   #0xC0,3(%a2)
        bcc.s   4f
        bra.s   5f
4:      clr.b   1(%a2)
5:      lea     9(%a2),%a2
        dbra    %d7,2b
        lea     V_SKYOBJ+64(%a5),%a2
        moveq   #3,%d7
6:      move.b  1(%a2),%d0
        and.b   #0x40,%d0
        beq.s   8f
        bsr     sky_medusa_collision
        tst.b   %d0
        bne.s   8f
        move.b  V_AW+1(%a5),%d0
        bne.s   7f
        tst.b   V_XS+1(%a5)
        bmi.s   7f
        move.b  #0x80,1(%a2)
        bra.s   8f
7:      moveq   #5,%d1
        bsr     sky_medusa_hit_pit
8:      lea     9(%a2),%a2
        dbra    %d7,6b
        rts

| $D9BE: projectile overlap with Pit; then $B111 either reflects it or hurts Pit.
sky_medusa_collision:
        moveq   #1,%d0
        move.b  V_PY+1(%a5),%d1
        sub.b   (%a2),%d1
        bcc.s   1f
        not.b   %d1
1:      cmp.b   #12,%d1
        bcc.s   9f
        move.b  V_PX+1(%a5),%d1
        sub.b   3(%a2),%d1
        bcc.s   2f
        not.b   %d1
2:      cmp.b   #8,%d1
        bcc.s   9f
        moveq   #0,%d0
9:      rts

sky_medusa_hit_pit:
        tst.w   V_PITDEAD(%a5)
        bne.s   9f
        tst.b   V_INV+1(%a5)
        bne.s   9f
        cmp.b   #12,V_PX+1(%a5)
        bcs.s   1f
        sub.b   #8,V_PX+1(%a5)
1:      move.b  #0x7F,V_INV+1(%a5)
        snd     2,0x40
move.w  %d1,-(%sp)
        bsr     skill_hurt_far
move.w  (%sp)+,%d1
        moveq   #0,%d0
        move.b  V_HEALTH+1(%a5),%d0
sub.b   %d1,%d0
        bcc.s   2f
        moveq   #0,%d0
2:      move.b  %d0,V_HEALTH+1(%a5)
        bsr     health_out_far
9:      rts

sky_medusa_spawn:
        move.b  #0xC0,3(%a2)
        moveq   #0,%d0
        move.b  V_PX+1(%a5),%d0
        move.w  #0xC0,%d1
        sub.b   %d0,%d1
        beq.s   9f
        bcs.s   9f
        move.b  #0x40,1(%a2)
        move.b  #0x70,(%a2)
        moveq   #0,%d2
        move.b  V_PY+1(%a5),%d2
        moveq   #0x70,%d3
        sub.b   %d2,%d3
        bcc.s   1f
        neg.b   %d3
        moveq   #8,%d4
        bra.s   2f
1:      moveq   #0,%d4
2:      moveq   #0,%d0
        move.b  %d3,%d0
        lsl.l   #8,%d0
        divu.w  %d1,%d0
        lsr.w   #6,%d0
        and.w   #7,%d0
        add.w   %d4,%d0
        lsl.w   #2,%d0
        far     sky_boss_vel,%a0
        move.b  0(%a0,%d0.w),6(%a2)
        move.b  1(%a0,%d0.w),5(%a2)
        move.b  2(%a0,%d0.w),8(%a2)
        move.b  3(%a0,%d0.w),7(%a2)
9:      rts

| $AE36: the shared flash timer used by the hit and burst animations.
sky_medusa_flash:
        tst.b   V_SKYBOSS+4(%a5)
        beq.s   9f
        subq.b  #1,V_SKYBOSS+4(%a5)
9:      rts

sky_boss_load:
        lea     V_G2(%a5),%a0
        lea     V_SKYOBJ(%a5),%a1
        moveq   #63,%d0
1:      move.b  (%a0)+,(%a1)+
        dbra    %d0,1b
        lea     V_FLK(%a5),%a0
        moveq   #31,%d0
1:      move.b  (%a0)+,(%a1)+
        dbra    %d0,1b
        lea     V_EN(%a5),%a0
        moveq   #31,%d0
1:      move.b  (%a0)+,(%a1)+
        dbra    %d0,1b
        move.b  #1,V_SKYREADY(%a5)
        rts

sky_boss_sync:
        lea     V_SKYOBJ(%a5),%a0
        lea     V_G2(%a5),%a1
        moveq   #63,%d0
1:      move.b  (%a0)+,(%a1)+
        dbra    %d0,1b
        lea     V_FLK(%a5),%a1
        moveq   #31,%d0
1:      move.b  (%a0)+,(%a1)+
        dbra    %d0,1b
        lea     V_EN(%a5),%a1
        moveq   #31,%d0
1:      move.b  (%a0)+,(%a1)+
        dbra    %d0,1b
        rts

sky_boss_init:
        move.b  #0x40,V_SKYOBJ(%a5)
        clr.b   V_SKYOBJ+1(%a5)
        move.b  #0xC0,V_SKYOBJ+2(%a5)
        bsr     random_far
        moveq   #0x10,%d1
        lsr.b   #1,%d0
        bcc.s   1f
        moveq   #8,%d1
        lsr.b   #1,%d0
        bcc.s   2f
        moveq   #0,%d1
        bra.s   2f
1:      lsr.b   #1,%d0
        bcc.s   2f
        moveq   #0,%d1
2:      move.b  %d1,V_SKYOBJ+3(%a5)
        lea     V_SKYOBJ+64(%a5),%a0
        moveq   #35,%d0
1:      clr.b   (%a0)+
        dbra    %d0,1b
        move.b  #0x70,V_SKYBOSS(%a5)
        move.b  #0x96,V_SKYBOSS+1(%a5)
        clr.b   V_SKYBOSS+2(%a5)
        move.b  #0xC0,V_SKYBOSS+3(%a5)
        clr.b   V_SKYBOSS+4(%a5)
        move.b  #1,V_SKYSTATE(%a5)
        move.b  #0x96,V_SKYHP(%a5)
        clr.b   V_SKYHP+1(%a5)
        clr.b   V_FC+1(%a5)
        rts

| Render the generated 16x24 sky poses. The NES positions the component sprites relative to the object's
| origin; make_w1.py composes them into one 16-pixel-wide image for the ST.
draw_sky:
        moveq   #0,%d7
sky_draw_walker:
        move.w  %d7,%d0
        lsl.w   #3,%d0
        lea     V_EN(%a5),%a2
        add.w   %d0,%a2
        move.b  E_FL(%a2),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x48,%d0
        bne.s   2f
        lea     V_ESPR(%a5),%a3
        move.w  %d7,%d0
        lsl.w   #2,%d0
        add.w   %d0,%a3
        moveq   #0,%d0                          | $A96C: tiles by ((FC >> 3) & 3) * 2 + the part's base
        move.b  FC(%a5),%d0
        lsr.b   #2,%d0
        and.w   #6,%d0
        cmp.w   #2,%d7                          | bases $10, $08, $00, $00
        bhs.s   1f
        addq.w  #8,%d0
        tst.w   %d7
        bne.s   1f
        addq.w  #8,%d0
1:
        move.b  V_EN+E_TG(%a5),%d1              | facing by slot 0's target
        and.b   #15,%d1
        cmp.b   #8,%d1
        bhs.s   0f
        addq.w  #1,%d0
0:      add.w   #SKY_WALK,%d0
        move.w  %d7,%d1
        add.w   %d1,%d1
        addq.w  #4,%d1
        bsr     sky_draw_object
2:      addq.w  #1,%d7
        cmp.w   #3,%d7                          | $A7EC runs only $C0, $C8 and $D0
        bne.s   sky_draw_walker
        moveq   #0,%d7
3:      move.w  %d7,%d0
        lsl.w   #4,%d0
        lea     V_G2(%a5),%a2
        add.w   %d0,%a2
        move.b  E_FL(%a2),%d1
        and.b   #0xF8,%d1
        beq.s   4f
        moveq   #SKY_PIC_46,%d0                 | $A463: type $38 has one pose
        cmp.b   #0x38,%d1
        beq.s   7f
        moveq   #SKY_PIC_82,%d0                 | $20: $C667's pose 2
        cmp.b   #0x20,%d1
        beq.s   7f
        cmp.b   #0x50,%d1                       | $50: $C667's $14/$15 by FC bit 3
        bne.s   5f
        moveq   #SKY_PIC_94,%d0
        btst    #3,FC(%a5)
        bne.s   7f
        moveq   #SKY_PIC_95,%d0
        bra.s   7f
5:      moveq   #SKY_PIC_40,%d0                 | $30/$40: $90/$40, +1 going right, +2 FC bit 3 clear
        cmp.b   #0x30,%d1
        bne.s   6f
        moveq   #SKY_PIC_90,%d0
6:      tst.b   E_VX(%a2)
        bmi.s   0f
        addq.w  #1,%d0
0:      btst    #3,FC(%a5)
        bne.s   7f
        addq.w  #2,%d0
7:      lea     V_G2PIC(%a5),%a3
        move.w  %d7,%d1
        lsl.w   #2,%d1
        add.w   %d1,%a3
        move.w  %d7,%d1
        add.w   %d1,%d1
        add.w   #26,%d1
        bsr     sky_draw_object
4:      addq.w  #1,%d7
        cmp.w   #4,%d7
        bne.s   3b
        cmp.b   #1,V_SKYSTATE(%a5)
        bne.s   8f
        lea     V_SKYBOSS(%a5),%a2
        moveq   #SKY_PIC_90,%d0
        btst    #4,FC(%a5)
        beq.s   9f
        addq.w  #1,%d0
9:      lea     V_SKYBOSS+6(%a5),%a3
        moveq   #12,%d1
        bsr     sky_draw_object
8:      lea     V_SHOT(%a5),%a2
        cmp.b   #0x70,E_FL(%a2)
        bne.s   9f
        moveq   #SKY_PIC_SHOT,%d0
        lea     V_SHOTPIC(%a5),%a3
        moveq   #34,%d1
        bsr     sky_draw_object
9:      rts

| a2 object, d0.w generated pose index, d1.w first of two save slots. A picture is 24 lines, mostly
| empty above and below what it shows: only its lines from the first to the last with something in them
| are drawn (a save slot holds at most 17: two slots, 16 lines and the rest), and one word wide when its
| right 8 pixels are empty.
sky_draw_object:
        tst.b   E_FL(%a2)
        beq     9f
        movem.l %d7/%a2-%a3,-(%sp)
        move.w  %d0,-(%sp)
        far     sky_enemy_gfx,%a0
        move.w  (%sp)+,%d0
        mulu    #240,%d0
        adda.l  %d0,%a0
        moveq   #0,%d3
        move.b  E_Y(%a2),%d3
        sub.w   #17,%d3
        moveq   #0,%d0
        move.b  E_X(%a2),%d0
        subq.w  #4,%d0
        moveq   #24,%d6                         | the lines from the bottom with nothing in them
        lea     240(%a0),%a1
1:      tst.w   -10(%a1)
        bne.s   2f
        lea     -10(%a1),%a1
        subq.w  #1,%d6
        bne.s   1b
        bra.s   8f                              | (nothing at all)
2:      tst.w   (%a0)                           | and from the top
        bne.s   3f
        lea     10(%a0),%a0
        addq.w  #1,%d3
        subq.w  #1,%d6
        bra.s   2b
3:      move.l  %a0,%a1                         | its right 8 pixels empty: one word wide
        move.w  %d6,%d2
        subq.w  #1,%d2
        moveq   #0,%d4
4:      or.w    (%a1),%d4
        lea     10(%a1),%a1
        dbra    %d2,4b
        tst.b   %d4
        bne.s   5f
        or.w    #0x80,%d1
5:      move.w  %d6,-(%sp)
        cmp.w   #16,%d6
        bls.s   6f
        moveq   #16,%d6
6:      movem.l %d0-%d1/%d3/%a0,-(%sp)
        sky_call nes_row
        sky_call draw_sprite
        movem.l (%sp)+,%d0-%d1/%d3/%a0
        move.w  (%sp)+,%d6
        sub.w   #16,%d6
        ble.s   8f
        lea     160(%a0),%a0
        add.w   #16,%d3
        addq.w  #1,%d1
        movem.l %d0-%d1/%d3/%a0,-(%sp)
        sky_call nes_row
        sky_call draw_sprite
        movem.l (%sp)+,%d0-%d1/%d3/%a0
8:      movem.l (%sp)+,%d7/%a2-%a3
9:      rts

sky_gone:
        sky_tail g_gone
sky_dying_noscroll:
        sky_tail dying_noscroll

| Pose addresses emitted by make_w1.py are indices into sky_enemy_gfx.
        .even
sky_boss_damage:
        .byte   1,2,3,4,5,6,6,6
        .even
        .include "skytab.s"                     | (Medusa's tables: only the sky reads them)
        .even
        .text
