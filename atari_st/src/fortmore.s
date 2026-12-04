| The fortress's other things (bank 5): the hospital, kind 5's swords, the hammer and the statues, what
| comes out of a statue (a centurion among them), the map, and the status row's numbers and icons.

| $931C: what a room runs after Pit and his arrows: the hospital (layout $15), the shop ($16),
| else the map ($89CE), the room's enemies ($82EC) and the statue's thing ($94AB; not in kinds 1 and 2)
fort_things:
        cmp.w   #0x15,V_FLAY(%a5)
        beq     f_hosp
        cmp.w   #0x16,V_FLAY(%a5)
        beq     f_shop
        cmp.w   #0xF0,V_FKIND(%a5)              | $830D: the boss's room
        bcc     f_bossroom
        bsr     f_map
        bsr     fort_objs
        move.w  V_FKIND(%a5),%d0
        lsr.w   #4,%d0
        subq.w  #1,%d0
        cmp.w   #2,%d0
        bcc     f_cent
9:      rts

| ---- the hospital ($933E, bank 6 $8BBF) ------------------------------------------------------------
| Only for an eggplant: the nurse (pose $16 of $C667 at (88, 120), slot $60) and the words (12); when they
| have ended and Pit is left of the middle he is himself again. $0724 (V_FPT) says the words have begun.
f_hosp:
        tst.w   V_EGG(%a5)
        beq.s   9f
        lea     V_LAIR(%a5),%a2                 | $8BD5
        move.b  #0x58,E_Y(%a2)
        move.b  #0x78,E_X(%a2)
        lea     V_LPIC(%a5),%a3
        move.l  #0xFE8D7400,(%a3)               | picture 13 from x 116
        tst.w   V_FPT(%a5)
        bne.s   1f
        addq.w  #1,V_FPT(%a5)
        move.w  #0x0C,V_TXS(%a5)
        rts
1:      tst.w   V_TXS(%a5)
        bne.s   9f
        tst.b   PX(%a5)
        bmi.s   9f
        clr.w   V_EGG(%a5)
        snd     1,0x10                          | $9363 (each frame he stands there)
9:      rts

| ---- the fortress's shop (layout $16: $9339 and bank 6 $8B92, then $9369) --------------------------
| The stages' shop (shop.s) with Pit free to move: the welcome with the three items shown (V_FSH 0, the
| NES's state 5), then the shop (1, state 6): haggling ($8C5E), the keeper, the items ($8CEB: touching one
| buys it), the prices; after a sale every 4 frames a step ($93A5): "THANK-YOU VERY MUCH." at $90, the
| words gone at $D0, a new stock at $F8 and the welcome again. Its kind (3 or 4), items and prices are
| picked when Pit comes in ($92EF: shop_stock in fort_frame). $0724 is the shop's counter and Pit's when
| he climbs, as on the NES: V_FPT, lent to shop.s's routines as V_RTIME.
f_shop:
        move.w  V_FPT(%a5),V_RTIME(%a5)
        bsr     shop_price_text                 | ($8F4A, the NMI)
        tst.w   V_FSH(%a5)
        bne.s   3f
        tst.w   V_RTIME(%a5)                    | $8B9D
        bne.s   1f
        move.w  #1,V_RTIME(%a5)
        move.w  #5,V_TXS(%a5)
        bsr     place_items                     | $8CBF
        bra.s   8f
1:      tst.w   V_TXS(%a5)
        bne.s   2f
        move.w  #1,V_FSH(%a5)
        clr.w   V_RTIME(%a5)
        bra.s   8f
2:      bsr     items                           | $8CEB
8:      bsr     keeper                          | $8BC6
9:      move.w  V_RTIME(%a5),V_FPT(%a5)
        rts
3:      btst    #2,V_FPST+1(%a5)                | $936C: not while Pit climbs
        bne.s   9b
        tst.b   V_RTIME+1(%a5)
        bmi.s   6f
        bsr     haggle                          | $8C5E
        tst.w   V_RTIME(%a5)
        bne.s   4f
        bsr     keeper
        bsr     items
        bsr     items_left
        bpl.s   5f
4:      bsr     haggle_index                    | $8C47: $8F7E, $8FAE
        bsr     shop_prices
        bra.s   9b
