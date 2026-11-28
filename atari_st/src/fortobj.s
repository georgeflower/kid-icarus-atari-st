| The fortress's enemies (bank 5). Eight slots of 16 bytes in V_LAIR, as $0760-$07DF (y, flags, target, x,
| speeds, byte 6 a timer, hit points, flash timer); pictures in V_LPIC, 4 bytes each ($FE, picture, x - 4:
| a picture from $80 up is one of the fortress's in V_FPIC, below that one of spr16_gfx), drawn from line
| y - 7 in save slots 26-33. The room's byte at $712F (V_FKIND) gives its enemies in the high nibble ($82C4
| places them when the room is built, $82EC runs them each frame):
|   1, 2: eight flyers of type $48 or $50, as the enemies' chamber's ($87E5, $8800, $88A7) with hit points
|         ($83CC): poses 4 and 5 of $7254
|   3, 4: four walkers of type $38 or $40 in slots 0-3 ($8605), placed by the low nibble's list at $716F;
|         they walk along ledges and turn at walls and edges ($8669), poses 0-3 and 6-9
|   0, 3, 4: the snakes from the jars ($831C)
| Not done yet: 5 ($88C9), 6 the eggplant wizards ($874E), the centurions
| ($94AB), the map ($89CE), $F the boss. A room's build clears the slots ($EF02).

| $EF02 (a room built): the slots cleared, $F8 in every fourth byte; every sprite hidden ($E293)
fort_clear:
        lea     V_LAIR(%a5),%a0
        moveq   #LAIR_N*4-1,%d0
1:      move.l  #0xF8000000,(%a0)+
        dbra    %d0,1b
        lea     V_LPIC(%a5),%a0
        moveq   #LAIR_N-1,%d0
2:      move.l  #0xFFFF0000,(%a0)+
        dbra    %d0,2b
        lea     V_ESPR(%a5),%a0                 | (the snakes')
        moveq   #3,%d0
3:      move.l  #0xFFFF0000,(%a0)+
        dbra    %d0,3b
        clr.w   V_JAR(%a5)
        rts

| $82C4: the room's enemies placed (the room's last step; the frame after fort_room)
fort_place:
        move.w  V_ROOM(%a5),%d0
        and.w   #0x3F,%d0
        lea     stage_table(%pc),%a0
        add.l   #fort_kinds-stage_table,%a0
        moveq   #0,%d1
        move.b  0(%a0,%d0.w),%d1
        move.w  %d1,V_FKIND(%a5)
        lsr.w   #4,%d1
        lea     V_LAIR(%a5),%a2
        moveq   #0x48,%d0
        cmp.w   #1,%d1
        beq.s   2f
        moveq   #0x50,%d0
        cmp.w   #2,%d1
        beq.s   2f
        moveq   #0x38,%d0                       | $836C
        cmp.w   #3,%d1
        beq.s   4f
        moveq   #0x40,%d0                       | $837B
        cmp.w   #4,%d1
        beq.s   4f
        moveq   #0x68,%d0                       | $8385: slots 0 and 2
        cmp.w   #6,%d1
        bne.s   9f
        move.b  %d0,E_FL(%a2)
        move.b  %d0,32+E_FL(%a2)
9:      rts
2:      moveq   #LAIR_N-1,%d1                   | $87E5: all eight, with hit points ($848B)
3:      move.b  %d0,E_FL(%a2)
        bsr.s   f_hp
        lea     16(%a2),%a2
        dbra    %d1,3b
        rts
4:      moveq   #3,%d1                          | slots 0-3
5:      move.b  %d0,E_FL(%a2)
        lea     16(%a2),%a2
        dbra    %d1,5b
        rts
| $848B: the hit points by type ($7221), no flash
f_hp:
        moveq   #0,%d2
        move.b  E_FL(%a2),%d2
        lsr.b   #3,%d2
        move.l  V_ETAB(%a5),%a0
        move.b  32(%a0,%d2.w),G_HP(%a2)
        clr.b   G_FL(%a2)
        rts

