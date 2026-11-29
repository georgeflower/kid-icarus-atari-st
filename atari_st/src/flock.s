| The flock (type $08): four flyers in $07A0-$07BF (V_FLK, 8 bytes each as the walkers) that the jumper's
| probe wakes when it finds Pit ($91F7). Bank 2 $9219 runs them, before the walkers. State 0 waits for its
| own frame, 1 flies across, 2 dives on Pit, 3 is hit (a puff and a heart, as the snakes).

| $91F7: when all four are free, they all get type $08, waiting
wake_flock:
        lea     V_FLK(%a5),%a0
        move.b  E_FL(%a0),%d0
        or.b    8+E_FL(%a0),%d0
        or.b    16+E_FL(%a0),%d0
        or.b    24+E_FL(%a0),%d0
        bne.s   9f
        moveq   #8,%d0
        move.b  %d0,E_FL(%a0)
        move.b  %d0,8+E_FL(%a0)
        move.b  %d0,16+E_FL(%a0)
        move.b  %d0,24+E_FL(%a0)
        snd     5,0x80                          | $9213: their tune
9:      rts

flock:
        moveq   #0,%d7
1:      move.w  %d7,%d0
        lsl.w   #3,%d0
        lea     V_FLK(%a5),%a2
        add.w   %d0,%a2
        lea     V_FSPR(%a5),%a3
        move.w  %d7,%d0
        lsl.w   #2,%d0
        add.w   %d0,%a3
        move.w  #0xFFFF,(%a3)                   | nothing to draw unless set below
        moveq   #-8,%d0
        and.b   E_FL(%a2),%d0
        move.w  %d0,-(%sp)
        bsr.s   flyer
        move.w  (%sp)+,%d0
        cmp.b   #8,%d0                          | $9249: the last of them gone (taken, timed out, or out at
        bne.s   2f                              | an edge): the stage's music again
        lea     V_FLK(%a5),%a0
        move.b  E_FL(%a0),%d0
        or.b    8+E_FL(%a0),%d0
        or.b    16+E_FL(%a0),%d0
        or.b    24+E_FL(%a0),%d0
        bne.s   2f
        bsr     stage_music                     | $CBA8
2:      addq.w  #1,%d7
        cmp.w   #4,%d7
        bne.s   1b
        rts

| a2 = a flyer, a3 = its pictures as a walker's (head, body, head x, body x), d7 = its number
flyer:
        move.b  E_FL(%a2),%d0
        move.b  %d0,%d1
        and.b   #0xF8,%d1
        cmp.b   #0x08,%d1
        bne     9f
        and.w   #7,%d0
        beq     f_wait
        cmp.w   #3,%d0
        beq     dying                           | $9243 + $DEEA: a puff, then a heart
        cmp.b   #0xF0,E_Y(%a2)                  | $9365: gone off the bottom or the right
        bcc     remove
        cmp.b   #0xFC,E_X(%a2)
        bcc     remove
        cmp.w   #2,%d0
        beq     f_dive
        move.b  E_TG(%a2),%d0                   | $925B: across, turning at x $D8 / $28, between
        and.b   #0x0F,%d0                       | 48 lines above and below Pit
        moveq   #0,%d4
        move.b  PY(%a5),%d4
        move.w  %d4,%d5
        sub.b   #0x30,%d4                       | $09
        add.b   #0x30,%d5                       | $0A
        cmp.b   #8,%d0
        bcc.s   1f
        move.b  #0xD8,%d3
        bsr     steer_right                     | $C76D
        move.w  V_FC(%a5),%d0                   | $85ED: on even 256-frame stretches, over Pit: dive
        btst    #8,%d0
        bne      f_move
        move.b  PX(%a5),%d0
        sub.b   E_X(%a2),%d0
        bcc.s   2f
        not.b   %d0
2:      cmp.b   #8,%d0
        bcc      f_move
        and.b   #0xF8,E_FL(%a2)
        or.b    #2,E_FL(%a2)
        bra      f_move
1:      move.b  #0x28,%d3
        bsr     steer_left                      | $C78D
        bra      f_move

| $9313: wait for this flyer's frame (slot * 2 of the frame counter), then start at the top middle
f_wait:
        lea     d_wake(%pc),%a0
        move.b  0(%a0,%d7.w),%d0
        cmp.b   FC(%a5),%d0
        bne.s   9f
        move.b  #8,E_Y(%a2)                     | $8F49
        move.b  #0x80,E_X(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        move.b  #0x44,E_TG(%a2)
        addq.b  #1,E_FL(%a2)
9:      rts
d_wake: .byte   0x40,0x50,0x60,0x70
        .even

| $92DE: dive past Pit, turning 16 pixels beyond him, down to the bottom
f_dive:
        moveq   #0x30,%d4
        move.w  #0xF8,%d5
        move.b  E_TG(%a2),%d0
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcc.s   1f
        move.b  PX(%a5),%d3
        add.b   #0x10,%d3
        bsr     steer_right
        bra      f_move
1:      move.b  PX(%a5),%d3
        sub.b   #0x10,%d3
        bsr     steer_left

| $9274: arrows, Pit, then move and draw
f_move:
        bsr     hit_all         | $D9C8, $DA1F
        bne.s   2f
1:      move.b  #0xF8,(%a0)                     | hit: state 3, timer $FF
        and.b   #0xF8,E_FL(%a2)
        or.b    #3,E_FL(%a2)
        move.b  #0xFF,E_TG(%a2)
        snd     3,0x01                          | $92BA
        bra     score_kill                      | $92B4