5:      move.w  #0x80,V_RTIME(%a5)              | $93E7: sold
        move.w  #0xFF,V_TXS(%a5)
        bra.s   9b
6:      moveq   #3,%d0                          | $93A5
        and.w   V_FC(%a5),%d0
        bne.s   9b
        addq.b  #1,V_RTIME+1(%a5)
        move.b  V_RTIME+1(%a5),%d0
        cmp.b   #0xF8,%d0
        bcc.s   7f
        cmp.b   #0xD0,%d0
        bne.s   61f
        move.w  #0xFF,V_TXS(%a5)
        bra.s   9b
61:     cmp.b   #0x90,%d0
        bne.s   9b
        move.w  #8,V_TXS(%a5)
        bra.s   9b
7:      clr.w   V_RTIME(%a5)                    | $9386: the shop again
        clr.w   V_R726(%a5)
        clr.w   V_FSH(%a5)
        bsr     shop_stock                      | ($8B5D)
        bra     9b

| the words' places that differ from what buffer V_K shows, into it and into the clean copy (fort_show)
fort_text:
        lea     V_TXG(%a5),%a2
        lea     V_TXD3(%a5),%a3
        cmp.w   #3,V_K(%a5)
        beq.s   1f
        lea     V_TXD(%a5),%a3
        tst.w   V_K(%a5)
        beq.s   1f
        lea     TXSIZE(%a3),%a3
1:      moveq   #0,%d7
2:      move.b  (%a2)+,%d0
        cmp.b   (%a3)+,%d0
        beq.s   8f
        move.b  %d0,-1(%a3)
        cmp.b   #0xFF,%d0
        beq.s   8f
        movem.l %d0/%d7/%a2-%a3,-(%sp)
        move.l  V_WIN(%a5),-(%sp)
        add.l   #2*LINE,V_WIN(%a5)              | (name table 2 shows 2 lines lower)
        bsr     draw_cell
        move.l  V_PWIN(%a5),%d0
        add.l   #2*LINE,%d0
        move.l  %d0,V_WIN(%a5)
        move.l  4(%sp),%d0
        move.l  8(%sp),%d7
        bsr     draw_cell
        move.l  (%sp)+,V_WIN(%a5)
        movem.l (%sp)+,%d0/%d7/%a2-%a3
8:      addq.w  #1,%d7
        cmp.w   #TXSIZE,%d7
        bne.s   2b
        rts

| ---- kind 5: the swords ($88C9) ---------------------------------------------------------------------
| Slots $60-$90 (type $70; byte 2 the direction: 0 up, 1 down, 2 left, 3 right; byte 6 how far out). Each
| starts when the frame counter plus its slot is 0 in 128 ($8901), at its place of $7193; comes out a pixel
| a frame to 32 ($8918), goes back in ($8927) and is taken away ($DD55). While out it hurts Pit where its
| length crosses him ($8A1D), without pushing him.
f_k5:
        moveq   #0,%d7
1:      move.w  %d7,%d0
        lsl.w   #4,%d0
        lea     V_LAIR(%a5),%a2
        add.w   %d0,%a2
        movem.l %d7/%a2,-(%sp)
        bsr.s   f_sword
        movem.l (%sp)+,%d7/%a2
        addq.w  #1,%d7
        cmp.w   #4,%d7
        bne.s   1b
        rts
f_sword:
        moveq   #7,%d0
        and.b   E_FL(%a2),%d0
        beq.s   1f
        subq.b  #1,%d0
        beq.s   3f
        subq.b  #1,%d0
        beq.s   4f
        bra     f_gone                          | 3: $DDC1
1:      move.w  %d7,%d0                         | $8901
        lsl.w   #4,%d0
        add.b   FC(%a5),%d0
        and.b   #0x7F,%d0
        bne.s   9f
        snd     0,0x40                          | $8912
        clr.b   6(%a2)                          | $888A
        moveq   #15,%d0
        and.w   V_FKIND(%a5),%d0
        lsl.w   #3,%d0
        add.w   %d7,%d0
        add.w   %d7,%d0
        move.l  V_FPACK(%a5),%a0
        lea     FH_K5(%a0),%a0
        add.w   %d0,%a0
        move.b  (%a0),%d0
        move.b  %d0,%d1
        and.b   #0xF0,%d1
        addq.b  #4,%d1
        move.b  %d1,E_Y(%a2)
        lsl.b   #4,%d0
        addq.b  #4,%d0
        move.b  %d0,E_X(%a2)
        move.b  1(%a0),E_TG(%a2)
        move.b  #0x71,E_FL(%a2)
