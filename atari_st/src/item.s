| The stage's item (World 1: bank 2 $8426/$8434; World 2: $A9F9/$AA07; the object slot $50) and the harp's
| effect ($3E, hammer_timer: $DF78, $DF9D, $DA7F).
|
| A table (World 1 $7E07, World 2 $BC2A: how many, then stage, screen, place, kind) is gone through in
| order with the index $A1: an entry the camera has passed is skipped, one ahead is waited for, and when
| the camera is at its screen and line (World 2: its low byte) the item appears at the picture's edge
| (World 1: the top, x = the place's low nibble * 16; World 2: x 0, which is the right edge once the camera
| has moved, y = the place's high nibble * 16). It goes with the camera; off the picture (World 1 y $F8,
| World 2 x under 2) it is gone with the sound of something taken, and the next entry is looked for.
| Pit touching it ($D9C2: within 12 lines and 8 pixels): kind 0, the harp: the timer is $FF; kind 1: 7 health.
|
| The timer ($DF78, at the start of Pit's frame): a sound every 64 frames, one off every second frame.
| While it runs an enemy whose code comes to hammer_form ($DF9D, after touching Pit) is a hammer: it
| sinks a line every 4 frames and its own frame ends there; touching Pit it is taken ($DAD7 in touch_pit:
| a hammer more, up to 99); when the timer reaches 1 it is gone. Crystals do not hit meanwhile ($DA1F).

item_reset:
        move.l  #0x00800000,V_ITEM(%a5)
        clr.w   V_ITEMI(%a5)
        clr.w   V_HAMT(%a5)                     | ($C3D6)
        move.w  #-1,V_ITEMPIC(%a5)
        rts

item_frame:
        move.w  #-1,V_ITEMPIC(%a5)
        lea     V_ITEM(%a5),%a2
        tst.b   1(%a2)
        bpl     9f
        move.w  V_SCROLLED(%a5),%d1
        tst.w   V_W2(%a5)
        bne.s   1f
        add.b   %d1,(%a2)                       | (World 1: down with the camera)
        bra.s   2f
1:      sub.b   %d1,3(%a2)                      | $9F17
2:      moveq   #0x0F,%d0
        and.b   1(%a2),%d0
        bne     it_there
        tst.w   V_W2(%a5)                       | waiting: the table
        bne.s   it_scan2
        bsr     screen_no
        move.w  %d0,%d3
        bsr     cam_fd
        move.b  %d0,%d4
        move.b  V_STAGE+1(%a5),%d2
        far     w1_items,%a0
3:      move.w  V_ITEMI(%a5),%d0                | $8448
        cmp.b   (%a0),%d0
        bcc     it_none
        lsl.w   #2,%d0
        lea     1(%a0,%d0.w),%a1
        move.b  (%a1),%d0
        cmp.b   %d2,%d0
        bcs.s   4f
        bne     9f
        move.b  1(%a1),%d0
        cmp.b   %d3,%d0
        bcs.s   4f
        bne     9f
        moveq   #-16,%d0
        and.b   2(%a1),%d0
        cmp.b   %d4,%d0
        beq.s   5f
        bcs     9f                              | (its line is still above the camera's)
4:      addq.w  #1,V_ITEMI(%a5)
        bra.s   3b
5:      clr.b   (%a2)                           | $847D
        move.b  2(%a1),%d0
        lsl.b   #4,%d0
        move.b  %d0,3(%a2)
        bra.s   it_place
it_scan2:
        bsr     w2_screen
        move.w  %d0,%d3
        move.b  V_CX+1(%a5),%d4                 | $FE
        move.b  V_STAGE+1(%a5),%d2
        subq.b  #4,%d2
        far     w2_items,%a0
3:      move.w  V_ITEMI(%a5),%d0                | $AA18
        cmp.b   (%a0),%d0
        bcc.s   it_none
        lsl.w   #2,%d0
        lea     1(%a0,%d0.w),%a1
        move.b  (%a1),%d0
        cmp.b   %d2,%d0
        bcs.s   4f
        bne.s   9f
        move.b  1(%a1),%d0
        cmp.b   %d3,%d0
        bcs.s   4f
        bne.s   9f
        move.b  2(%a1),%d0
        lsl.b   #4,%d0
        cmp.b   %d4,%d0
        beq.s   5f
        bcc.s   9f                              | (the camera has not come to it)
4:      addq.w  #1,V_ITEMI(%a5)
        bra.s   3b
5:      clr.b   3(%a2)                          | $AA51
        moveq   #-16,%d0
        and.b   2(%a1),%d0
        move.b  %d0,(%a2)
it_place:
        move.b  #0x81,1(%a2)
        move.b  3(%a1),2(%a2)
9:      rts
it_none:
        clr.b   1(%a2)
        rts

it_there:
        tst.w   V_W2(%a5)
        bne.s   1f
        cmp.b   #0xF8,(%a2)                     | $8498
        bcc.s   it_gone
        bra.s   2f
1:      cmp.b   #2,3(%a2)                       | $AA6A
        bcs.s   it_gone
2:      bsr     heart_taken                     | $D9C2
        bne.s   it_show
        tst.b   2(%a2)
        bne.s   3f
        move.w  #0xFF,V_HAMT(%a5)               | the harp
        bra.s   it_gone
3:      addq.b  #7,HEALTH(%a5)                  | the drink
it_gone:
        snd     1,0x10
        move.b  #0x80,1(%a2)
        move.b  #0xF8,(%a2)                     | $DD63
        rts
it_show:
        moveq   #28,%d0                         | the harp, or the drink
        tst.w   V_W2(%a5)
        beq.s   4f
        moveq   #40,%d0
4:      tst.b   2(%a2)
        beq.s   5f
        addq.w  #1,%d0
5:      move.w  %d0,V_ITEMPIC(%a5)
        rts

| the item's picture (save slot 40): 16 x 16 from (y - 7, x - 4), the drink's a line higher ($C4CD)
draw_item:
        move.w  V_ITEMPIC(%a5),%d0
        bmi.s   9f
        far     spr16_gfx,%a0
        tst.w   V_W2(%a5)
        beq.s   1f
        far     w2_spr16-10*160,%a0
1:      mulu    #160,%d0
        add.l   %d0,%a0
        moveq   #0,%d3
        move.b  V_ITEM(%a5),%d3
        subq.w  #7,%d3
        tst.b   V_ITEM+2(%a5)
        beq.s   2f
        subq.w  #1,%d3
2:      bsr     nes_row
        moveq   #0,%d0
        move.b  V_ITEM+3(%a5),%d0
        subq.b  #4,%d0
        moveq   #16,%d6
        moveq   #40,%d1
        bra     draw_sprite
9:      rts

| $DF78: the harp's timer
hamt_tick:
        tst.w   V_HAMT(%a5)
        beq.s   9f
        moveq   #0x3F,%d0
        and.b   FC(%a5),%d0
        bne.s   1f
        snd     3,0x40
1:      btst    #0,FC(%a5)
        bne.s   9f
        subq.w  #1,V_HAMT(%a5)
9:      rts

| $DF9D for the enemy at a2 (a3 = its picture entry): nothing while the timer is 0. With the timer at 1,
| or the enemy off the picture, the enemy is gone ($DFDF) and its frame goes on as the NES's does. Else it
| is shown as a hammer (picture 27, World 2: 39; hammer_form2: d1), sinks a line every fourth frame, and
| its frame ends here: this routine does not come back to its caller.
hammer_form:
        moveq   #27,%d1
        tst.w   V_W2(%a5)
        beq.s   hammer_form2
        moveq   #39,%d1
hammer_form2:
        move.w  V_HAMT(%a5),%d0
        beq.s   9f
        cmp.w   #1,%d0
        beq.s   2f
        cmp.b   #0xF8,E_Y(%a2)
        bcc.s   2f
        addq.l  #4,%sp
        moveq   #3,%d0
        and.b   FC(%a5),%d0
        bne.s   1f
        addq.b  #1,E_Y(%a2)
1:      move.b  #0xFB,(%a3)                     | ($FB: a 16 x 16 picture from y + 1)
        move.b  %d1,1(%a3)
        move.b  E_X(%a2),%d0
        subq.b  #4,%d0
        move.b  %d0,2(%a3)
        rts
2:      clr.b   E_FL(%a2)
        move.b  #0xF8,E_Y(%a2)
9:      rts

| $8110, $ABC9: when the camera has come into another screen (the NES has built one: $5C bit 7), the type
| counters $40 and $41 start again, at the frame's end: a kind is given four times running in each screen.
screen_reset:
        tst.w   V_W2(%a5)
        beq.s   1f
        move.w  V_CX(%a5),%d0
        lsr.w   #8,%d0
        bra.s   2f
1:      bsr     screen_no
2:      move.w  V_LASTSCR(%a5),%d1
        move.w  %d0,V_LASTSCR(%a5)
        tst.w   %d1
        bmi.s   9f
        cmp.w   %d1,%d0
        beq.s   9f
        clr.w   V_TYPECNT(%a5)
        clr.w   V_TYPECNT2(%a5)
9:      rts
