| The sky world's two enemy groups, the $07F0 shot and its boss.  The NES runs the groups in
| bank 3 at $A79B/$A1FD, then the shot at $A637; the boss starts at screen 14, column $FC.

        .macro  sky_call sym
        bsr     \sym
        .endm
        .macro  sky_tail sym
        bra     \sym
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
        bcc.s   2f
        bra     sky_boss
1:      bsr     sky_first
        bsr     sky_second
2:      bsr     sky_projectile
9:      rts

| $A79B: all four walker slots receive the screen's type, at most four times in succession.
sky_first:
        lea     V_EN(%a5),%a0
        move.b  E_FL(%a0),%d0
        or.b    8+E_FL(%a0),%d0
        or.b    16+E_FL(%a0),%d0
        or.b    24+E_FL(%a0),%d0
        bne.s   2f
        sky_call w2_screen
        add.w   V_SKYSC(%a5),%d0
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
        bsr     sky_draw_object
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
        sky_tail sky_draw_object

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
        sky_tail sky_draw_object

| $A1FD: assign the screen's type to the four 16-byte slots, then run each slot.
sky_second:
        lea     V_G2(%a5),%a0
        move.b  E_FL(%a0),%d0
        or.b    16+E_FL(%a0),%d0
        or.b    32+E_FL(%a0),%d0
        or.b    48+E_FL(%a0),%d0
        bne.s   2f
        sky_call w2_screen
        add.w   V_SKYSC(%a5),%d0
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
        beq.s   3f
        cmp.b   #0x30,%d0
        beq.s   2f
        cmp.b   #0x40,%d0
        beq.s   2f
        cmp.b   #0x20,%d0
        beq.s   1f
        cmp.b   #0x38,%d0
        beq.s   4f
        move.b  #0x60,E_TG(%a2)
        move.b  PX(%a5),%d0
        cmp.b   E_X(%a2),%d0
        bcc.s   9f
        move.b  #0x6F,E_TG(%a2)
9:      rts
1:      move.b  #0x60,E_TG(%a2)
        rts
2:      move.b  E_TG(%a2),%d0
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
3:      sky_call w2h_hop
        rts
4:      moveq   #-8,%d3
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
        tst.b   V_SKYSTATE(%a5)
        bne.s   1f
        move.b  #0x70,V_SKYBOSS(%a5)
        move.b  #0x96,V_SKYBOSS+1(%a5)
        clr.b   V_SKYBOSS+2(%a5)
        move.b  #0xC0,V_SKYBOSS+3(%a5)
        clr.b   V_SKYBOSS+4(%a5)
        clr.b   V_SKYBOSS+5(%a5)
        move.b  #1,V_SKYSTATE(%a5)
        move.b  #0x96,V_SKYHP(%a5)
        clr.b   V_SKYHP+1(%a5)
1:      cmp.b   #1,V_SKYSTATE(%a5)
        bne.w   4f
        cmp.b   #0xB8,V_PX+1(%a5)
        bcs.s   2f
        subq.b  #2,V_PX+1(%a5)
2:      lea     V_SKYBOSS(%a5),%a2
        sky_call hit_all
        bne.s   3f
        move.b  #0xF8,(%a0)
        moveq   #0,%d0
        move.b  V_STR+1(%a5),%d0
        and.w   #7,%d0
        far     sky_boss_damage,%a1
        move.b  0(%a1,%d0.w),%d0
        sub.b   %d0,E_FL(%a2)
        move.b  E_FL(%a2),V_SKYHP(%a5)
        clr.b   V_SKYHP+1(%a5)
        move.b  #16,V_SKYBOSS+4(%a5)
        snd     4,0x01
        tst.b   E_FL(%a2)
        bpl.w   9f
        clr.b   V_SKYSTATE(%a5)
        bra.w   9f
3:      sky_call touch_pit
        move.b  FC(%a5),%d0
        and.b   #0x7F,%d0
        bne.s   9f
        move.b  V_PX+1(%a5),%d0
        cmp.b   E_X(%a2),%d0
        bcc.s   1f
        move.b  #0x02,E_TG(%a2)
        bra.s   2f
1:      move.b  #0x0D,E_TG(%a2)
2:      sky_call move_obj
        bra.s   9f
4:      cmp.b   #0,V_SKYSTATE(%a5)
        bne.s   5f
        move.b  #2,V_SKYSTATE(%a5)
        clr.w   V_FC(%a5)
        move.b  #0x80,V_SKYBOSS+4(%a5)
        bra.s   9f
5:      cmp.b   #2,V_SKYSTATE(%a5)
        bne.s   6f
        subq.b  #1,V_SKYBOSS+4(%a5)
        bne.s   9f
        move.b  #3,V_SKYSTATE(%a5)
        bra.s   9f
6:      cmp.b   #3,V_SKYSTATE(%a5)
        bne.s   9f
        move.b  #4,V_SKYSTATE(%a5)
        move.b  #0x80,V_SKYEND(%a5)
        move.b  #0x80,V_SKYHP(%a5)
        snd     4,0x10
9:      move.b  E_FL(%a2),V_SKYHP(%a5)
        rts

| Render the generated 16x24 sky poses. The NES positions the component sprites relative to the object's
| origin; make_w1.py composes them into one 16-pixel-wide image for the ST.
draw_sky:
        moveq   #0,%d7
1:      move.w  %d7,%d0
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
        moveq   #0,%d0
        move.b  FC(%a5),%d0
        and.w   #3,%d0
        add.w   #SKY_PIC_90,%d0
        bsr     sky_draw_object
2:      addq.w  #1,%d7
        cmp.w   #4,%d7
        bne.s   1b
        moveq   #0,%d7
3:      move.w  %d7,%d0
        lsl.w   #4,%d0
        lea     V_G2(%a5),%a2
        add.w   %d0,%a2
        move.b  E_FL(%a2),%d1
        and.b   #0xF8,%d1
        beq.s   4f
        moveq   #SKY_PIC_30,%d0
        cmp.b   #0x20,%d1
        beq.s   5f
        moveq   #SKY_PIC_63,%d0
        cmp.b   #0x20,%d1
        bne.s   6f
5:      moveq   #SKY_PIC_63,%d0
        bra.s   7f
6:      moveq   #SKY_PIC_40,%d0
        cmp.b   #0x38,%d1
        beq.s   7f
        moveq   #SKY_PIC_42,%d0
        cmp.b   #0x40,%d1
        beq.s   7f
        moveq   #SKY_PIC_46,%d0
7:      lea     V_G2PIC(%a5),%a3
        move.w  %d7,%d1
        lsl.w   #2,%d1
        add.w   %d1,%a3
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
        bsr     sky_draw_object
8:      lea     V_SHOT(%a5),%a2
        cmp.b   #0x70,E_FL(%a2)
        bne.s   9f
        moveq   #SKY_PIC_SHOT,%d0
        lea     V_SHOTPIC(%a5),%a3
        bsr     sky_draw_object
9:      rts

| a2 object, a3 picture record, d0.w generated pose index.
sky_draw_object:
        tst.b   E_FL(%a2)
        beq.s   9f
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
        subq.w  #8,%d0
        moveq   #24,%d6
        move.w  #0xA0,%d1
        sky_call nes_row
        sky_call draw_sprite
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
        .text