9:      rts
3:      cmp.b   #0x20,6(%a2)                    | $8918
        bcc.s   31f
        addq.b  #1,6(%a2)
        bra.s   f_swhit
31:     addq.b  #1,E_FL(%a2)
        bra.s   f_swhit
4:      tst.b   6(%a2)                          | $8927
        beq.s   41f
        subq.b  #1,6(%a2)
        bra.s   f_swhit
41:
| $DD55: a slot taken away
f_gone:
        clr.b   E_FL(%a2)
        clr.b   E_TG(%a2)
        clr.b   E_X(%a2)
        clr.b   9(%a2)
        move.b  #0xF8,E_Y(%a2)
        rts

| $8A1D: the sword's length against Pit (his x - 4 to x + 8, his y - 19 (8 with down held) to y + 8), the
| sword's width 8; all in bytes, as the NES's compares
f_swhit:
        cmp.b   #0xF8,E_Y(%a2)
        bcc.s   9f
        tst.b   INV(%a5)
        bne.s   9f
        moveq   #3,%d0
        and.b   E_TG(%a2),%d0
        move.b  6(%a2),%d1
        btst    #1,%d0
        bne.s   3f
        move.b  E_Y(%a2),%d2                    | up: y - length to y; down: y + 8 to y + 8 + length
        move.b  %d2,%d3
        tst.b   %d0
        bne.s   1f
        sub.b   %d1,%d2
        bra.s   2f
1:      addq.b  #8,%d2
        move.b  %d2,%d3
        add.b   %d1,%d3
2:      bsr.s   f_ovy
        bcc.s   9f
        move.b  E_X(%a2),%d2                    | $8AA0
        move.b  %d2,%d3
        addq.b  #8,%d3
        bsr.s   f_ovx
        bcc.s   9f
        bra     hurt_pit_far                        | $DA8B
3:      move.b  E_X(%a2),%d2                    | left: x - length to x; right: x + 8 to x + 8 + length
        move.b  %d2,%d3
        btst    #0,%d0
        bne.s   4f
        sub.b   %d1,%d2
        bra.s   5f
4:      addq.b  #8,%d2
        move.b  %d2,%d3
        add.b   %d1,%d3
5:      bsr.s   f_ovx
        bcc.s   9f
        move.b  E_Y(%a2),%d2                    | $8A93
        move.b  %d2,%d3
        addq.b  #8,%d3
        bsr.s   f_ovy
        bcc.s   9f
        bra     hurt_pit_far
9:      rts
| carry set when d2..d3 crosses Pit's x - 4 .. x + 8 ($8AAD, $8ADD), or his height ($8ABF)
f_ovx:
        move.b  PX(%a5),%d4
        move.b  %d4,%d5
        subq.b  #4,%d4
        addq.b  #8,%d5
        bra.s   f_ov
f_ovy:
        move.b  PY(%a5),%d4
        move.b  %d4,%d5
        addq.b  #8,%d5
        moveq   #0x13,%d6
        btst    #2,V_HELD+1(%a5)
        beq.s   1f
        moveq   #8,%d6
1:      sub.b   %d6,%d4
f_ov:   cmp.b   %d3,%d4                         | his low edge past the far end: no
        bcc.s   8f
        cmp.b   %d5,%d2                         | the near end past his high edge: no
        bcc.s   8f
        move.w  #1,%ccr
        rts
8:      move.w  #0,%ccr
        rts

| The swords' pictures, before Pit's (he is in front): from the tip to the base, then their base block again
| from the clean copy, which covers what is still inside it (on the NES they are behind the background).
| Save slots 18-25.
draw_swords:
        moveq   #0,%d7
