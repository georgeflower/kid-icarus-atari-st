| World 3's enemies of its own (bank 3). Its stages run World 1's code (V_W3); the second group's kinds
| that World 1 has not are here, called from group2's slot loop (w3_g2). Pictures are World 3's set of
| spr16_gfx (PICS3.DAT): 46-47 the horned one, 48-49 its orbiters, 50-51 the thief, 52-59 the big flyer
| (four poses, a left 16 and a right 8 pixels each), 60-61 its shot.

| d0 = the slot's kind (a2 = the slot, a3 = its picture, d7 = its number): World 3's own kinds are run
| here and d0 comes back 0; any other comes back as it was, for group2's own.
w3_g2:
        cmp.b   #0x58,%d0
        beq.s   w3_horn
        cmp.b   #0x08,%d0
        beq     w3_orb
        cmp.b   #0x38,%d0
        beq     w3_thief
        cmp.b   #0x60,%d0
        beq     w3_big
        cmp.b   #0x70,%d0
        beq     w3_bshot
        tst.b   %d0
        beq     w3_bhalf
        rts

| $8808: the horned one (type $58), in slot $60 only. 0: placed ($87E9: at (0, $80), target $40, its hit
| points) with three orbiters ($8880); 1: arrows and crystals end it at once ($925A: no hit points), touching
| Pit, up and down ($8859), moving, poses $54/$56 of $C4CD ($8872); 2: the end ($DD9D).
w3_horn:
        moveq   #0,%d0
        tst.w   %d7
        bne.s   9f
        move.w  V_SCROLLED(%a5),%d1             | $85E5
        add.b   %d1,E_Y(%a2)
        cmp.b   #0xF8,E_X(%a2)                  | $DD40
        bcc     g_gone
        cmp.b   #0xF8,E_Y(%a2)
        bcc     g_gone
        move.b  E_FL(%a2),%d1
        and.w   #7,%d1
        beq     hn_place
        cmp.w   #1,%d1
        beq.s   1f
        bsr     dying_noscroll                  | $DD9D
        moveq   #0,%d0
9:      rts
1:      bsr     hit_all                         | $D9C8, $DA1F
        bne.s   2f
        move.b  #0xF8,(%a0)
        and.b   #0xF8,E_FL(%a2)                 | $925A: state 2, timer $FF, the points
        or.b    #2,E_FL(%a2)
        move.b  #0xFF,E_TG(%a2)
        snd     1,0x08
        bsr     score_kill
        moveq   #0,%d0
        rts
2:      bsr     touch_pit                       | $DA41
        bsr     hammer_form                     | $DF9A
        move.b  #0x20,E_TG(%a2)                 | $8859: down, or up from line $30 on odd stretches of 32
        btst    #5,FC(%a5)
        beq.s   3f
        cmp.b   #0x30,E_Y(%a2)
        bcs.s   3f
        move.b  #0xD0,E_TG(%a2)
3:      bsr     move_obj                        | $DBF8
        moveq   #46,%d1                         | $8872: pose $54, or $56 with frame counter bit 3 clear
        btst    #3,FC(%a5)
        bne.s   4f
        moveq   #47,%d1
4:      move.b  #0xFC,(%a3)
        move.b  %d1,1(%a3)
        move.b  E_X(%a2),%d1
        subq.b  #4,%d1
        move.b  %d1,2(%a3)
        moveq   #0,%d0
        rts