2:      move.b  INV(%a5),-(%sp)                 | $DA41: touching Pit ends its frame
        move.b  HEALTH(%a5),-(%sp)
        bsr     touch_pit
        move.b  (%sp)+,%d0
        move.b  (%sp)+,%d1
        cmp.b   HEALTH(%a5),%d0
        bne.s   9f
        cmp.b   INV(%a5),%d1
        bne.s   9f
        tst.w   V_HAMT(%a5)                     | (taken as a hammer: $DA41 comes back with carry clear,
        beq.s   21f                             | and its frame ends as when Pit is hurt)
        tst.b   E_FL(%a2)
        beq.s   9f
21:     moveq   #2,%d1                          | $9285: $DF9A (the hammer in the flock's own pictures)
        bsr     hammer_form2
        move.w  V_SCROLLED(%a5),%d0
        add.b   %d0,E_Y(%a2)
        bsr     move_obj                        | $DBF8
        move.b  #0xFE,(%a3)                     | $9325: one 16 x 16 picture: body $79 at (y, x),
        moveq   #0,%d0                          | head $78 at (y-8, x-2), or mirrored at x+2 going right
        move.b  E_X(%a2),%d1
        subq.b  #2,%d1
        move.b  E_TG(%a2),%d2
        and.b   #0x0F,%d2
        cmp.b   #8,%d2
        bcc.s   3f
        moveq   #1,%d0
        addq.b  #2,%d1
3:      move.b  %d0,1(%a3)
        move.b  %d1,2(%a3)
        moveq   #0x3F,%d0                       | $9291: their wings, every 64 frames
        and.w   V_FC(%a5),%d0
        bne.s   9f
        snd     3,0x01
9:      rts

| $C76D: going right: turn left at x d3; else up or down between lines d4 and d5 ($C7AD)
steer_right:
        cmp.b   E_X(%a2),%d3
        bhi     updown
        and.b   #0xF0,E_TG(%a2)
        or.b    #0x0A,E_TG(%a2)
        rts
| $C78D: going left: turn right below x d3
steer_left:
        cmp.b   E_X(%a2),%d3
        bls     updown
        and.b   #0xF0,E_TG(%a2)
        or.b    #0x05,E_TG(%a2)
        rts
| $C7AD: going down, at line d5 or below turn up ($B); going up, above line d4 turn down ($4)
updown:
        move.b  E_TG(%a2),%d0
        bmi.s   1f
        cmp.b   E_Y(%a2),%d5
        bhi.s   9f
        and.b   #0x0F,%d0
        or.b    #0xB0,%d0
        move.b  %d0,E_TG(%a2)
9:      rts
1:      cmp.b   E_Y(%a2),%d4
        bls.s   9b
        and.b   #0x0F,%d0
        or.b    #0x40,%d0
        move.b  %d0,E_TG(%a2)
        rts

| Draw the flock (save slots 18-25): one 16 x 16 picture a flyer; its end (a puff, a heart) as the walkers'
draw_flock:
        lea     V_FSPR(%a5),%a2
        lea     V_FLK(%a5),%a4
        far     flock_gfx,%a1
        moveq   #18,%d4
        moveq   #8,%d5
        bsr     draw_big
        lea     V_FSPR(%a5),%a0
        lea     V_FLK(%a5),%a1
        moveq   #18,%d0
        bra     draw_group

| Four objects drawn as 16 x 16 pictures where their picture entry (a2, 4 bytes each) is $FE: picture
| number next, then x; from line y - 8. a4 = the objects (d5 bytes apart), a1 = the pictures, d4 = first
| save slot (two per object)
draw_big:
        moveq   #0,%d7
1:      cmp.b   #0xFC,(%a2)                     | ($FC: a picture of $C4CD, a line higher; $FB: a hammer
        beq.s   0f                              | under the harp, 8 lines lower)
        cmp.b   #0xFB,(%a2)
        beq.s   0f
        cmp.b   #0xFE,(%a2)
        bne.s   2f
0:      cmp.w   #16,%d5                         | the second group: after a hit it flashes ($DD16; the NES
        bne.s   3f                              | cycles its palette, the ST blinks every 2 frames)
        tst.b   8(%a4)
        beq.s   3f
        btst    #1,8(%a4)
        bne.s   2f
3:
        moveq   #0,%d0
        move.b  1(%a2),%d0
        mulu    #160,%d0
        move.l  %a1,%a0
        add.w   %d0,%a0
        moveq   #0,%d3
        move.b  E_Y(%a4),%d3
        subq.w  #7,%d3
        cmp.b   #0xFC,(%a2)
        bne.s   0f
        subq.w  #1,%d3
0:      cmp.b   #0xFB,(%a2)
        bne.s   0f
        addq.w  #8,%d3
0:      bsr     nes_row
        moveq   #0,%d0
        move.b  2(%a2),%d0
        moveq   #16,%d6
        move.w  %d7,%d1
        add.w   %d1,%d1
        add.w   %d4,%d1
        movem.l %d4-%d5/%d7/%a1-%a2/%a4,-(%sp)
        bsr     draw_sprite
        movem.l (%sp)+,%d4-%d5/%d7/%a1-%a2/%a4
2:      addq.w  #4,%a2
        add.w   %d5,%a4
        addq.w  #1,%d7
        cmp.w   #4,%d7
        bne.s   1b
        rts