1:      move.w  %d7,%d0
        lsl.w   #4,%d0
        lea     V_LAIR(%a5),%a4
        add.w   %d0,%a4
        moveq   #7,%d0
        and.b   E_FL(%a4),%d0
        subq.b  #1,%d0
        cmp.b   #2,%d0                          | states 1 and 2
        bcc     8f
        cmp.b   #0xF8,E_Y(%a4)
        bcc     8f
        moveq   #0,%d4
        move.b  6(%a4),%d4                      | how far out
        cmp.w   #4,%d4
        bcs     8f
        move.l  V_FPIC(%a5),%a0
        add.l   #FORT_SW,%a0
        moveq   #3,%d0
        and.b   E_TG(%a4),%d0
        moveq   #0,%d3
        move.b  E_Y(%a4),%d3
        addq.w  #1,%d3
        moveq   #0,%d2
        move.b  E_X(%a4),%d2
        btst    #1,%d0
        bne.s   3f
        move.w  %d4,%d6                         | up and down: length + 8 lines
        addq.w  #8,%d6
        tst.b   %d0
        bne.s   2f
        sub.w   %d4,%d3                         | up: from the tip
        bra.s   25f
2:      lea     400(%a0),%a0                    | down: the picture's last lines
        moveq   #32,%d0
        sub.w   %d4,%d0
        mulu    #10,%d0
        add.w   %d0,%a0
25:     bsr     nes_row_far
        move.w  %d2,%d0
        move.w  %d7,%d1
        add.w   %d1,%d1
        add.w   #18,%d1
        movem.l %d7/%a4,-(%sp)
        bsr     draw_sprite_far
        movem.l (%sp)+,%d7/%a4
        bra.s   6f
3:      bsr     nes_row_far                         | left and right: the tip's 16 pixels, and 16 more from 20 out
        lea     800(%a0),%a0
        btst    #0,%d0
        bne.s   4f
        sub.w   %d4,%d2                         | left: from x - length
        moveq   #16,%d5
        bra.s   5f
4:      lea     160(%a0),%a0
        add.w   %d4,%d2                         | right: from x + length - 8
        subq.w  #8,%d2
        moveq   #-16,%d5
5:      move.w  %d2,%d0
        moveq   #8,%d6
        move.w  %d7,%d1
        add.w   %d1,%d1
        add.w   #18,%d1
        movem.l %d2-%d5/%d7/%a0/%a4,-(%sp)
        bsr     draw_sprite_far
        movem.l (%sp)+,%d2-%d5/%d7/%a0/%a4
        cmp.w   #20,%d4
        bcs.s   6f
        lea     80(%a0),%a0
        move.w  %d2,%d0
        add.w   %d5,%d0
        moveq   #8,%d6
        move.w  %d7,%d1
        add.w   %d1,%d1
        add.w   #19,%d1
        movem.l %d7/%a4,-(%sp)
        bsr     draw_sprite_far
        movem.l (%sp)+,%d7/%a4
6:      moveq   #0,%d3                          | the base's block: 16 lines of its 16 pixels
        move.b  E_Y(%a4),%d3
        subq.w  #2,%d3
        and.w   #0xF0,%d3
        addq.w  #2,%d3
        bsr     nes_row_far
        tst.w   %d3
        bmi.s   8f
        cmp.w   #184,%d3
        bhi.s   8f
        mulu    #LINE,%d3
        moveq   #0,%d0
        move.b  E_X(%a4),%d0
        lsr.w   #4,%d0
        lsl.w   #3,%d0
        add.w   #PF,%d0
        add.l   %d0,%d3
        move.l  V_PWIN(%a5),%a0
        add.l   %d3,%a0
        move.l  V_WIN(%a5),%a1
        add.l   %d3,%a1
        moveq   #15,%d0
7:      move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        lea     LINE-8(%a0),%a0
        lea     LINE-8(%a1),%a1
        dbra    %d0,7b
8:      addq.w  #1,%d7
        cmp.w   #4,%d7
        bne     1b
        rts

| ---- the hammer ($D62C, $909D, $93EF) ---------------------------------------------------------------
| V_HAM ($3C): SELECT (Return) takes the hammer in hand or puts it away while Pit has hammers. In hand it is
| the first arrow's slot: held up beside him, or swung for 16 frames after B ($D3AC; byte 2 counts down).
f_hammer:
        lea     V_ARR(%a5),%a0
        move.b  #0x80,1(%a0)
        tst.b   2(%a0)
        beq.s   2f
        subq.b  #1,2(%a0)                       | $D5EC: swung, 16 to the side he faces
        move.b  PX(%a5),%d0
        tst.b   V_XS+1(%a5)
        bpl.s   1f
        sub.b   #0x10,%d0
        bra.s   11f