| $82EC: the room's enemies, a frame
fort_objs:
        move.w  V_FKIND(%a5),%d0
        lsr.w   #4,%d0
        subq.w  #1,%d0
        cmp.w   #2,%d0
        bcs     f_flyers                        | 1, 2: $83A7
        subq.w  #2,%d0
        cmp.w   #2,%d0
        bcc.s   1f
        bsr     f_walkers                       | 3, 4: $8363: the walkers, the centurions, the snakes
        bra     f_snakes
1:      cmp.w   #-3,%d0
        beq     f_snakes                        | 0: $8316: the snakes, the centurions
        rts

| $831C: the snakes, type $10, in the 8-byte slots $07C0-$07D8 (V_LAIR + 96; pictures V_ESPR as the stages'
| walkers). While none is there, slot 0 looks for a jar ($8333: at y = the frame counter * 16, Pit's x, the
| sample $04D5 is $6F): its place is kept ($04E0) and all four come ($10); each appears there in its quarter of
| every 256 frames ($855B) and then is a stage's walker ($851C: $8591 is $9017).
f_snakes:
        lea     V_LAIR+96(%a5),%a2
        move.b  E_FL(%a2),%d0
        or.b    8+E_FL(%a2),%d0
        or.b    16+E_FL(%a2),%d0
        or.b    24+E_FL(%a2),%d0
        bne.s   2f
        move.b  FC(%a5),%d0                     | $84E4
        lsl.b   #4,%d0
        move.b  %d0,E_Y(%a2)
        move.b  PX(%a5),E_X(%a2)
        bsr     esamples
        clr.b   V_JAR(%a5)
        cmp.b   #0x6F,ES5(%a5)
        bne.s   9f
        move.b  E_Y(%a2),V_JAR(%a5)
        move.b  E_X(%a2),V_JAR+1(%a5)
        moveq   #3,%d0
1:      move.b  #0x10,E_FL(%a2)
        addq.w  #8,%a2
        dbra    %d0,1b
9:      rts
2:      moveq   #0,%d7                          | $84F4
3:      move.w  %d7,%d0
        lsl.w   #3,%d0
        lea     V_LAIR+96(%a5),%a2
        add.w   %d0,%a2
        move.w  %d7,%d0
        lsl.w   #2,%d0
        lea     V_ESPR(%a5),%a3
        add.w   %d0,%a3
        move.b  E_FL(%a2),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x10,%d0
        bne.s   5f
        movem.l %d7/%a2-%a3,-(%sp)
        moveq   #7,%d0
        and.b   E_FL(%a2),%d0
        bne.s   4f
        bsr.s   f_snake_in
        bra.s   41f
4:      bsr     walker                          | $851C, $DEEA
41:     movem.l (%sp)+,%d7/%a2-%a3
5:      addq.w  #1,%d7
        cmp.w   #4,%d7
        bne.s   3b
        rts
f_snake_in:                                     | $855B: in its quarter of 256 frames, at the jar
        move.w  %d7,%d0
        lsl.b   #6,%d0
        move.b  FC(%a5),%d1
        and.b   #0xC0,%d1
        cmp.b   %d0,%d1
        bne.s   9f
        move.b  V_JAR(%a5),E_Y(%a2)
        move.b  V_JAR+1(%a5),E_X(%a2)
        move.b  #0x11,E_FL(%a2)                 | $84D1
        move.b  #2,E_TG(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
9:      rts

| $83A7: the eight flyers
f_flyers:
        moveq   #0,%d7
1:      move.w  %d7,%d0
        lsl.w   #4,%d0
        lea     V_LAIR(%a5),%a2
        add.w   %d0,%a2
        move.w  %d7,%d0
        lsl.w   #2,%d0
        lea     V_LPIC(%a5),%a3
        add.w   %d0,%a3
        tst.b   E_FL(%a2)
        beq.s   2f
        movem.l %d7/%a2-%a3,-(%sp)
        bsr.s   f_flyer
        movem.l (%sp)+,%d7/%a2-%a3
2:      addq.w  #1,%d7
        cmp.w   #LAIR_N,%d7
        bne.s   1b
        rts
