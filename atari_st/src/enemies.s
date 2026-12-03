| World 1's walking enemies (the snakes, type $10), as bank 2 $8EBC/$8F72 and the fixed bank's shared
| routines do them. Four slots of 8 bytes (V_EN, as $07C0-$07DF): y, flags (type in the top five bits,
| state in the low three: 0 waiting, 1 alive, 2 hit), target ($0702: wanted y speed in the high nibble, x in
| the low; while hit, the timer), x, vx, vy. Other types (World 1 has more) are not done yet.

E_Y     = 0
E_FL    = 1
E_TG    = 2
E_X     = 3
E_VX    = 4
E_VY    = 5
ES3     = V_ESAMP                       | an enemy's samples ($E08B): below right, below left, right, left
ES4     = V_ESAMP+1
ES5     = V_ESAMP+2
ES6     = V_ESAMP+3
INV     = V_INV+1
HEALTH  = V_HEALTH+1
FC      = V_FC+1

| $8EBC: when all four slots are free, give them the type of the screen at the camera's top ($7D3A); a type
| is given at most four times in a row ($DCD1). Otherwise run each slot.
walkers:
        bsr     place68                         | $8F09
        lea     V_EN(%a5),%a2
        move.b  E_FL(%a2),%d0
        or.b    8+E_FL(%a2),%d0
        or.b    16+E_FL(%a2),%d0
        or.b    24+E_FL(%a2),%d0
        bne.s   5f
        move.w  V_SLINES(%a5),%d0               | $04D1: the screen at the camera's top, from the bottom
        subq.w  #1,%d0
        sub.w   V_CAM(%a5),%d0
        ext.l   %d0
        divu    #240,%d0
        move.l  V_STYPES(%a5),%a0
        move.b  0(%a0,%d0.w),%d0
        lsl.b   #3,%d0
        cmp.b   #0x18,%d0                       | the pop-up: slots 0 and 2
        bne.s   1f
        move.b  %d0,E_FL(%a2)
        move.b  %d0,16+E_FL(%a2)
        rts
1:      cmp.b   #0x68,%d0                       | given elsewhere ($8F09)
        beq.s   9f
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
5:      moveq   #0,%d7                          | $8F61: each slot
6:      move.w  %d7,%d0
        lsl.w   #3,%d0
        lea     V_EN(%a5),%a2
        add.w   %d0,%a2
        lea     V_ESPR(%a5),%a3
        move.w  %d7,%d0
        lsl.w   #2,%d0
        add.w   %d0,%a3
        move.w  #0xFFFF,(%a3)                   | nothing to draw unless set below
        bsr     walker
        addq.w  #1,%d7
        cmp.w   #4,%d7
        bne.s   6b
        bsr     popups                          | $9051
        bra     jumper                          | $8C28

| $E08B: samples at (y-7, x+8) and (y-7, x), and the blocks under them
esamples:
        move.b  E_Y(%a2),%d2
        subq.b  #7,%d2
        move.b  E_X(%a2),%d3
        addq.b  #8,%d3
        bsr     sample_at
        move.b  %d0,ES5(%a5)
        add.b   #16,%d2
        bsr     sample_under
        move.b  %d0,ES3(%a5)
        subq.b  #8,%d3
        bsr     sample_under
        move.b  %d0,ES4(%a5)
        sub.b   #16,%d2
        bsr     sample_at
        move.b  %d0,ES6(%a5)
        rts

| a2 = slot, a3 = its pictures, d7 = slot number (kept)
walker:
        move.b  E_FL(%a2),%d0
        move.b  %d0,%d1
        and.b   #0xF8,%d1
        cmp.b   #0x10,%d1
        bne     9f
        and.b   #7,%d0
        beq     spawn
        cmp.b   #1,%d0
        bne     dying
        bsr     esamples                        | alive
        move.w  V_SCROLLED(%a5),%d0             | $860D
        add.b   %d0,E_Y(%a2)
        cmp.b   #0xF8,E_Y(%a2)
        bcc     remove