1:      add.b   #0x10,%d0
11:     move.b  %d0,3(%a0)
        move.b  PY(%a5),%d0
        subq.b  #8,%d0
        move.b  %d0,(%a0)
        rts
2:      move.b  PX(%a5),%d0                     | $D64D: held up
        tst.b   V_XS+1(%a5)
        bpl.s   3f
        subq.b  #6,%d0
        bra.s   31f
3:      addq.b  #6,%d0
31:     move.b  %d0,3(%a0)
        move.b  PY(%a5),%d0
        sub.b   #0x16,%d0
        move.b  %d0,(%a0)
        rts

| $909D: SELECT with a hammer had: in hand or away (its swing ends); none had: away
f_hamsel:
        tst.b   V_ITEMS+2(%a5)
        beq.s   1f
        btst    #5,V_NEW+1(%a5)
        beq.s   9f
        eor.w   #1,V_HAM(%a5)
        clr.b   V_ARR+2(%a5)
9:      rts
1:      clr.w   V_HAM(%a5)
        rts

| $D3AC: B with the hammer in hand: a swing (not in the aiming poses $0C, $0D). d0 = the pose (kept)
ham_swing:
        move.w  %d0,%d1
        and.w   #0x0F,%d1
        cmp.w   #0x0E,%d1
        bcc.s   1f
        cmp.w   #0x0C,%d1
        bcc.s   9f
1:      move.b  #0x10,V_ARR+2(%a5)
        snd     1,0x40
9:      rts

| $D9E1: the hammer against the enemy at a2: only on the frame its swing is at 4; a hit uses the hammer up
| ($DA0D). Z set on a hit, a0 the hammer's slot.
ham_hit:
        cmp.b   #4,V_ARR+2(%a5)
        bne.s   8f
        lea     V_ARR(%a5),%a0
        bsr     arrow_hit_far
        bne.s   8f
        bsr.s   ham_used
        moveq   #0,%d0
        rts
8:      moveq   #1,%d0
        rts
ham_used:                                       | $DA0D
        subq.b  #1,V_ITEMS+2(%a5)
        bgt.s   9f
        clr.b   V_ITEMS+2(%a5)
        clr.w   V_HAM(%a5)
9:      rts

