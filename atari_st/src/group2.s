| The second enemy group: four slots of 16 bytes (V_G2, as $0760-$079F; the first 8 bytes as a walker's,
| then hit points and the flash timer). Bank 2 $862A runs it after the walkers. When all four are free
| they get the type of the screen at the camera's top ($7CD0 per stage; a type at most four times running,
| $DCD5). Done: type $40, the flyer. Not done yet: $28, $50, a second jumper ($8686/$8C0A, $7D05), the
| stage's fixed objects ($8B2B, $7B60) and type $78.

G_HP    = 7
G_FL    = 8

group2:
        lea     V_G2(%a5),%a2
        move.b  E_FL(%a2),%d0
        or.b    16+E_FL(%a2),%d0
        or.b    32+E_FL(%a2),%d0
        or.b    48+E_FL(%a2),%d0
        bne.s   5f
        bsr     screen_no                       | $864D
        move.l  V_STYPE2(%a5),%a0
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
        bcc.s   9f                              | four times already
        addq.b  #1,V_TYPECNT2+1(%a5)
        bra.s   4f
3:      move.b  %d1,V_TYPECNT2+1(%a5)
4:      moveq   #3,%d1
6:      move.b  %d0,E_FL(%a2)
        clr.b   E_Y(%a2)
        lea     16(%a2),%a2
        dbra    %d1,6b
9:      rts
5:      moveq   #0,%d7                          | $86BD: each slot
1:      move.w  %d7,%d0
        lsl.w   #4,%d0
        lea     V_G2(%a5),%a2
        add.w   %d0,%a2
        lea     V_G2PIC(%a5),%a3
        move.w  %d7,%d0
        lsl.w   #2,%d0
        add.w   %d0,%a3
        move.w  #0xFFFF,(%a3)                   | nothing to draw unless set below
        move.b  E_FL(%a2),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x40,%d0
        bne.s   2f
        bsr.s   flyer40
2:      addq.w  #1,%d7
        cmp.w   #4,%d7
        bne.s   1b
        rts

| $84FB: a2 = the flyer, a3 = its picture, d7 = its number
flyer40:
        move.b  E_FL(%a2),%d0
        and.w   #7,%d0
        beq     g_wait
        cmp.w   #3,%d0
        bne.s   1f
        bra     dying                           | $850B: hit for good: the scroll, then $DD9D
1:      cmp.b   #0xF8,E_X(%a2)                  | $DD40
        bcc     g_gone
        cmp.b   #0xF8,E_Y(%a2)
        bcc     g_gone
        move.w  V_SCROLLED(%a5),%d1
        add.b   %d1,E_Y(%a2)
        moveq   #0x30,%d4                       | $857A / $85D6
        cmp.w   #2,%d0
        beq.s   3f
        moveq   #0x60,%d5                       | $8511: across, between lines $30 and $60
        move.b  E_TG(%a2),%d0
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcc.s   2f
        move.b  #0xD8,%d3
        bsr     steer_right
        move.w  V_FC(%a5),%d0                   | $85ED: on even 256-frame stretches, over Pit: dive
        btst    #8,%d0
        bne.s   g_move
        move.b  PX(%a5),%d0
        sub.b   E_X(%a2),%d0
        bcc.s   11f
        not.b   %d0
11:     cmp.b   #8,%d0
        bcc.s   g_move
        and.b   #0xF8,E_FL(%a2)
        or.b    #2,E_FL(%a2)
        bra.s   g_move
2:      move.b  #0x28,%d3
        bsr     steer_left
        bra.s   g_move
3:      move.w  #0xF8,%d5                       | $85A9: the dive, turning 16 pixels past Pit
        move.b  E_TG(%a2),%d0
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcc.s   4f
        move.b  PX(%a5),%d3
        add.b   #0x10,%d3
        bsr     steer_right
        bra.s   g_move
4:      move.b  PX(%a5),%d3
        sub.b   #0x10,%d3
        bsr     steer_left

