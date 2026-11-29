| World 1's jumping enemy (type $68): bank 2 $8F09 places it, $8C28 runs it. It uses walker slot 0
| (V_EN: y, flags, target, x, vx, vy, timer, hit points) and the byte after it (slot 1's y) as its flash
| timer, as the NES does with $07C0-$07C8. Two probes (type $70) in the halves of slot 3 fly sideways
| from it: one that reaches Pit sends it running at him. State 0 waits, 1 walks, 2 leaps, 3 is hit.
| Not done yet: its palette flash.

J_T     = 6                             | $0706: the leap's timer
J_HP    = 7                             | $0707: hit points
J_FL    = 8                             | $0708: flash timer after a hit

| $8F09: the stage's table gives this screen a line (high nibble, against the camera's $FD) and an x
| (low nibble); within four lines of it slot 0 becomes the jumper, waiting.
place68:
        lea     V_EN(%a5),%a2
        move.b  E_FL(%a2),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x68,%d0
        beq.s   9f
        bsr     screen_no                       | $04D1
        move.l  V_SJUMP(%a5),%a0
        move.b  0(%a0,%d0.w),%d1
        beq.s   9f
        bsr     cam_fd
        move.b  %d1,%d2
        and.b   #0xF0,%d2
        sub.b   %d0,%d2
        cmp.b   #0xFC,%d2
        bcs.s   9f
        lsl.b   #4,%d1
        move.b  %d1,E_X(%a2)
        move.b  #0x68,E_FL(%a2)
        clr.b   16+E_FL(%a2)
9:      rts

| $8686: the second group's slot 0 becomes a jumper the same way, from $7D05 (nothing else is cleared)
place68_2:
        lea     V_G2(%a5),%a2
        move.b  E_FL(%a2),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x68,%d0
        beq.s   9f
        bsr     screen_no
        move.l  V_SJUMP2(%a5),%a0
        move.b  0(%a0,%d0.w),%d1
        beq.s   9f
        bsr     cam_fd
        move.b  %d1,%d2
        and.b   #0xF0,%d2
        sub.b   %d0,%d2
        cmp.b   #0xFC,%d2
        bcs.s   9f
        lsl.b   #4,%d1
        move.b  %d1,E_X(%a2)
        move.b  #0x68,E_FL(%a2)
9:      rts

| $04D1: the screen at the camera's top, counted from the stage's bottom -> d0.w
screen_no:
        move.w  V_SLINES(%a5),%d0
        subq.w  #1,%d0
        sub.w   V_CAM(%a5),%d0
        ext.l   %d0
        divu    #240,%d0
        rts

| the NES camera's low byte $FD (a line in the screen, counting down) -> d0.b
cam_fd:
        moveq   #0,%d0
        move.w  V_CAM(%a5),%d0
        divu    #240,%d0
        swap    %d0
        rts

| $8C28: run the jumper in walker slot 0 and its probes (slot 3); $8C0A: the one in the second group's
| slot 0, its probes in slot 1's second half. Both use the same code through V_JSLOT, V_JPRB, V_JPP.
jumper:
        lea     V_EN(%a5),%a0
        lea     V_EN+24(%a5),%a1
        lea     V_JPOSE(%a5),%a2
        move.w  #0xC0,V_JADDR(%a5)
        lea     V_ESPR(%a5),%a3                 | its pictures at its end
        bra.s   run_jumper
jumper2:
        lea     V_G2(%a5),%a0
        lea     V_G2+24(%a5),%a1
        lea     V_JPOSE2(%a5),%a2
        move.w  #0x60,V_JADDR(%a5)
        lea     V_G2PIC(%a5),%a3