| $93EF: the hammer in the first half of its swing on a statue ($6A-$6D at the slot's (y + 6, x + 4)): the
| statue goes from the map and the picture, a hammer is used up, and slot $A0 gets what was in it: $6A, $6B
| a centurion ($80), $6C a drink ($90), $6D a thief ($A0), who takes 10 hearts.
f_statue:
        tst.w   V_HAM(%a5)
        beq     9f
        move.b  V_ARR+2(%a5),%d0
        beq     9f
        cmp.b   #8,%d0
        bcc     9f
        moveq   #0,%d0
        move.b  V_ARR(%a5),%d0
        addq.b  #6,%d0
        add.w   V_CAM(%a5),%d0
        lsr.w   #4,%d0
        cmp.w   V_SROWS(%a5),%d0
        bcc     9f
        move.w  %d0,%d3                         | the row
        lsl.w   #4,%d0
        moveq   #0,%d1
        move.b  V_ARR+3(%a5),%d1
        addq.b  #4,%d1
        lsr.b   #4,%d1
        add.w   %d1,%d0
        move.l  V_SCOLL(%a5),%a0
        add.w   %d0,%a0
        move.b  (%a0),%d1
        move.w  #0x80,%d2
        cmp.b   #0x6A,%d1
        beq.s   1f
        cmp.b   #0x6B,%d1
        beq.s   1f
        move.w  #0x90,%d2
        cmp.b   #0x6C,%d1
        beq.s   1f
        move.w  #0xA0,%d2
        cmp.b   #0x6D,%d1
        bne.s   9f
        sub.w   #10,V_HEARTS(%a5)               | $9431
        bcc.s   1f
        clr.w   V_HEARTS(%a5)
1:      clr.b   (%a0)                           | $944D
        move.l  V_FPACK(%a5),%a0
        move.b  FH_BLANK+1(%a0),%d1
        move.l  V_SGFX(%a5),%a0
        move.b  %d1,0(%a0,%d0.w)
        move.w  %d3,V_FRDROW(%a5)               | (fort_show draws the row again)
        move.w  #3,V_FRD(%a5)
        lea     V_LAIR+64(%a5),%a2              | $9465
        move.b  %d2,E_FL(%a2)
        move.b  #0x18,6(%a2)
        addq.w  #1,V_CENT(%a5)
        move.b  V_ARR(%a5),%d0
        addq.b  #4,%d0
        move.b  %d0,E_Y(%a2)
        move.b  V_ARR+3(%a5),E_X(%a2)
        move.b  #0xA5,%d0
        tst.b   E_X(%a2)
        bpl.s   2f
        move.b  #0xAA,%d0
2:      move.b  %d0,E_TG(%a2)
        snd     0,0x20                          | $941A
        bra     ham_used                        | $DA0D
9:      rts

| $94AB: slot $A0, what came out of a statue: a puff for 24 frames ($4B, $5A, $4A), then the centurion
| flies up and away (poses $64-$67), the drink waits for Pit (pose $36: his health is 7 then), the thief
| flies off (pose $3A). Gone above line 4.
f_cent:
        lea     V_LAIR+64(%a5),%a2
        lea     V_LPIC+16(%a5),%a3
        tst.b   E_FL(%a2)
        beq.s   9f
        cmp.b   #4,E_Y(%a2)
        bcc.s   1f
0:      move.w  #0xFFFF,(%a3)
        bra     f_gone
1:      move.b  6(%a2),%d0
        beq.s   3f
        subq.b  #1,6(%a2)
        moveq   #17,%d1                         | $4B (pose $30)
        cmp.b   #0x10,%d0
        bcc.s   2f
        moveq   #16,%d1                         | $5A
        cmp.b   #8,%d0
        bcc.s   2f
        moveq   #15,%d1                         | $4A
2:      move.b  #0xFE,(%a3)
        tst.b   %d1                             | (a pose of $C4CD is a line higher than the puff: $FB)
        bpl.s   21f
        move.b  #0xFB,(%a3)
21:     move.b  %d1,1(%a3)
        move.b  E_X(%a2),%d0
        subq.b  #4,%d0
        move.b  %d0,2(%a3)
9:      rts
3:      move.b  E_FL(%a2),%d0
        and.b   #0x30,%d0
        cmp.b   #0x10,%d0
        bne.s   4f
        bsr     heart_taken_far                     | $948F
        bne.s   31f
        move.w  #7,V_HEALTH(%a5)
        bra.s   0b
31:     moveq   #18,%d1
        bra.s   6f
4:      move.b  #0xA7,%d1                       | $951B
        tst.b   E_X(%a2)
        bpl.s   41f
        move.b  #0xA8,%d1
41:     move.b  %d1,E_TG(%a2)
        move.w  %d0,-(%sp)
        bsr     move_obj_far                        | $DBF8
        move.w  (%sp)+,%d0
        moveq   #19,%d1
        cmp.b   #0x20,%d0
        beq.s   6f
        moveq   #14,%d1                         | $94D1: +2 with frame counter bit 3 clear, +1 not going left
        btst    #3,FC(%a5)
        bne.s   5f
        addq.b  #2,%d1
5:      tst.b   E_VX(%a2)
        bmi.s   6f
        addq.b  #1,%d1
6:      or.b    #0x80,%d1
        bra.s   2b

| ---- the map ($89CE) --------------------------------------------------------------------------------
| In its room ($71BB) until Pit takes it ($013D). V_MAPO: its y (0 not there), x.
f_map:
        tst.b   V_MAPO(%a5)
        bne.s   1f
        tst.b   V_MAPT(%a5)
        bne.s   9f
        move.l  V_FPACK(%a5),%a0                | ($71BB, $71BC)
        move.b  FH_MAP(%a0),%d0
        and.w   #0x3F,%d0
        cmp.w   V_ROOM(%a5),%d0
        bne.s   9f
        move.b  FH_MAP+1(%a0),%d0
        move.b  %d0,%d1
        and.b   #0xF0,%d0
        lsl.b   #4,%d1
        move.b  %d0,V_MAPO(%a5)
        move.b  %d1,V_MAPO+1(%a5)
9:      rts
1:      move.b  PY(%a5),%d0                     | $D9C2
        sub.b   V_MAPO(%a5),%d0
        bcc.s   2f
        not.b   %d0
2:      cmp.b   #0x0C,%d0
        bcc.s   9b
        move.b  PX(%a5),%d0
        sub.b   V_MAPO+1(%a5),%d0
        bcc.s   3f
        not.b   %d0
3:      cmp.b   #8,%d0
        bcc.s   9b
        st      V_MAPT(%a5)                     | $8A00
        move.b  #1,V_HAVEMAP(%a5)
        snd     1,0x10
        clr.w   V_MAPO(%a5)
        rts

| the map's and the hammer's pictures (slots 37 and 2), after Pit's
draw_fmore:
        tst.b   V_MAPO(%a5)
        beq.s   1f
        moveq   #24,%d0
        moveq   #37,%d1
        move.b  V_MAPO+1(%a5),%d2
        subq.b  #4,%d2
        move.b  V_MAPO(%a5),%d3
        bsr     f_pic16
1:      tst.w   V_HAM(%a5)
        beq.s   9f
        tst.w   V_EGG(%a5)
        bne.s   9f
        moveq   #0,%d3
        move.b  V_ARR(%a5),%d3
        addq.w  #1,%d3
        bsr     nes_row_far
        moveq   #0,%d0
        move.b  V_ARR+3(%a5),%d0
        move.l  V_FPIC(%a5),%a0
        lea     20*160(%a0),%a0
        moveq   #16,%d6
        tst.b   V_ARR+2(%a5)
        beq.s   2f
        lea     2*160(%a0),%a0                  | swung: 8 lines from x (left) or x - 8
        moveq   #8,%d6
        tst.b   V_XS+1(%a5)
        bmi.s   4f
        lea     160(%a0),%a0
        subq.w  #8,%d0
        bra.s   4f
2:      subq.w  #4,%d0                          | held up: 16 lines from x - 4
        tst.b   V_XS+1(%a5)
        bmi.s   4f
        lea     160(%a0),%a0
4:      and.w   #0xFF,%d0
        moveq   #2,%d1
        bra     draw_sprite_far
9:      rts

| picture d0 of V_FPIC (16 x 16) from x d2.b, as an object at line d3.b (its top 7 lines higher), slot d1
f_pic16:
        mulu    #160,%d0
        move.l  V_FPIC(%a5),%a0
        add.l   %d0,%a0
        and.w   #0xFF,%d3
        subq.w  #7,%d3
        bsr     nes_row_far
        moveq   #0,%d0
        move.b  %d2,%d0
        moveq   #16,%d6
        bra     draw_sprite_far

| ---- the status row ($8FF6, $90CA) ------------------------------------------------------------------
| Name table 2's row 26: the hammers from column 3 (only with the hammer in hand), the centurions from
| column 6, the boss's health from column 27; the arrow or the hammer at (24, 195). Drawn where they differ
| from what buffer V_K and the clean copy show (V_FST: three longs), in fort_show.
f_status:
        moveq   #-1,%d0                         | hammers (none shown: $FF), centurions, boss, the icon
        tst.w   V_HAM(%a5)
        beq.s   1f
        move.b  V_ITEMS+2(%a5),%d0
1:      lsl.l   #8,%d0
        move.b  V_CENT+1(%a5),%d0
        lsl.l   #8,%d0
        move.b  V_BOSSHP+1(%a5),%d0
        lsl.l   #8,%d0
        move.b  V_HAM+1(%a5),%d0
        move.l  %d0,%d7
        bsr     fort_bi
        lsl.w   #2,%d0
        lea     V_FST(%a5),%a0
        cmp.l   0(%a0,%d0.w),%d7
        beq.s   2f
        move.l  %d7,0(%a0,%d0.w)
        bsr.s   f_strow
2:      cmp.l   V_FST+12(%a5),%d7
        beq.s   9f
        move.l  %d7,V_FST+12(%a5)
        move.l  V_WIN(%a5),-(%sp)
        move.l  V_PWIN(%a5),V_WIN(%a5)
        bsr.s   f_strow
        move.l  (%sp)+,V_WIN(%a5)
9:      rts
| the row d7 describes into V_WIN
f_strow:
        move.l  %d7,-(%sp)
        move.l  V_WIN(%a5),-(%sp)
        add.l   #2*LINE,V_WIN(%a5)
        lea     V_FSTT(%a5),%a2                 | the hammers
        move.w  #0x1212,(%a2)
        st      2(%a2)
        move.l  4(%sp),%d0
        rol.l   #8,%d0
        cmp.b   #0xFF,%d0
        beq.s   1f
        bsr     f_two
1:      moveq   #26,%d0
        moveq   #3,%d1
        moveq   #1,%d2
        bsr     f_wipe
        bsr     pw_text_far
        lea     V_FSTT(%a5),%a2                 | the centurions
        move.l  4(%sp),%d0
        swap    %d0
        bsr     f_two
        st      2(%a2)
        moveq   #26,%d0
        moveq   #6,%d1
        moveq   #1,%d2
        bsr     f_wipe
        bsr     pw_text_far
        lea     V_FSTT(%a5),%a2                 | the boss's health: three places
        move.l  4(%sp),%d0
        lsr.w   #8,%d0
        and.l   #0xFF,%d0
        divu    #100,%d0
        move.b  %d0,(%a2)+
        bne.s   2f
        move.b  #0x12,-1(%a2)
2:      move.w  %d0,%d1
        swap    %d0
        bsr     f_two
        tst.b   %d1                             | (a 0 after hundreds is shown)
        beq.s   3f
        cmp.b   #0x12,(%a2)
        bne.s   3f
        clr.b   (%a2)
3:      st      2(%a2)
        lea     V_FSTT(%a5),%a2
        moveq   #26,%d0
        moveq   #27,%d1
        moveq   #2,%d2
        bsr     f_wipe
        bsr     pw_text_far
        move.l  (%sp)+,V_WIN(%a5)
        move.l  (%sp)+,%d7
        move.l  V_FPIC(%a5),%a0                 | the icon: 8 x 16 at x 24 (the low bytes of a group's words),
        lea     25*160(%a0),%a0                 | NES lines 195-210
        tst.b   %d7
        beq.s   4f
        lea     160(%a0),%a0
4:      move.l  V_WIN(%a5),%a1
        add.l   #(195-VIEW_TOP)*LINE+PF+8,%a1
        moveq   #15,%d0
5:      addq.w  #2,%a0
        move.b  (%a0),1(%a1)
        move.b  2(%a0),3(%a1)
        move.b  4(%a0),5(%a1)
        move.b  6(%a0),7(%a1)
        addq.w  #8,%a0
        lea     LINE(%a1),%a1
        dbra    %d0,5b
        rts
| d2 + 1 places from NES row d0, column d1 made black in V_WIN (the font is drawn over what is there)
f_wipe: movem.l %d0-%d3/%a0,-(%sp)
1:      move.w  %d0,%d3
        lsl.w   #3,%d3
        sub.w   #VIEW_TOP,%d3
        mulu    #LINE,%d3
        move.l  V_WIN(%a5),%a0
        add.l   %d3,%a0
        move.w  %d1,%d3
        lsr.w   #1,%d3
        lsl.w   #3,%d3
        lea     PF(%a0,%d3.w),%a0
        btst    #0,%d1
        beq.s   2f
        addq.w  #1,%a0
2:      moveq   #7,%d3
3:      clr.b   (%a0)
        clr.b   2(%a0)
        clr.b   4(%a0)
        clr.b   6(%a0)
        lea     LINE(%a0),%a0
        dbra    %d3,3b
        addq.w  #1,%d1
        dbra    %d2,1b
        movem.l (%sp)+,%d0-%d3/%a0
        rts
| d0.b as two places at (a2): the tens blank when 0
f_two:
        and.l   #0xFF,%d0
        divu    #10,%d0
        move.b  %d0,(%a2)
        bne.s   1f
        move.b  #0x12,(%a2)
1:      swap    %d0
        move.b  %d0,1(%a2)
        rts