walker_live:                                    | (World 2's snakes come in here: w2enemy.s)
        bsr     hit_all         | $D9C8, $DA1F: an arrow hits it
        bne.s   2f
1:      move.b  #0xF8,(%a0)                     | the arrow goes
        move.b  E_FL(%a2),%d0                   | hit: state 2, timer $FF
        and.b   #0xF8,%d0
        or.b    #2,%d0
        move.b  %d0,E_FL(%a2)
        move.b  #0xFF,E_TG(%a2)
        snd     1,0x08
        bra     score_kill                      | $8FC9
2:      bsr     touch_pit                       | $DA41
        bsr     hammer_form                     | $DF9D
        bsr     walk_ai                         | $9017
        bsr     move_obj                        | $DBF8
        moveq   #0,%d0                          | $C7D5: bottom $8C/$8D, top $8A/$8B; the top sways
        btst    #3,FC(%a5)
        bne.s   3f
        moveq   #1,%d0
3:      moveq   #0x0F,%d1                       | $C828: mirrored while it goes right (pictures 11-14)
        and.b   E_TG(%a2),%d1
        cmp.b   #8,%d1
        bcc.s   6f
        add.b   #11,%d0
6:      move.b  %d0,1(%a3)
        addq.b  #2,%d0
        move.b  %d0,(%a3)
        move.b  E_X(%a2),%d1
        move.b  %d1,3(%a3)
        move.b  FC(%a5),%d0
        and.b   #0x0C,%d0
        lsr.b   #2,%d0
        move.b  E_TG(%a2),%d2
        and.b   #0x0F,%d2
        cmp.b   #8,%d2
        bcc.s   4f
        add.b   %d0,%d1
        bra.s   5f
4:      sub.b   %d0,%d1
5:      move.b  %d1,2(%a3)
9:      rts

| $8FDB: a waiting slot tries to appear at the top middle (y 8, x $80) in its quarter of every 256 frames,
| if nothing is there
spawn:
        move.w  %d7,%d0
        lsl.b   #6,%d0
        move.b  FC(%a5),%d1
        and.b   #0xC0,%d1
        cmp.b   %d0,%d1
        bne.s   9f
        move.b  #8,E_Y(%a2)
        move.b  #0x80,E_X(%a2)
        bsr     esamples
        cmp.b   #0x40,ES5(%a5)
        bcc.s   9f
        cmp.b   #0x40,ES3(%a5)
        bcc.s   9f
        move.b  #0x11,E_FL(%a2)
        move.b  #0x02,E_TG(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
9:      rts

remove:                                         | $DF67
        clr.b   E_FL(%a2)
        move.b  #0xF8,E_Y(%a2)
        rts

| $DEEA: hit: a puff for 24 frames, then a heart until the timer runs out or Pit takes it
dying:
        bsr     esamples
        move.w  V_SCROLLED(%a5),%d0
        add.b   %d0,E_Y(%a2)
dying_noscroll:                                 | (for callers that have taken the samples and scrolled)
        cmp.b   #0xF8,E_Y(%a2)                  | $DF56
        bcc     remove
        cmp.b   #0xF8,E_X(%a2)
        bcc     remove
        move.b  E_TG(%a2),%d0
        beq.s   20f
        subq.b  #1,E_TG(%a2)
        move.b  E_FL(%a2),%d1                   | the snakes and the flock end as $DEEA, the others as $DD9D
        and.b   #0xF8,%d1
        cmp.b   #0x10,%d1
        beq.s   10f
        cmp.b   #0x08,%d1
        bne     big_end
10:     move.b  E_X(%a2),%d1
        move.b  %d1,2(%a3)
        move.b  %d1,3(%a3)
        moveq   #4,%d1                          | $4A
        cmp.b   #0xF8,%d0
        bcc.s   1f
        moveq   #5,%d1                          | $5A
        cmp.b   #0xF0,%d0
        bcc.s   1f
        moveq   #6,%d1                          | $4B
        cmp.b   #0xE8,%d0
        bcs.s   2f
1:      move.b  %d1,(%a3)
        move.b  %d1,1(%a3)
        rts
2:      bsr     heart_taken
        bne.s   5f
        moveq   #1,%d1                          | $DF49: a small heart, one
        bra     add_hearts
5:      move.b  #7,(%a3)                        | $27 over $5F
        move.b  #8,1(%a3)
        rts
20:     move.b  E_FL(%a2),%d1                   | the end's time is out: $DD9D's ($DD55) clears x too
        and.b   #0xF8,%d1
        cmp.b   #0x10,%d1
        beq     remove
        cmp.b   #0x08,%d1
        beq     remove
        clr.b   E_X(%a2)
        tst.w   V_W2(%a5)                       | ($DD55 clears $0709,x too: in the walkers' slots the next
        beq     remove                          | slot's type, which is how World 2's pop-up frees the slot
        clr.b   9(%a2)                          | after it)
        bra     remove

| $DD9D: a 16 x 16 puff for 24 frames, then a heart by the type's worth ($7E30: under 3 small, 3-4
| middle, 5 and over big; 0: none, it goes at once)
big_end:
        move.b  #0xFE,(%a3)
        move.b  E_X(%a2),%d1
        subq.b  #4,%d1
        move.b  %d1,2(%a3)
        moveq   #15,%d1                         | pose $32
        cmp.b   #0xF8,%d0
        bcc.s   1f
        moveq   #16,%d1                         | $31
        cmp.b   #0xF0,%d0
        bcc.s   1f
        moveq   #17,%d1                         | $30
        cmp.b   #0xE8,%d0
        bcs.s   2f