hn_place:
        move.b  #0x40,E_TG(%a2)                 | $87E9
        move.b  #0x80,E_X(%a2)
        clr.b   E_Y(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        bsr.s   w3_hp_set
        addq.b  #1,E_FL(%a2)
        move.l  %a2,-(%sp)                      | $8880: three orbiters (type $08) in the other slots
        lea     16(%a2),%a2
        moveq   #9,%d1
        move.b  #0x7C,%d2
        moveq   #0,%d3
        bsr.s   hn_orb
        moveq   #0x0A,%d1
        move.b  #0x7C,%d2
        moveq   #0,%d3
        bsr.s   hn_orb
        moveq   #9,%d1
        move.b  #0xFC,%d2
        moveq   #0x20,%d3
        bsr.s   hn_orb
        move.l  (%sp)+,%a2
        moveq   #0,%d0
        rts
hn_orb:                                         | $88C3: flags d1, x speed d2, x the horned one's + d3
        move.b  %d1,E_FL(%a2)
        clr.b   E_Y(%a2)
        clr.b   E_TG(%a2)
        clr.b   E_VY(%a2)
        move.b  %d2,E_VX(%a2)
        move.b  V_G2+E_X(%a5),%d0
        add.b   %d3,%d0
        move.b  %d0,E_X(%a2)
        bsr.s   w3_hp_set
        lea     16(%a2),%a2
        rts

| $855D: the slot's hit points by its type ($7939), its flash timer cleared
w3_hp_set:
        moveq   #0,%d0
        move.b  E_FL(%a2),%d0
        lsr.b   #3,%d0
        far     w3_hp,%a0
        move.b  0(%a0,%d0.w),G_HP(%a2)
        clr.b   G_FL(%a2)
        rts

| $88E1: an orbiter (type $08 in the second group's slots $70-$90): it keeps 2 lines above or below the
| horned one ($0760) while its x speed swings between -128 and 124 by 4 a frame (states 0-3, $8966-$899F;
| a state's last frame does nothing else), hit by arrows and crystals with hit points ($DCE1; no points),
| touching Pit, gone at line $F8 ($88FF), moved across by its speed ($DC01), tile $C8/$C9 ($89BB); 4: the end
| ($DEEA).
w3_orb:
        moveq   #0,%d0
        tst.w   %d7
        beq.s   9f
        move.w  V_SCROLLED(%a5),%d1             | $85E5
        add.b   %d1,E_Y(%a2)
        move.b  E_FL(%a2),%d1
        and.w   #7,%d1
        cmp.w   #4,%d1
        bne.s   1f
        bsr     esamples                        | $DEEA
        bsr     dying_noscroll
        moveq   #0,%d0
9:      rts
1:      move.b  V_G2+E_Y(%a5),%d2
        moveq   #-4,%d3
        moveq   #-2,%d4
        cmp.w   #3,%d1                          | states 0 and 3 above, 1 and 2 below; 0 and 1 slow down
        beq.s   2f
        tst.w   %d1
        beq.s   3f
        moveq   #2,%d4
        cmp.w   #1,%d1
        beq.s   3f
2:      moveq   #4,%d3
3:      add.b   %d4,%d2
        move.b  %d2,E_Y(%a2)
        add.b   %d3,E_VX(%a2)
        smi     %d2                             | the next state when the speed's sign is the one sought
        tst.w   %d1                             | (0: negative; 1: not; 2: not; 3: negative, back to 0)
        beq.s   4f
        cmp.w   #3,%d1
        beq.s   4f
        not.b   %d2
4:      tst.b   %d2
        beq.s   5f
        addq.b  #1,E_FL(%a2)
        cmp.w   #3,%d1
        bne.s   8f
        and.b   #0xF8,E_FL(%a2)
8:      moveq   #0,%d0
        rts
5:      bsr     hit_all                         | $890F: $D9C8, $DA1F
        bne.s   6f
        move.b  #0xF8,(%a0)
        moveq   #0,%d0
        tst.b   G_FL(%a2)                       | $DCE1
        bne.s   9b
        bsr     arrow_power
        sub.b   %d0,G_HP(%a2)
        beq.s   7f
        bcs.s   7f
        move.b  #16,G_FL(%a2)
        moveq   #0,%d0
        rts
7:      and.b   #0xF8,E_FL(%a2)                 | $8934: state 4, timer $FF
        or.b    #4,E_FL(%a2)
        move.b  #0xFF,E_TG(%a2)
        snd     1,0x08
        moveq   #0,%d0
        rts
6:      bsr     touch_pit                       | $DA41
        bsr     hammer_form                     | $DF9D
        moveq   #0,%d0
        cmp.b   #0xF8,E_Y(%a2)                  | $88FF: gone ($DF67)
        bcs.s   1f
        clr.b   E_FL(%a2)
        move.b  #0xF8,E_Y(%a2)
        rts
1:      move.b  E_VX(%a2),%d0                   | $DC01
        lea     E_X(%a2),%a0
        bsr     step_pos
        moveq   #48,%d1                         | $89BB: tile $C8, or $C9 with frame counter bit 3 clear
        btst    #3,FC(%a5)
        bne.s   2f
        moveq   #49,%d1
2:      move.b  #0xFE,(%a3)
        move.b  %d1,1(%a3)
        move.b  E_X(%a2),%d1
        subq.b  #4,%d1
        move.b  %d1,2(%a3)
        tst.b   G_FL(%a2)                       | $DD16
        beq.s   3f
        subq.b  #1,G_FL(%a2)
3:      moveq   #0,%d0
        rts

| $8A02: the thief (type $38), in any of the four slots. 0: it waits for its quarter of the camera's screen
| ($FD & $C0 = slot * $40) and comes at the top (x = frame counter * 16) on solid ground with room in front
| ($8ABB); 1, 2 ($8A21): arrows go without harming it (a crystal's hit: no move that frame), touching Pit
| steals a weapon ($8A52, as World 2's), level with Pit (state 1) it turns to him and runs (state 2, $8A83),
| else it walks as the jumper ($8AF8); poses $63/$65 ($8B89); 3: the end ($DD9D).
w3_thief:
        move.w  V_SCROLLED(%a5),%d1             | $85E5
        add.b   %d1,E_Y(%a2)
        cmp.b   #0xF8,E_X(%a2)                  | $DD40
        bcc     g_gone
        cmp.b   #0xF8,E_Y(%a2)
        bcc     g_gone
        move.b  E_FL(%a2),%d1
        and.w   #7,%d1
        beq     th_wait
        cmp.w   #3,%d1
        bne.s   1f
        bsr     dying_noscroll                  | $DD9D
        moveq   #0,%d0
        rts
1:      bsr     esamples                        | $E0BF
        bsr     hit_all                         | $D9C8, $DA1F
        bne.s   2f
        move.b  #0xF8,(%a0)
        moveq   #0,%d0
        rts
2:      bsr     heart_taken                     | $D9BE
        bne.s   3f
        bsr     w2t_steal                       | $8A52
3:      move.b  E_FL(%a2),%d1                   | $8A83
        and.b   #7,%d1
        cmp.b   #2,%d1
        bcc.s   5f
        move.b  E_Y(%a2),%d0
        sub.b   PY(%a5),%d0
        and.b   #0xF8,%d0
        bne.s   4f
        addq.b  #1,E_FL(%a2)                    | level with Pit: at him ($8AA4)
        move.b  #0x06,E_TG(%a2)
        move.b  E_X(%a2),%d0
        cmp.b   PX(%a5),%d0
        bcs.s   5f
        move.b  #0x0A,E_TG(%a2)
        bra.s   5f
4:      bsr     j_ai                            | $8AF8
5:      bsr     move_obj                        | $DBF8
        moveq   #50,%d1                         | $8B89: pose $63, or $65 with frame counter bit 3 clear
        btst    #3,FC(%a5)
        bne.s   6f
        moveq   #51,%d1
6:      move.b  #0xFC,(%a3)
        move.b  %d1,1(%a3)
        move.b  E_X(%a2),%d1
        subq.b  #4,%d1
        move.b  %d1,2(%a3)
        tst.b   G_FL(%a2)                       | $DD16
        beq.s   7f
        subq.b  #1,G_FL(%a2)
7:      moveq   #0,%d0
        rts
th_wait:
        moveq   #0,%d0
        move.w  %d7,%d1
        lsl.b   #6,%d1
        move.b  %d1,-(%sp)
        bsr     cam_fd
        and.b   #0xC0,%d0
        cmp.b   (%sp)+,%d0
        bne.s   9f
        clr.b   E_Y(%a2)                        | $89E2
        move.b  FC(%a5),%d0
        lsl.b   #4,%d0
        move.b  %d0,E_X(%a2)
        bsr     esamples                        | $E0BF
        cmp.b   #0x40,ES3(%a5)
        bcs.s   9f
        cmp.b   #0x40,ES5(%a5)
        bcc.s   9f
        move.b  #0x02,E_TG(%a2)                 | $89DA
        bsr     w3_hp_set
        addq.b  #1,E_FL(%a2)
9:      moveq   #0,%d0
        rts

| $8B97: the big flyer (type $60) in slot $60, when the four slots got that type: slots $70 and $90 are
| emptied each frame ($8BA6), slot $80 keeps the type and is its one shot ($8C4D). 0 ($8BAF): at (8, $50),
| target $45, state 1; 1 ($8BE8): across between x $30 and $B0, lines $30 and $F0 ($C76D, $C78D), one arrow
| or crystal hit ends it (state 2, timer $FF: no points, no sound), touching Pit, the shot, moving; five
| sprites of $8D72 (pose by frame counter bit 2 and its x speed's sign); 2 ($8C37): the end ($DD9D).
w3_big:
        moveq   #0,%d0
        tst.w   %d7
        bne.s   9f
        clr.b   16+E_FL(%a2)                    | $8BA6
        clr.b   48+E_FL(%a2)
        move.w  V_SCROLLED(%a5),%d1             | $85E5
        add.b   %d1,E_Y(%a2)
        move.b  E_FL(%a2),%d1
        and.w   #7,%d1
        bne.s   1f
        move.b  #0x61,E_FL(%a2)                 | $8BAF
        move.b  #8,E_Y(%a2)
        move.b  #0x45,E_TG(%a2)
        move.b  #0x50,E_X(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
9:      rts
1:      cmp.w   #1,%d1
        beq.s   2f
        bsr     dying_noscroll                  | $8C37: $DD9D
        moveq   #0,%d0
        rts
2:      moveq   #0x30,%d4                       | $8BE8
        move.b  #0xF0,%d5
        move.b  E_TG(%a2),%d0
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcc.s   3f
        move.b  #0xB0,%d3
        bsr     steer_right
        bra.s   4f
3:      moveq   #0x30,%d3
        bsr     steer_left
4:      bsr     hit_all                         | $8C00: $D9C8, $DA1F
        bne.s   5f
        move.b  #0xF8,(%a0)
        addq.b  #1,E_FL(%a2)                    | $8C1C
        move.b  #0xFF,E_TG(%a2)
        moveq   #0,%d0
        rts
5:      bsr     touch_pit                       | $DA41
        bsr.s   bg_shoot                        | $8C4D
        bsr     move_obj                        | $DBF8
        moveq   #0,%d1                          | $8D17: pose 0/1 by frame counter bit 2, +2 going right
        btst    #2,FC(%a5)
        bne.s   6f
        moveq   #1,%d1
6:      tst.b   E_VX(%a2)
        bmi.s   7f
        addq.b  #2,%d1
7:      add.b   %d1,%d1
        add.b   #52,%d1
        move.b  %d1,V_BIGP(%a5)                 | (slot $70's turn draws the right part: w3_bhalf)
        move.b  #0xFE,(%a3)                     | the left 16 pixels from x - 8
        move.b  %d1,1(%a3)
        move.b  E_X(%a2),%d1
        subq.b  #8,%d1
        move.b  %d1,2(%a3)
        moveq   #0,%d0
        rts

| $8C4D: in the frame counter's frame 0 of every 128, slot $80 (still the type $60) takes the flyer's place
| and, if Pit is as far across as down from it (to 4 pixels), flies at him diagonally ($71, direction 4 or $0D)
bg_shoot:
        lea     32(%a2),%a0
        move.b  E_FL(%a0),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x60,%d0
        bne.s   9f
        moveq   #0x7F,%d0
        and.b   FC(%a5),%d0
        bne.s   9f
        move.b  E_Y(%a2),E_Y(%a0)
        move.b  E_X(%a2),E_X(%a0)
        move.b  E_X(%a2),%d0
        sub.b   PX(%a5),%d0
        bcc.s   1f
        not.b   %d0
1:      and.b   #0xFC,%d0
        move.b  E_Y(%a2),%d1
        sub.b   PY(%a5),%d1
        bcc.s   2f
        not.b   %d1
2:      and.b   #0xFC,%d1
        cmp.b   %d0,%d1
        bne.s   9f
        move.b  #0x04,E_TG(%a0)
        move.b  E_X(%a2),%d0
        cmp.b   PX(%a5),%d0
        bcs.s   3f
        move.b  #0x0D,E_TG(%a0)
3:      move.b  #0x71,E_FL(%a0)
9:      rts

| slot $70's turn while the big flyer is in slot $60: its right 8 pixels (from x + 8); this slot's y is
| the flyer's for the drawing (the slot is empty, as on the NES)
w3_bhalf:
        cmp.w   #1,%d7
        bne.s   9f
        lea     -16(%a2),%a0
        cmp.b   #0x61,E_FL(%a0)
        bne.s   9f
        move.b  E_Y(%a0),E_Y(%a2)
        move.b  #0xFE,(%a3)
        move.b  V_BIGP(%a5),%d1
        addq.b  #1,%d1
        move.b  %d1,1(%a3)
        move.b  E_X(%a0),%d1
        addq.b  #8,%d1
        move.b  %d1,2(%a3)
9:      moveq   #0,%d0
        rts

| $8CA1: the big flyer's shot (type $70 in slot $80 only): gone at line $C9, x $E8 or under x $10;
| touching Pit (pushed left), two lines down and two pixels across a frame, tile $A9 ($8D05)
w3_bshot:
        moveq   #0,%d0
        cmp.w   #2,%d7
        bne.s   9f
        cmp.b   #0xC9,E_Y(%a2)
        bcc.s   8f
        move.b  E_X(%a2),%d1
        cmp.b   #0xE8,%d1
        bcc.s   8f
        cmp.b   #0x10,%d1
        bcs.s   8f
        move.w  V_SCROLLED(%a5),%d1             | $85E5
        add.b   %d1,E_Y(%a2)
        bsr     touch_pit                       | $DA41
        addq.b  #2,E_Y(%a2)                     | $8CD8 (going right the tile is mirrored)
        moveq   #61,%d1
        move.b  E_TG(%a2),%d0
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcc.s   1f
        addq.b  #2,E_X(%a2)
        bra.s   2f
1:      subq.b  #2,E_X(%a2)
        moveq   #60,%d1
2:      move.b  #0xFE,(%a3)
        move.b  %d1,1(%a3)
        move.b  E_X(%a2),%d1
        subq.b  #4,%d1
        move.b  %d1,2(%a3)
        moveq   #0,%d0
9:      rts
8:      clr.b   E_FL(%a2)
        move.b  #0xF8,E_Y(%a2)
        moveq   #0,%d0
        rts