f_flyer:                                        | $83CC
        moveq   #7,%d0
        and.b   E_FL(%a2),%d0
        beq     l_wait                          | $8800 (chamber.s)
        subq.b  #1,%d0
        beq     l_puff                          | $88A7
        subq.b  #1,%d0
        bne     dying_noscroll                  | 3: $DD9D
        bsr     hit_arrows                      | $83E8: $D9C8
        bne.s   3f
        move.b  #0xF8,(%a0)                     | $83FC: the arrow goes
        bra     f_harm                          | $DCE1, $8541
3:      bsr     touch_pit                       | $DA41
        move.b  #0x30,%d4                       | $844A: across x $30-$D0, lines $30-$C0
        move.b  #0xC0,%d5
        move.b  E_TG(%a2),%d0
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcc.s   4f
        move.b  #0xD0,%d3
        bsr     steer_right
        bra.s   5f
4:      move.b  #0x30,%d3
        bsr     steer_left
5:      bsr     move_obj                        | $DBF8
        moveq   #4,%d0                          | $840D: pose 4 for type $48, 5 for $50
        btst    #4,V_FKIND+1(%a5)
        bne     fo_pose
        moveq   #5,%d0
        bra     fo_pose

| $DCE1: an arrow's harm by strength (nothing while it flashes); hit points left: it flashes for 16 frames;
| none: $8541, the end next frame (timer $FF) and its points. Nothing drawn this frame: the NES leaves its
| sprites as they were.
f_harm:
        tst.b   G_FL(%a2)
        bne.s   9f
        bsr     arrow_power
        move.b  G_HP(%a2),%d1
        sub.b   %d0,%d1
        beq.s   1f
        bcs.s   1f
        move.b  %d1,G_HP(%a2)
        move.b  #0x10,G_FL(%a2)
9:      rts
1:      addq.b  #1,E_FL(%a2)
        st      E_TG(%a2)
        bra     score_kill                      | $84A4, $E319, $E328

| $8605: the walkers in slots 0-3 (types $38, $40)
f_walkers:
        moveq   #0,%d7
1:      move.w  %d7,%d0
        lsl.w   #4,%d0
        lea     V_LAIR(%a5),%a2
        add.w   %d0,%a2
        move.w  %d7,%d0
        lsl.w   #2,%d0
        lea     V_LPIC(%a5),%a3
        add.w   %d0,%a3
        move.b  E_FL(%a2),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x38,%d0
        beq.s   3f
        cmp.b   #0x40,%d0
        bne.s   2f
3:      movem.l %d7/%a2-%a3,-(%sp)
        bsr.s   f_walker
        movem.l (%sp)+,%d7/%a2-%a3
2:      addq.w  #1,%d7
        cmp.w   #4,%d7
        bne.s   1b
        rts
f_walker:
        bsr     esamples                        | $E0BF
        moveq   #7,%d0
        and.b   E_FL(%a2),%d0
        beq     f_wplace
        subq.b  #1,%d0
        bne     dying_noscroll                  | 2: $DD9D
        bsr     hit_all                         | $8623: $D9C8, $DA1F
        bne.s   1f
        move.b  #0xF8,(%a0)
        bra     f_harm
1:      bsr     touch_pit                       | $DA41
        bsr     f_wai                           | $8669
        bsr     move_obj                        | $DBF8
        moveq   #0,%d0                          | $86D3: 0-3 for $38, 6-9 for $40
        btst    #4,V_FKIND+1(%a5)
        bne.s   2f
        moveq   #6,%d0
2:      tst.b   E_VX(%a2)                       | +1 not going left
        bmi.s   3f
        addq.b  #1,%d0
3:      btst    #4,FC(%a5)                      | +2 on frames with bit 4 clear
        bne     fo_pose
        addq.b  #2,%d0
| the picture d0 of $7254 at (y - 8, x - 4), blinking while it flashes ($DD16)
fo_pose:
        tst.b   G_FL(%a2)
        beq.s   1f
        subq.b  #1,G_FL(%a2)
        btst    #1,G_FL(%a2)
        bne.s   9f