1:      move.b  %d1,1(%a3)
        rts
2:      moveq   #0,%d0
        move.b  E_FL(%a2),%d0
        lsr.b   #3,%d0
        move.l  V_ETAB(%a5),%a0
        move.b  0(%a0,%d0.w),%d1
        bne.s   3f
        clr.b   E_TG(%a2)                       | worth nothing: gone next frame
        move.w  #0xFFFF,(%a3)
        rts
3:      moveq   #18,%d0
        cmp.b   #3,%d1
        bcs.s   4f
        moveq   #19,%d0
        cmp.b   #5,%d1
        bcs.s   4f
        moveq   #20,%d0
4:      move.b  %d0,1(%a3)
        move.w  %d1,-(%sp)
        bsr.s   heart_taken
        movem.w (%sp)+,%d1                      | (keeps the flags)
        bne.s   9f
        bsr     add_hearts                      | ($DD55: the slot cleared, x and target too)
        clr.b   E_X(%a2)
        clr.b   E_TG(%a2)
        tst.w   V_W2(%a5)                       | (and $0709,x, as above)
        beq.s   9f
        clr.b   9(%a2)
9:      rts

| $D99B with Pit: Z set when he touches the heart (|dy| < 12, |dx| < 8)
heart_taken:
        move.b  PY(%a5),%d0
        sub.b   E_Y(%a2),%d0
        bcc.s   1f
        not.b   %d0
1:      cmp.b   #0x0C,%d0
        bcc.s   8f
        move.b  PX(%a5),%d0
        sub.b   E_X(%a2),%d0
        bcc.s   2f
        not.b   %d0
2:      cmp.b   #8,%d0
        bcc.s   8f
        moveq   #0,%d0
        rts
8:      moveq   #1,%d0
        rts

| the heart is taken (worth d1, $DE04): hearts get 1, 5 or 10 ($DE79: under 3, 3-4, 5 and over), skill
| the points of the worth ($E328), unless the hearts reach 999 then (held there); the enemy goes
add_hearts:
        snd     1,0x10                          | $DDE3, $DF49
        bsr     remove
        and.w   #0xFF,%d1
        move.w  %d1,-(%sp)
        moveq   #1,%d0
        cmp.b   #3,%d1
        bcs.s   1f
        moveq   #5,%d0
        cmp.b   #5,%d1
        bcs.s   1f
        moveq   #10,%d0
1:      add.w   V_HEARTS(%a5),%d0
        move.w  %d0,V_HEARTS(%a5)
        move.w  (%sp)+,%d1
        cmp.w   #999,%d0
        bcs.s   2f
        move.w  #999,V_HEARTS(%a5)
        rts