run_jumper:
        move.l  %a0,V_JSLOT(%a5)
        move.l  %a1,V_JPRB(%a5)
        move.l  %a2,V_JPP(%a5)
        move.w  #0xFFFF,(%a2)                   | nothing to draw unless set below
        move.l  %a0,%a2
        move.b  E_FL(%a2),%d0
        move.b  %d0,%d1
        and.b   #0xF8,%d1
        cmp.b   #0x68,%d1
        bne     9f
        and.w   #7,%d0
        beq.s   1f
        cmp.w   #3,%d0
        beq.s   2f
        bsr     j_alive
        bra.s   3f
1:      bsr     j_wait
        bra.s   3f
2:      bsr     j_hit
3:      bsr     probes_new                      | $8DEE
        move.l  V_JPRB(%a5),%a2
        bsr     probe
        move.l  V_JPRB(%a5),%a2
        addq.w  #4,%a2
        bra     probe
9:      rts

| $8D18: at the top (y 8); it starts when the camera's line is 4 in its block row, with ground under it
| and nothing in front
j_wait:
        move.b  #8,E_Y(%a2)
        bsr     esamples
        cmp.b   #0x40,ES3(%a5)
        bcs.s   9f
        cmp.b   #0x40,ES5(%a5)
        bcc.s   9f
        bsr     cam_fd
        and.b   #0x0F,%d0
        cmp.b   #4,%d0
        bne.s   9f
        move.b  #2,E_TG(%a2)                    | $8BEF
        move.b  #JUMP_HP,J_HP(%a2)              | $8585: $7E20
        clr.b   J_FL(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        clr.b   J_T(%a2)
        clr.b   E_Y(%a2)
        addq.b  #1,E_FL(%a2)
9:      rts

| $8C55: walking (1) and leaping (2)
j_alive:
        bsr     esamples
        move.w  V_SCROLLED(%a5),%d0
        add.b   %d0,E_Y(%a2)
        cmp.b   #0xF8,E_X(%a2)                  | $DD40
        bcc     j_gone
        cmp.b   #0xF8,E_Y(%a2)
        bcc     j_gone
        bsr     hit_arrows6     | $D9F4: an arrow hits it
        bne.s   2f
1:      move.b  #0x0D,E_TG(%a2)                 | $8CF3: it turns to Pit
        move.b  E_X(%a2),%d0
        cmp.b   PX(%a5),%d0
        bcc.s   11f
        move.b  #0x02,E_TG(%a2)
11:     move.b  #0xF8,(%a0)
        bra     j_struck
2:      tst.w   V_HAMT(%a5)                     | $8D58: under the harp it is a hammer too (its own frame
        beq.s   21f                             | ends there, the probes' goes on); gone when the timer
        bsr     hammer_form                     | is at 1
        rts
21:     move.b  E_FL(%a2),%d0
        and.b   #7,%d0
        cmp.b   #2,%d0
        beq     j_leap
        move.b  E_TG(%a2),%d0                   | walking: towards Pit, or idling
        and.b   #0x0F,%d0
        cmp.b   #3,%d0
        bcs.s   4f
        cmp.b   #0x0D,%d0
        bcc.s   4f
        bsr     touch_pit                       | $DA41
        bsr     j_edge                          | $8DA3
        bsr     j_ai                            | $88DF
        bra.s   5f
4:      cmp.b   #4,J_FL(%a2)
        bcc.s   6f
        bsr     j_ai
        bsr     j_turn                          | $8D3B
5:      bsr     move_obj                        | $DBF8
6:      bsr     j_pose                          | $8D72
        tst.b   J_FL(%a2)                       | $8D07
        beq.s   9f
        subq.b  #1,J_FL(%a2)
9:      rts

| $8DC5: the leap: up 4 lines every 16 frames of its timer, else as walking; back to walking at the end
j_leap:
        move.b  J_T(%a2),%d0
        and.b   #0x0F,%d0
        bne.s   1f
        subq.b  #4,E_Y(%a2)
1:      bsr     j_ai
        bsr     move_obj
        bsr     j_pose
        subq.b  #1,J_T(%a2)
        bne.s   9f
        and.b   #0xF8,E_FL(%a2)
        or.b    #1,E_FL(%a2)
9:      rts

| $8CAF: hit by an arrow: while it flashes it takes nothing; else it loses the arrow's strength ($DCE1,
| Pit's strength 0: 1); with none left it goes to state 3 ($DD9D)
j_struck:
        snd     0,0x80
        tst.b   J_FL(%a2)
        bne.s   9f
        bsr     arrow_power                     | $DCE1: by strength
        sub.b   %d0,J_HP(%a2)
        beq.s   1f
        bcs.s   1f
        move.b  #16,J_FL(%a2)
9:      rts
1:      move.b  E_FL(%a2),%d0
        and.b   #0xF8,%d0
        or.b    #3,%d0
        move.b  %d0,E_FL(%a2)
        move.b  #0xFF,E_TG(%a2)
        snd     1,0x08
        bra     score_kill                      | $8CD6

| $8D0C: hit for good: as a snake's end (a puff, then a heart), from the timer in the target byte
j_hit:
        bra     dying

j_gone:                                         | $DD55
        clr.b   E_FL(%a2)
        clr.b   E_TG(%a2)
        clr.b   E_X(%a2)
        clr.b   9(%a2)
        move.b  #0xF8,E_Y(%a2)
        rts

| $8DA3: walking off an edge starts a leap
j_edge:
        move.b  ES3(%a5),%d0
        tst.b   E_VX(%a2)
        bpl.s   1f
        move.b  ES4(%a5),%d0
1:      cmp.b   #0x40,%d0
        bcc.s   9f
        addq.b  #1,E_FL(%a2)
        move.b  #0x80,J_T(%a2)
        snd     3,0x02                          | $8DB7
9:      rts

| $88DF: off a block row or with nothing under it: fall (target $50). Else stop falling; with no x target
| face Pit; walking right or left, turn at the playfield's edge, an edge of the ground or a wall.
j_ai:
        moveq   #0,%d0                          | $D2BF
        move.b  E_Y(%a2),%d0
        add.w   V_CAM(%a5),%d0
        and.w   #0x0C,%d0
        cmp.w   #8,%d0
        bne.s   1f
        cmp.b   #0x40,ES3(%a5)
        bcc.s   2f
        cmp.b   #0x40,ES4(%a5)
        bcc.s   2f
1:      move.b  #0x50,E_TG(%a2)
        rts
2:      move.b  E_TG(%a2),%d0
        and.b   #0x0F,%d0
        bne.s   3f
        move.b  E_X(%a2),%d0                    | $88CF
        cmp.b   PX(%a5),%d0
        bcs.s   right
        bra.s   left
3:      clr.b   E_VY(%a2)
        cmp.b   #8,%d0
        bcc.s   4f
        cmp.b   #0xF0,E_X(%a2)                  | going right
        bcc.s   left
        cmp.b   #0x40,ES3(%a5)
        bcs.s   left
        cmp.b   #0x40,ES5(%a5)
        bcc.s   left
        bra.s   keep
4:      cmp.b   #8,E_X(%a2)                     | going left
        bcs.s   right
        cmp.b   #0x40,ES4(%a5)
        bcs.s   right
        cmp.b   #0x40,ES6(%a5)
        bcc.s   right
keep:   and.b   #0x0F,E_TG(%a2)
        rts
right:  move.b  #0x02,E_TG(%a2)                 | $8925
        clr.b   E_VX(%a2)
        rts
left:   move.b  #0x0D,E_TG(%a2)                 | $894E
        clr.b   E_VX(%a2)
        rts

| $8D3B: for 32 frames of every 256 (offset by the slot's address) it takes a step (speed 4 the way it faces)
j_turn:
        move.b  FC(%a5),%d0
        add.b   V_JADDR+1(%a5),%d0              | + the slot's NES address ($C0 or $60)
        cmp.b   #0x20,%d0
        bcc.s   9f
        move.b  #0xFC,E_VX(%a2)
        move.b  E_TG(%a2),%d0
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcs.s   9f
        move.b  #4,E_VX(%a2)
9:      rts

| $8D72: pose $20 standing, $24/$26 running or leaping (changing every 8 frames); +1 facing right
j_pose:
        moveq   #0x20,%d1
        tst.b   J_T(%a2)
        bne.s   1f
        move.b  E_VX(%a2),%d0
        cmp.b   #0x30,%d0
        bcs.s   2f
        cmp.b   #0xD0,%d0
        bcc.s   2f
1:      moveq   #0x24,%d1
        btst    #3,FC(%a5)
        bne.s   11f
        addq.b  #2,%d1
11:     moveq   #0x1F,%d0                       | $8D8E: its steps, every 32 frames
        and.b   FC(%a5),%d0
        bne.s   2f
        snd     3,0x02
2:      tst.b   E_VX(%a2)
        bmi.s   3f
        addq.b  #1,%d1
3:      move.l  V_JPP(%a5),%a0
        move.b  %d1,1(%a0)
        clr.b   (%a0)
        rts

| $D979 for the arrow at a0: Z set when it hits (|arrow y + 6 - y| < 14, |dx| < 8)
| $D9F4: the same with $D979 (arrows and flames)
hit_arrows6:
        lea     V_ARR(%a5),%a0
        bsr.s   arrow_hit6
        beq.s   9f
        addq.w  #4,%a0
        bsr.s   arrow_hit6
        beq.s   9f
        lea     V_FLM(%a5),%a0
        bsr.s   arrow_hit6
        beq.s   9f
        addq.w  #4,%a0
        bsr.s   arrow_hit6
        beq.s   9f
        bra     hit_crystals                    | $DA1F
9:      rts

arrow_hit6:
        tst.b   1(%a0)
        bpl.s   8f
        move.b  (%a0),%d0
        addq.b  #6,%d0
        sub.b   E_Y(%a2),%d0
        bcc.s   1f
        not.b   %d0
1:      cmp.b   #0x0E,%d0
        bcc.s   8f
        move.b  3(%a0),%d0
        sub.b   E_X(%a2),%d0
        bcc.s   2f
        not.b   %d0
2:      cmp.b   #8,%d0
        bcc.s   8f
        moveq   #0,%d0
        rts
8:      moveq   #1,%d0
        rts

| $8DEE: while the jumper walks, the probes that are not out leave from it (y - 18 and y - 2), the way
| it moves; when it does anything else the first probe goes
probes_new:
        move.l  V_JSLOT(%a5),%a2
        move.l  V_JPRB(%a5),%a1
        cmp.b   #0x69,E_FL(%a2)
        bne.s   p_remove1
        move.b  E_Y(%a2),%d0
        sub.b   #0x12,%d0
        bsr.s   1f
        move.l  V_JPRB(%a5),%a1
        addq.w  #4,%a1
        move.b  E_Y(%a2),%d0
        subq.b  #2,%d0
1:      move.b  1(%a1),%d1
        and.b   #0xF8,%d1
        cmp.b   #0x70,%d1
        beq.s   9f
        move.b  %d0,(%a1)
        move.b  #0x70,1(%a1)
        move.b  E_X(%a2),3(%a1)
        move.b  #4,2(%a1)
        tst.b   E_VX(%a2)
        bpl.s   9f
        move.b  #0x0C,2(%a1)
9:      rts
p_remove1:
        clr.b   1(%a1)
        move.b  #0xF8,(%a1)
        rts

| $8E41: a probe (a2): gone off the side or into a block; one that reaches Pit sends a walking jumper at
| him ($8CDC) and goes; else it moves 4 pixels a frame
probe:
        move.b  1(%a2),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x70,%d0
        bne.s   9f
        cmp.b   #0xF8,3(%a2)
        bcc.s   8f
        move.w  V_SCROLLED(%a5),%d0
        add.b   %d0,(%a2)
        move.b  (%a2),%d2                       | $E06D: the block at (y + 6, x + 4)
        addq.b  #6,%d2
        move.b  3(%a2),%d3
        addq.b  #4,%d3
        bsr     sample_at
        tst.b   %d0
        bne.s   8f
        bsr     near_pit                        | $DB27
        bne.s   2f
        move.l  V_JSLOT(%a5),%a0
        move.b  E_FL(%a0),%d0
        and.b   #7,%d0
        cmp.b   #1,%d0
        bne.s   8f
        bsr     wake_flock                      | $8CDC: $91F7, then at Pit
        move.l  V_JSLOT(%a5),%a0
        move.b  #0x0A,E_TG(%a0)
        move.b  E_X(%a0),%d0
        cmp.b   PX(%a5),%d0
        bcc.s   8f
        move.b  #0x05,E_TG(%a0)
        bra.s   8f
2:      move.b  2(%a2),%d0                      | $8E8C
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcc.s   3f
        addq.b  #4,3(%a2)
        rts
3:      subq.b  #4,3(%a2)
9:      rts
8:      clr.b   1(%a2)                          | $8E7E
        move.b  #0xF8,(%a2)
        rts

| $DB27: Z set when the object at a2 is near Pit (|Pit y - 4 - y| < 15, 7 ducking; |dx| < 8)
near_pit:
        moveq   #0x0F,%d1
        btst    #2,V_HELD+1(%a5)
        beq.s   1f
        moveq   #7,%d1
1:      move.b  PY(%a5),%d0
        subq.b  #4,%d0
        sub.b   (%a2),%d0
        bcc.s   2f
        not.b   %d0
2:      cmp.b   %d1,%d0
        bcc.s   8f
        move.b  PX(%a5),%d0
        sub.b   3(%a2),%d0
        bcc.s   3f
        not.b   %d0
3:      cmp.b   #8,%d0
        bcc.s   8f
        moveq   #0,%d0
        rts
8:      moveq   #1,%d0
        rts

| Draw the jumpers (save slots 12-14 and 34-36): three rows of 16 x 8 from (y - 17, x - 4)
draw_jumper:
        lea     V_EN(%a5),%a3
        move.w  V_JPOSE(%a5),%d4
        moveq   #12,%d7
        bsr.s   1f
        lea     V_G2(%a5),%a3
        move.w  V_JPOSE2(%a5),%d4
        moveq   #34,%d7
1:      tst.w   %d4
        bmi.s   9f
        tst.b   J_FL(%a3)                       | flashing after a hit: blinks every 2 frames
        beq.s   3f
        btst    #1,J_FL(%a3)
        bne.s   9f
3:      move.w  %d7,V_JSAVE(%a5)
        sub.w   #0x20,%d4
        mulu    #3*80,%d4
        far     jumper_gfx,%a4
        add.w   %d4,%a4
2:      move.l  %a4,%a0
        moveq   #0,%d3
        move.b  E_Y(%a3),%d3
        move.w  %d7,%d1
        sub.w   V_JSAVE(%a5),%d1
        lsl.w   #3,%d1
        add.w   %d1,%d3
        sub.w   #16,%d3
        bsr     nes_row
        moveq   #0,%d0
        move.b  E_X(%a3),%d0
        subq.b  #4,%d0
        moveq   #8,%d6
        move.w  %d7,%d1
        movem.l %d7/%a3-%a4,-(%sp)
        bsr     draw_sprite
        movem.l (%sp)+,%d7/%a3-%a4
        lea     80(%a4),%a4
        addq.w  #1,%d7
        move.w  V_JSAVE(%a5),%d0
        addq.w  #3,%d0
        cmp.w   %d0,%d7
        bne.s   2b
9:      rts
        .even