| $852B: arrows, Pit, move, pose ($8619: $56 going left, $57 right), the flash timer ($DD16)
g_move:
        lea     V_ARR(%a5),%a0                  | $D9C8
        bsr     arrow_hit
        beq.s   1f
        addq.w  #4,%a0
        bsr     arrow_hit
        bne.s   2f
1:      move.b  #0xF8,(%a0)
        tst.b   G_FL(%a2)                       | $DCE1: no harm while it flashes
        bne.s   9f
        subq.b  #1,G_HP(%a2)
        beq.s   3f
        bcs.s   3f
        move.b  #16,G_FL(%a2)
9:      rts
3:      and.b   #0xF8,E_FL(%a2)                 | none left: state 3, timer $FF
        or.b    #3,E_FL(%a2)
        move.b  #0xFF,E_TG(%a2)
        rts
2:      bsr     touch_pit                       | $DA41
        bsr     move_obj                        | $DBF8
        moveq   #0,%d0
        move.b  E_TG(%a2),%d1
        and.b   #0x0F,%d1
        cmp.b   #8,%d1
        bcc.s   4f
        moveq   #1,%d0
4:      move.b  #0xFE,(%a3)                     | a 16 x 16 picture
        move.b  %d0,1(%a3)
        tst.b   G_FL(%a2)
        beq.s   5f
        subq.b  #1,G_FL(%a2)
5:      rts

| $85E1: wait until the frame counter equals the slot's address ($60, $70, $80, $90), then start at
| (8, $50) going right and down ($84D5)
g_wait:
        move.w  %d7,%d0
        lsl.w   #4,%d0
        add.w   #0x60,%d0
        cmp.b   FC(%a5),%d0
        bne.s   9f
        move.b  #8,E_Y(%a2)
        move.b  #0x44,E_TG(%a2)
        move.b  #0x50,E_X(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        move.b  #FLYER_HP,G_HP(%a2)
        clr.b   G_FL(%a2)
        addq.b  #1,E_FL(%a2)
9:      rts

g_gone:                                         | $DD55
        clr.b   E_FL(%a2)
        clr.b   E_TG(%a2)
        clr.b   E_X(%a2)
        clr.b   9(%a2)
        move.b  #0xF8,E_Y(%a2)
        rts

| Draw the second group (save slots 26-33): a flyer as one 16 x 16 picture from (y - 8, x - 4); its end
| (a puff, a heart) as the walkers'
draw_group2:
        moveq   #0,%d7
1:      move.w  %d7,%d0
        lsl.w   #2,%d0
        lea     V_G2PIC(%a5),%a2
        add.w   %d0,%a2
        cmp.b   #0xFE,(%a2)
        bne.s   2f
        move.w  %d7,%d0
        lsl.w   #4,%d0
        lea     V_G2(%a5),%a4
        add.w   %d0,%a4
        moveq   #0,%d0
        move.b  1(%a2),%d0
        mulu    #160,%d0
        lea     spr16_gfx(%pc),%a0
        add.w   %d0,%a0
        moveq   #0,%d3
        move.b  E_Y(%a4),%d3
        subq.w  #7,%d3
        bsr     nes_row
        moveq   #0,%d0
        move.b  E_X(%a4),%d0
        subq.b  #4,%d0
        moveq   #16,%d6
        move.w  %d7,%d1
        add.w   %d1,%d1
        add.w   #26,%d1
        move.w  %d7,-(%sp)
        bsr     draw_sprite
        move.w  (%sp)+,%d7
2:      addq.w  #1,%d7
        cmp.w   #4,%d7
        bne.s   1b
        lea     V_G2PIC(%a5),%a0                | the ends, as the walkers
        lea     V_G2(%a5),%a1
        moveq   #26,%d0
        move.w  #16,V_GSTEP(%a5)
        bsr     draw_group
        move.w  #8,V_GSTEP(%a5)
        rts