2:      move.b  %d1,%d0
        bsr     points
        lea     V_SKILL(%a5),%a0
        bra     add3

| $D9C8: the two arrows, then the two flames of the fire arrows (V_FLM): Z set when one hits the enemy at a2,
| a0 then that one
hit_arrows:
        tst.w   V_HAM(%a5)
        bne     ham_hit_far                         | ($D9E1, fortmore.s)
        lea     V_ARR(%a5),%a0
        bsr.s   arrow_hit
        beq.s   9f
        addq.w  #4,%a0
        bsr.s   arrow_hit
        beq.s   9f
        btst    #0,V_WON(%a5)                   | (no flames without the fire arrows)
        beq.s   8f
        lea     V_FLM(%a5),%a0
        bsr.s   arrow_hit
        beq.s   9f
        addq.w  #4,%a0
        bsr.s   arrow_hit
9:      rts
8:      moveq   #1,%d0
        rts
| ... and then the crystals ($DA1F): a crystal is not used up (a0 = V_DUMMY then)
hit_all:
        bsr.s   hit_arrows
        beq.s   9b
hit_crystals:
        btst    #2,V_WON(%a5)                   | (none without the crystals)
        beq.s   8b
        tst.w   V_HAMT(%a5)                     | ($DA1F: nor under the harp)
        bne.s   8b
        lea     V_CRY(%a5),%a0
        bsr.s   arrow_hit
        beq.s   1f
        addq.w  #4,%a0
        bsr.s   arrow_hit
        bne.s   9b
1:      lea     V_DUMMY(%a5),%a0
        moveq   #0,%d0
        rts