1:      or.b    #0x80,%d0
        move.b  #0xFE,(%a3)
        move.b  %d0,1(%a3)
        move.b  E_X(%a2),%d0
        subq.b  #4,%d0
        move.b  %d0,2(%a3)
9:      rts

| $8653, $85C1: placed by the room's list ($716F + 4 * the low nibble + slot): target 2, hit points
f_wplace:
        move.b  #2,E_TG(%a2)
        bsr     f_hp
        moveq   #15,%d0
        and.w   V_FKIND(%a5),%d0
        lsl.w   #2,%d0
        add.w   %d7,%d0
        lea     stage_table(%pc),%a0
        add.l   #fort_places-stage_table,%a0
        move.b  0(%a0,%d0.w),%d0
        move.b  %d0,%d1
        and.b   #0xF0,%d1
        move.b  %d1,E_Y(%a2)
        lsl.b   #4,%d0
        move.b  %d0,E_X(%a2)
        addq.b  #1,E_FL(%a2)
        rts

| $8669: not at a block's top line, or nothing under it: falling ($50); else on the ground: going right ($02)
| it turns ($0D) at x $F0, at an edge or a wall, and going left at x 8, an edge or a wall
f_wai:
        move.b  E_Y(%a2),%d0                    | $D2BF: (y + $FD) & $0C = 8 ($FD is $EE here)
        add.b   #0xEE,%d0
        and.b   #0x0C,%d0
        cmp.b   #8,%d0
        bne.s   1f
        cmp.b   #0x40,ES3(%a5)
        bcc.s   2f
        cmp.b   #0x40,ES4(%a5)
        bcc.s   2f
1:      move.b  #0x50,E_TG(%a2)
        rts
2:      clr.b   E_VY(%a2)
        move.b  E_TG(%a2),%d0
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcc.s   5f
        cmp.b   #0xF0,E_X(%a2)                  | going right
        bcc.s   4f
        cmp.b   #0x40,ES3(%a5)
        bcs.s   4f
        cmp.b   #0x40,ES5(%a5)
        bcc.s   4f
3:      move.b  #0x02,E_TG(%a2)
        rts
4:      move.b  #0x0D,E_TG(%a2)
        rts
5:      cmp.b   #0x08,E_X(%a2)                  | going left
        bcs.s   3b
        cmp.b   #0x40,ES4(%a5)
        bcs.s   3b
        cmp.b   #0x40,ES6(%a5)
        bcc.s   3b
        bra.s   4b

| the enemies' pictures (save slots 26-33), the snakes' (4-11)
draw_fort:
        move.w  #8,V_GSTEP(%a5)
        lea     V_ESPR(%a5),%a0
        lea     V_LAIR+96(%a5),%a1
        moveq   #4,%d0
        bsr     draw_group
        lea     V_LPIC(%a5),%a2
        lea     V_LAIR(%a5),%a4
        moveq   #0,%d7
1:      cmp.b   #0xFE,(%a2)
        bne.s   2f
        moveq   #0,%d0
        move.b  1(%a2),%d0
        bmi.s   3f
        mulu    #160,%d0
        lea     spr16_gfx(%pc),%a0
        add.l   %d0,%a0
        bra.s   4f
3:      and.w   #0x7F,%d0
        mulu    #160,%d0
        move.l  V_FPIC(%a5),%a0
        add.l   %d0,%a0
4:      moveq   #0,%d3
        move.b  E_Y(%a4),%d3
        subq.w  #7,%d3
        bsr     nes_row
        moveq   #0,%d0
        move.b  2(%a2),%d0
        moveq   #16,%d6
        moveq   #26,%d1
        add.w   %d7,%d1
        movem.l %d7/%a2/%a4,-(%sp)
        bsr     draw_sprite
        movem.l (%sp)+,%d7/%a2/%a4
2:      addq.w  #4,%a2
        lea     16(%a4),%a4
        addq.w  #1,%d7
        cmp.w   #LAIR_N,%d7
        bne.s   1b
        rts