| $D994 for the arrow at a0 against the enemy at a2: Z set when it hits (|dy| < 12, |dx| < 8, with the
| NES's one-off absolute value)
arrow_hit:
        tst.b   1(%a0)
        bpl.s   8f
        move.b  (%a0),%d0
        sub.b   E_Y(%a2),%d0
        bcc.s   1f
        not.b   %d0
1:      cmp.b   #0x0C,%d0
        bcc.s   8f
        move.b  3(%a0),%d0
        sub.b   E_X(%a2),%d0
        bcc.s   2f
        not.b   %d0
2:      cmp.b   #8,%d0
        bcc.s   8f
        moveq   #0,%d0                          | Z
        rts
8:      moveq   #1,%d0
        rts

| $DA41: touching Pit hurts him (unless he is still flashing): Pit is pushed 4 pixels left, the enemy right; it
| stops, Pit flashes for 127 frames and loses the type's damage ($7E40)
touch_pit:
        tst.b   INV(%a5)
        bne     9f
        tst.w   V_PITDEAD(%a5)                  | ($DA4C: not once he is dying)
        bne     9f
        moveq   #0x0F,%d1                       | $DA30: less height while ducking
        btst    #2,V_HELD+1(%a5)
        beq.s   1f
        moveq   #7,%d1
1:      move.b  PY(%a5),%d0
        subq.b  #4,%d0
        sub.b   E_Y(%a2),%d0
        bcc.s   2f
        not.b   %d0
2:      cmp.b   %d1,%d0
        bcc     9f
        move.b  PX(%a5),%d0
        sub.b   E_X(%a2),%d0
        bcc.s   3f
        not.b   %d0
3:      cmp.b   #8,%d0
        bcc     9f
        tst.w   V_HAMT(%a5)                     | $DA7F: under the harp the enemy is taken as a hammer
        beq.s   4f                              | ($DAD7, $EAFE: up to 99, the points of 1 to skill)
        move.b  #0xF8,E_Y(%a2)
        clr.b   E_FL(%a2)
        snd     1,0x10
        cmp.b   #0x63,V_ITEMS+2(%a5)
        bcc     9f
        addq.b  #1,V_ITEMS+2(%a5)
        moveq   #1,%d0
        bsr     points
        lea     V_SKILL(%a5),%a0
        bra     add3
4:      cmp.b   #0x0C,PX(%a5)                   | $DB86: for every enemy slot (below $F0) the NES's
        bcc.s   5f                              | `cpx` leaves carry clear, so Pit always goes left
        move.b  #8,PX(%a5)
        bra.s   6f
5:      subq.b  #4,PX(%a5)
        addq.b  #4,E_X(%a2)
6:      clr.b   E_VX(%a2)
hurt_pit:                                       | $DA8B: hurt without the push (a2: whose damage)
        move.b  #0x7F,INV(%a5)
        snd     1,0x80
        bsr     skill_hurt                      | $DA99
        moveq   #0,%d0                          | $DB4E
        move.b  E_FL(%a2),%d0
        lsr.b   #3,%d0
        move.l  V_ETAB(%a5),%a0
        cmp.b   #16,%d0                         | (the fortress's boss, type $80: its byte after the tables)
        bcs.s   61f
        add.w   #16,%d0
61:     move.b  16(%a0,%d0.w),%d0
        sub.b   %d0,HEALTH(%a5)
        bcc.s   7f
        clr.b   HEALTH(%a5)
7:      bra     health_out

| $DAA1: no health left: a bottle (the water of life) gives 7 again; without one Pit dies
health_out:
        tst.w   V_PITDEAD(%a5)                  | (already on his way out)
        bne.s   9f
        tst.b   HEALTH(%a5)
        bne.s   9f
        moveq   #0x3F,%d0
        and.b   V_ITEMS(%a5),%d0
        beq.s   1f
        subq.b  #1,V_ITEMS(%a5)
        move.b  #7,HEALTH(%a5)
        rts
1:      move.w  #0x20,V_PITDEAD(%a5)            | ($0725: 32 frames still, then the fall: pit_update)
9:      rts

| $9017: off the ground (not lined up with a block row, or nothing under it): fall, drifting towards Pit;
| on the ground: walk, turning at a wall
walk_ai:
        moveq   #0,%d0                          | $D2BF
        move.b  E_Y(%a2),%d0
        add.w   V_CAM(%a5),%d0
        and.w   #0x0C,%d0
        cmp.w   #8,%d0
        bne.s   1f
        cmp.b   #0x40,ES3(%a5)
        bcc.s   3f
1:      move.b  PX(%a5),%d0                     | $9007
        cmp.b   E_X(%a2),%d0
        bcs.s   2f
        move.b  #0x60,E_TG(%a2)
        rts
2:      move.b  #0x6F,E_TG(%a2)
        rts
3:      clr.b   E_VY(%a2)
        move.b  E_TG(%a2),%d0
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcc.s   5f
        cmp.b   #0x40,ES5(%a5)                  | walking right
        bcc.s   6f
4:      move.b  #0x03,E_TG(%a2)
        rts
5:      cmp.b   #0x40,ES6(%a5)                  | walking left
        bcc.s   4b
6:      move.b  #0x0C,E_TG(%a2)
        rts

| $DBF8: speeds move towards the target (y by 8, x by 2 a frame), then the position by the speed ($DC23)
move_obj:
        move.b  E_TG(%a2),%d1
        and.b   #0xF0,%d1
        add.b   #0x80,%d1
        moveq   #8,%d2
        lea     E_VY(%a2),%a0
        bsr.s   speed_step
        move.b  E_TG(%a2),%d1
        lsl.b   #4,%d1
        add.b   #0x80,%d1
        moveq   #2,%d2
        lea     E_VX(%a2),%a0
        bsr.s   speed_step
        move.b  E_VY(%a2),%d0
        lea     E_Y(%a2),%a0
        bsr.s   step_pos
        move.b  E_VX(%a2),%d0
        lea     E_X(%a2),%a0
        bra.s   step_pos

| $DBD9: (a0) moves d2 towards the target d1 (compared with $80 added, low two bits ignored)
speed_step:
        move.b  (%a0),%d0
        add.b   #0x80,%d0
        and.b   #0xFC,%d0
        cmp.b   %d1,%d0
        beq.s   9f
        bcs.s   1f
        sub.b   %d2,(%a0)
        rts
1:      add.b   %d2,(%a0)
9:      rts

| $DC23: (a0) moves by the speed d0: the top four bits pick 1/16 to 4 pixels a frame
step_pos:
        and.b   #0xFC,%d0
        cmp.b   #4,%d0
        bcs.s   9f
        cmp.b   #0xFC,%d0
        bcc.s   9f
        lsr.b   #4,%d0
        and.w   #0x0F,%d0
        move.b  pos_mask(%pc,%d0.w),%d1         | frames to skip (mask on the frame counter)
        beq.s   1f
        and.b   FC(%a5),%d1
        bne.s   9f
1:      move.b  pos_step(%pc,%d0.w),%d1
        add.b   %d1,(%a0)
9:      rts
pos_mask:
        .byte   15,7,3,1,0,0,0,0, 0,0,0,0,1,3,7,15
pos_step:
        .byte   1,1,1,1,1,2,3,4, -4,-3,-2,-1,-1,-1,-1,-1
        .even

| Draw the walkers (slots 4-11, two pictures each): bottom at (y, x), top at (y-8, top x). They are drawn
| after Pit, so where they overlap him they cover him (on the NES Pit is in front).
draw_walkers:
        lea     V_ESPR(%a5),%a2                 | the pop-ups: 16 x 16 pictures
        lea     V_EN(%a5),%a4
        far     spr16_gfx,%a1                   | (the world's own: pics_load)
        moveq   #4,%d4
        moveq   #8,%d5
        bsr     draw_big
        lea     V_ESPR(%a5),%a0
        lea     V_EN(%a5),%a1
        moveq   #4,%d0
| four objects: a0 = their pictures (4 bytes each), a1 = their slots, d0 = first save slot
draw_group:
        move.l  %a0,V_GSPR(%a5)
        move.l  %a1,V_GOBJ(%a5)
        move.w  %d0,V_GSAVE(%a5)
        moveq   #0,%d7
1:      move.w  %d7,%d0
        lsl.w   #2,%d0
        move.l  V_GSPR(%a5),%a2
        add.w   %d0,%a2
        move.w  %d7,%d0
        mulu    V_GSTEP(%a5),%d0
        move.l  V_GOBJ(%a5),%a4
        add.w   %d0,%a4
        moveq   #0,%d0                          | the top picture
        move.b  (%a2),%d0
        cmp.b   #0xFB,%d0                       | none, or drawn otherwise ($FB, $FC, $FD, $FE)
        bcc.s   3f
        moveq   #0,%d3
        move.b  E_Y(%a4),%d3
        subq.w  #7,%d3                          | (y - 8) + 1
        moveq   #0,%d1
        move.b  2(%a2),%d1
        bsr.s   walker_pic
2:      moveq   #0,%d0                          | the bottom picture
        move.b  1(%a2),%d0
        cmp.b   #0xFF,%d0
        beq.s   3f
        moveq   #0,%d3
        move.b  E_Y(%a4),%d3
        addq.w  #1,%d3
        moveq   #0,%d1
        move.b  3(%a2),%d1
        movem.l %d7/%a2/%a4,-(%sp)
        move.w  %d7,%d2
        add.w   %d2,%d2
        add.w   V_GSAVE(%a5),%d2
        addq.w  #1,%d2
        bsr.s   walker_pic2
        movem.l (%sp)+,%d7/%a2/%a4
3:      addq.w  #1,%d7
        cmp.w   #4,%d7
        bne.s   1b
        rts
walker_pic:                                     | d0 picture, d3 NES line, d1 x; slot 2*d7
        movem.l %d7/%a2/%a4,-(%sp)
        move.w  %d7,%d2
        add.w   %d2,%d2
        add.w   V_GSAVE(%a5),%d2
        bsr.s   walker_pic2
        movem.l (%sp)+,%d7/%a2/%a4
        rts
walker_pic2:                                    | d2 = save slot
        mulu    #80,%d0
        far     spr8_gfx,%a0
        add.w   %d0,%a0
walker_pic3:                                    | a0 = the picture
        bsr     nes_row
        move.w  %d1,%d0
        move.w  %d2,%d1
        or.w    #0x80,%d1                       | (8 pixels wide)
        moveq   #8,%d6
        bra     draw_sprite
