| Pit's movement, as the NES does it (fixed bank: samples $DFF0, movement $CFE1 and what it calls;
| bank 2 $9411: the camera). NES labels are in the comments. Bytes keep the NES's 8-bit wrap-around:
| x wraps from one side of the screen to the other, as in the vertical stages.
|
| Map numbers: below $40 empty, $40-$4F a platform (stand on it, jump up through it, drop through it with
| down), $50 and up solid. $70 and up in a head sample lets Pit walk under it.

PX      = V_PX+1                        | the low bytes of the word variables
PY      = V_PY+1
XS      = V_XS+1
YS      = V_YS+1
STATE   = V_ST+1
S3      = V_SAMP                        | $04D3: (y+8, x+8)  under the feet
S4      = V_SAMP+1                      | $04D4: (y+8, x)
S5      = V_SAMP+2                      | $04D5: (y, x+10)   right of the body
S6      = V_SAMP+3                      | $04D6: (y, x-2)    left of the body
S7      = V_SAMP+4                      | $04D7: (y-16, x+7) head, right
S8      = V_SAMP+5                      | $04D8: (y-16, x+1) head, left
S9      = V_SAMP+6                      | $04D9: (y-16, x+4) head, middle
HELD_R  = 0
HELD_L  = 1
HELD_D  = 2
HELD_U  = 3
HELD_B  = 6
HELD_A  = 7
AW      = V_AW+1                        | arrow_wait, $1F

| d0 = map number at Pit + (d2.b, d3.b), 8-bit sums as on the NES
sample:
        add.b   PY(%a5),%d2
        add.b   PX(%a5),%d3
| d0 = the map number under the place sample_at (y - 16, x) reads: the NES reads the next row of its map
| ($E093: ($00),y with y = $10), which is the row below even where y - 16 + 16 passes 255 (an enemy at the
| top samples at y - 7: line 249)
sample_under:
        tst.w   V_W2(%a5)
        beq.s   1f
        cmp.b   #16,%d2
        bcc.s   sample_at
        add.b   #16,%d2
        bra.s   sample_at
1:
        moveq   #0,%d0
        move.b  %d2,%d0
        sub.b   #16,%d0
        add.w   #16,%d0
        bra.s   1f
| d0 = map number at screen (y d2.b, x d3.b) (keeps d2, d3)
sample_at:
        tst.w   V_W2(%a5)                       | (a sideways stage: $AAE1)
        bne     w2_sample
        moveq   #0,%d0
        move.b  %d2,%d0
1:      add.w   V_CAM(%a5),%d0
        move.w  V_CAM(%a5),%d1                  | The NES keeps two screens of the map, the camera's top one
        cmp.w   V_RINGC(%a5),%d1                | and the one below, as a ring of 30 rows ($0500, $05F0, and
        bne.s   5f                              | $06E0 a copy of the first row): a line past them reads the
6:      cmp.w   V_RINGE(%a5),%d0                | ring again, 480 lines up
        bcs.s   4f
        sub.w   #480,%d0
4:      lsr.w   #4,%d0
        cmp.w   V_SROWS(%a5),%d0
        bcc.s   9f
        lsl.w   #4,%d0
        moveq   #0,%d1
        move.b  %d3,%d1
        lsr.b   #4,%d1
        add.w   %d1,%d0
        move.l  V_SCOLL(%a5),%a0
        move.b  0(%a0,%d0.w),%d0
        rts
9:      moveq   #0,%d0                          | below the stage: nothing to stand on
        rts
5:      move.w  %d1,V_RINGC(%a5)                | (the ring's end for this camera, worked out once)
        move.w  #0x7FFF,V_RINGE(%a5)
        tst.w   %d1
        bmi.s   6b
        move.l  %d0,-(%sp)
        moveq   #0,%d0
        move.w  %d1,%d0
        divu    #240,%d0
        mulu    #240,%d0
        add.w   #480,%d0
        move.w  %d0,V_RINGE(%a5)
        move.l  (%sp)+,%d0
        bra.s   6b

take_samples:                                   | $DFF0
        lea     sample_points(%pc),%a2
        lea     V_SAMP(%a5),%a3
        moveq   #6,%d4
1:      move.b  (%a2)+,%d2
        move.b  (%a2)+,%d3
        bsr     sample
        move.b  %d0,(%a3)+
        dbra    %d4,1b
        rts
sample_points:                                  | (dy, dx) for $04D3-$04D9
        .byte   8,8, 8,0, 0,10, 0,-2, -16,7, -16,1, -16,4
        .even

| ---- one frame of Pit ---------------------------------------------------------------------------
pit_update:
        tst.b   V_SKYMODE(%a5)
        beq.s   0f
        move.w  #0xFF,V_FLY(%a5)
0:
        bsr     hamt_tick                       | $CBEE: the harp's timer ($7F09 = $DF78)
        move.w  V_PITDEAD(%a5),%d0              | $CC94: his end: 32 frames still, then down 2 lines a
        beq.s   0f                              | frame to line $F8 (no map), in pose $18 of $C6C5
        bmi.s   9f
        clr.l   V_SAMP(%a5)                     | (no samples: no doors meanwhile)
        clr.l   V_SAMP+4(%a5)
        clr.w   V_HSHIFT(%a5)
        move.w  #POSE_DEATH,V_POSE(%a5)
        subq.w  #1,%d0
        beq.s   1f
        move.w  %d0,V_PITDEAD(%a5)
9:      rts
1:      cmp.b   #0xF8,PY(%a5)
        bcc.s   2f
        addq.b  #2,PY(%a5)
        rts
2:      bsr     feather_start                   | $CCB3: a feather saves him even now
        tst.w   %d0
        bne.s   9b
        move.w  #-1,V_PITDEAD(%a5)              | (else $AB = $40: the frame loop ends the stage)
        rts
0:      cmp.b   #0xE8,PY(%a5)                   | $CBFF: out at the bottom with a feather: it starts ($CCB3)
        bcs.s   0f
        tst.b   V_ITEMS+1(%a5)
        bne     feather_start
0:      moveq   #3,%d0                          | $CC09: he is put back to line 16 when above it (not in
        and.w   V_STAGE(%a5),%d0                | a fortress, which has its own frame: $98B5)
        cmp.w   #3,%d0
        beq.s   pit_body
        cmp.b   #0x10,PY(%a5)
        bcc.s   pit_body
        move.b  #0x10,PY(%a5)
pit_body:
        tst.w   V_FLY(%a5)                      | a feather: flying ($CD76)
        bne     pit_fly
        bsr     take_samples
        bsr     on_platform                     | $E0E3
        bsr     health_tiles                    | $CF9E
        clr.w   V_HSHIFT(%a5)
        tst.w   V_EGG(%a5)                      | ($98CD: an eggplant does not shoot)
        bne.s   2f
        tst.b   AW(%a5)                         | $CF80: B starts a shot (16 frames), or count down
        beq.s   1f
        subq.b  #1,AW(%a5)
        bra.s   2f
1:      btst    #HELD_B,V_NEW+1(%a5)
        beq.s   2f
        move.b  #0x10,AW(%a5)
2:      move.b  STATE(%a5),%d0
        bmi.s   air
        btst    #6,%d0
        bne.s   drop
| on the ground ($CFED)
        bsr     d21d
        bsr     d13e
        tst.w   %d0
        bne.s   9f                              | standing still: done
        move.w  V_FC(%a5),%d0                   | $D302: walking poses 0 2 4 2, +1 facing right
        lsr.w   #2,%d0
        and.w   #3,%d0
        move.b  walk_poses(%pc,%d0.w),%d0
        tst.b   XS(%a5)
        bmi.s   1f
        addq.b  #1,%d0
1:      bsr     pose_select
        bra     d1a1
9:      rts
walk_poses:
        .byte   0,2,4,2

air:                                            | $CFFC
        bsr     d271
        moveq   #8,%d0
        tst.b   YS(%a5)
        bmi.s   1f
        moveq   #0x0E,%d0
1:      tst.b   XS(%a5)
        bmi.s   2f
        addq.b  #1,%d0
2:      bsr     pose_select
        moveq   #2,%d0                          | $D027: the head two pixels ahead
        tst.b   XS(%a5)
        bpl.s   3f
        moveq   #-2,%d0
3:      move.w  %d0,V_HSHIFT(%a5)
        bra.s   d013
drop:                                           | $D01C
        bsr     d271
        move.w  #POSE_DUCK,V_POSE(%a5)
d013:
        bsr     d193
        bsr     d044
        bra     d2d6

| $D318: the pose, unless down (duck, no shot) or up (aiming up) is held; while shooting the pose + $10,
| and on the first frame of a shot the arrow leaves ($D3C4)
pose_select:
        and.w   #0xFF,%d0
        move.w  V_HELD(%a5),%d1
        btst    #HELD_D,%d1
        beq.s   1f
        move.w  #POSE_DUCK,V_POSE(%a5)
        clr.b   AW(%a5)
        rts
1:      btst    #HELD_U,%d1
        beq.s   2f
        and.w   #1,%d0
        or.w    #0x0C,%d0
2:      move.b  AW(%a5),%d1
        beq.s   4f
        cmp.b   #0x10,%d1
        bne.s   3f
        bsr     shoot
        bsr     flame_shoot                     | $D419: the fire arrows' flame
3:      or.w    #0x10,%d0
4:      move.w  %d0,V_POSE(%a5)
        rts

| $D3C4/$D44A: an arrow from a free slot, up for the aiming poses, else to the side Pit faces. Keeps d0.
shoot:
        tst.w   V_HAM(%a5)
        bne     ham_swing_far                       | ($D3AC, fortmore.s)
        lea     V_ARR(%a5),%a0
        tst.b   1(%a0)
        bpl.s   1f
        addq.w  #4,%a0
        tst.b   1(%a0)
        bmi.s   9f
1:      bsr.s   aim_arrow
        tst.b   V_SKYMODE(%a5)
        beq.s   2f
        snd     0,0x02
        bra.s   3f
2:
        snd     0,0x10                          | $D3F4 (the sky world's is another)
3:
        bra     skill_arrow                     | each arrow costs 10 skill
| $D44A, $D407: the arrow at a0 from Pit by pose d0 (kept)
aim_arrow:
        move.b  PX(%a5),%d2
        move.w  %d0,%d1
        and.w   #0x0F,%d1
        cmp.w   #0x0E,%d1
        bcc.s   2f
        cmp.w   #0x0C,%d1
        bcc.s   4f
2:      btst    #0,%d1
        beq.s   3f
        move.b  #0x84,1(%a0)                    | right, from x + 4
        addq.b  #4,%d2
        bra.s   5f
3:      move.b  #0x8C,1(%a0)                    | left
        bra.s   5f
4:      move.b  #0x80,1(%a0)                    | up
5:      move.b  %d2,3(%a0)
        move.b  PY(%a5),%d2
        subq.b  #8,%d2
        move.b  %d2,(%a0)
        move.b  #0x10,2(%a0)                    | range ($D407): 16 frames, $7F with the sacred bow working
        btst    #1,V_WON(%a5)                   | (weapons_on bit 1; not in a chamber of $3A >= $10: the
        beq.s   6f                              | fortress)
        cmp.w   #3,V_STAGE(%a5)
        beq.s   6f
        move.b  #0x7F,2(%a0)
6:      rts
9:      rts

| $D419 (weapons_on bit 0, the fire arrows) on a shot's first frame: a flame in the first free of two
| slots (V_FLM, as $0740/$0744: y, flags, a turn, x), placed by $D482: to the side at Pit's y - 8 (x - 8 to
| the left), or up from y - $18 turned a quarter; the second also aims the second arrow again ($D43F).
| Keeps d0.
flame_shoot:
        btst    #0,V_WON(%a5)
        beq.s   9f
        lea     V_FLM(%a5),%a1
        tst.b   1(%a1)
        bpl.s   1f
        addq.w  #4,%a1
        tst.b   1(%a1)
        bmi.s   9f
        lea     V_ARR+4(%a5),%a0
        bsr     aim_arrow
1:      move.w  %d0,%d1                         | $D482
        and.w   #0x0F,%d1
        move.b  PY(%a5),%d2
        cmp.w   #0x0E,%d1
        bcc.s   2f
        cmp.w   #0x0C,%d1
        bcc.s   4f
2:      subq.b  #8,%d2
        move.b  %d2,(%a1)
        clr.b   2(%a1)
        move.b  PX(%a5),%d2
        btst    #0,%d1
        bne.s   3f
        move.b  #0x8C,1(%a1)                    | left
        subq.b  #8,%d2
        move.b  %d2,3(%a1)
        rts
3:      move.b  #0x84,1(%a1)                    | right
        move.b  %d2,3(%a1)
        rts
4:      sub.b   #0x18,%d2                       | up
        move.b  %d2,(%a1)
        move.b  #0x80,1(%a1)
        move.b  #0x40,2(%a1)
        move.b  PX(%a5),3(%a1)
9:      rts

| $D8EF (weapons_on bit 2, the protective crystals): two crystals (V_CRY, as $0748/$074C: y, flags, angle,
| x) circle Pit, a step of 24 every second frame (`$D948`: (dy, dx) per step), starting 16 above (step 0)
| and 16 below (step 12) him ($D8BF). Without the crystals working they go (`$D514`, with the arrows).
crystals:
        btst    #2,V_WON(%a5)
        beq.s   9f
        lea     V_CRY(%a5),%a2
        tst.b   1(%a2)
        bmi.s   1f
        moveq   #-16,%d1                        | $D8BF: placed; the second then turns as usual
        moveq   #0,%d2
        bsr.s   5f
        addq.w  #4,%a2
        moveq   #16,%d1
        moveq   #12,%d2
        bsr.s   5f
        bra.s   2f
1:      bsr.s   2f
        addq.w  #4,%a2
2:      btst    #0,V_FC+1(%a5)                  | $D90A: odd frames turn
        beq.s   3f
        addq.b  #1,2(%a2)
3:      moveq   #0,%d0
        move.b  2(%a2),%d0
        cmp.b   #0x18,%d0
        bcs.s   4f
        moveq   #0,%d0
        clr.b   2(%a2)
4:      add.w   %d0,%d0
        lea     crystal_steps(%pc),%a0
        move.b  PY(%a5),%d1
        add.b   0(%a0,%d0.w),%d1
        subq.b  #8,%d1
        move.b  %d1,(%a2)
        move.b  PX(%a5),%d1
        add.b   1(%a0,%d0.w),%d1
        move.b  %d1,3(%a2)
9:      rts
5:      add.b   PY(%a5),%d1
        subq.b  #8,%d1
        move.b  %d1,(%a2)
        move.b  %d2,2(%a2)
        move.b  PX(%a5),3(%a2)
        move.b  #0x80,1(%a2)
        rts
crystal_steps:                                  | $D948
        .byte   -16,0, -16,5, -14,8, -12,11, -8,14, -4,16, 0,16, 4,16, 8,14, 12,13, 14,8, 16,4
        .byte   16,0, 15,-5, 14,-8, 11,-11, 8,-14, 4,-15, 0,-16, -5,-15, -8,-14, -12,-11, -14,-8, -16,-4

| $D4DA/$D758: after the arrows: without the fire arrows no flames; else each flame ($D763) goes with its
| arrow, at the edges, and otherwise wiggles ($D838: a turn of four quarters, 4 lines and 2 pixels each, $10 a
| frame) and moves on as its arrow, 3 pixels a frame or 4 with the sacred bow ($D7EA)
flames:
        btst    #2,V_WON(%a5)                   | $D514: no crystals
        bne.s   0f
        move.l  #0xF8000000,V_CRY(%a5)
        move.l  #0xF8000000,V_CRY+4(%a5)
0:      lea     V_FLM(%a5),%a2
        lea     V_ARR(%a5),%a3
        btst    #0,V_WON(%a5)
        bne.s   flame
        bsr.s   8f
        addq.w  #4,%a2
8:      clr.b   1(%a2)                          | ($D51B)
        move.b  #0xF8,(%a2)
        rts
flame:
        bsr.s   1f
        addq.w  #4,%a2
        addq.w  #4,%a3
1:      tst.b   1(%a2)
        bpl.s   9f
        tst.b   1(%a3)
        bpl.s   8b
        cmp.b   #0xF8,3(%a2)
        bcc.s   8b
        cmp.b   #0xF0,(%a2)
        bcc.s   8b
        moveq   #-4,%d1                         | $D838: by the turn's quarter
        moveq   #2,%d2
        move.b  2(%a2),%d0
        cmp.b   #0x40,%d0
        bcs.s   2f
        moveq   #4,%d1
        cmp.b   #0x80,%d0
        bcs.s   2f
        moveq   #-2,%d2
        cmp.b   #0xC0,%d0
        bcs.s   2f
        moveq   #-4,%d1
2:      add.b   %d1,(%a2)
        add.b   %d2,3(%a2)
        add.b   #0x10,2(%a2)
        moveq   #3,%d1                          | $D7EA
        btst    #1,V_WON(%a5)
        beq.s   3f
        moveq   #4,%d1
3:      moveq   #15,%d0
        and.b   1(%a2),%d0
        cmp.b   #3,%d0
        bcs.s   5f
        cmp.b   #7,%d0
        bcs.s   4f
        cmp.b   #0x0B,%d0
        bcs.s   9f
        cmp.b   #0x0E,%d0
        bcc.s   5f
        sub.b   %d1,3(%a2)                      | left
        rts
4:      add.b   %d1,3(%a2)                      | right
        rts
5:      sub.b   %d1,(%a2)                       | up
9:      rts

| $D698/$D6A3: each arrow: gone past the edge, out of range or into a block; else it moves 3 pixels
arrows:
        lea     V_ARR(%a5),%a2
        bsr.s   arrow
        addq.w  #4,%a2
        bsr.s   arrow
        bra     flames
arrow:
        move.b  1(%a2),%d0
        bpl.s   9f
        cmp.b   #0xFC,3(%a2)
        bcc.s   8f
        cmp.b   #0xF0,(%a2)
        bcc.s   8f
        subq.b  #1,2(%a2)
        bmi.s   8f
        tst.b   V_SKYMODE(%a5)
        bne.s   20f
        move.b  (%a2),%d2                       | $E06D: the block at (y + 6, x + 4)
        addq.b  #6,%d2
        move.b  3(%a2),%d3
        addq.b  #4,%d3
        bsr     sample_at
        cmp.b   #0x40,%d0
        bcc.s   8f
20:
        move.b  1(%a2),%d0                      | $D6E3: move
        and.w   #0x0E,%d0
        lea     arrow_steps(%pc),%a0
        btst    #1,V_WON(%a5)                   | the sacred bow: 4 pixels ($D6E3: +$10)
        beq.s   1f
        lea     16(%a0),%a0
1:      move.b  0(%a0,%d0.w),%d1
        add.b   %d1,(%a2)
        move.b  1(%a0,%d0.w),%d1
        add.b   %d1,3(%a2)
9:      rts
8:      clr.b   1(%a2)
        move.b  #0xF8,(%a2)
        rts
arrow_steps:                                    | $D709: (dy, dx) by direction, then the sacred bow's
        .byte   -3,0, -3,3, 0,3, 3,3, 3,0, 3,-3, 0,-3, -3,-3
        .byte   -4,0, -4,4, 0,4, 4,4, 4,0, 4,-4, 0,-4, -4,-4

| $D21D: drop through, jump, or start falling
d21d:
        move.w  V_HELD(%a5),%d1
        btst    #HELD_D,%d1
        bne.s   5f
        btst    #HELD_U,%d1
        bne.s   9f
        cmp.b   #0x40,S3(%a5)
        bcc.s   1f
        cmp.b   #0x40,S4(%a5)
        bcs.s   4f
1:      btst    #HELD_A,V_NEW+1(%a5)            | standing: jump?
        beq.s   9f
        move.b  #0xE5,YS(%a5)
        move.b  #0x80,STATE(%a5)
        snd     1,0x02                          | $D242
        rts
4:      clr.b   YS(%a5)                         | nothing under him: fall
        move.b  #0x80,STATE(%a5)
        rts
5:      cmp.b   #0x50,S3(%a5)                   | $D251: down on a platform: drop through
        bcc.s   9f
        cmp.b   #0x50,S4(%a5)
        bcc.s   9f
        addq.b  #4,PY(%a5)
        clr.b   YS(%a5)
        move.b  #0x40,STATE(%a5)
9:      rts

| $D13E: speed on the ground. d0 = 1 when Pit stands still (the NES leaves early then).
d13e:
        moveq   #-8,%d0                         | ice under him ($48-$4F): $D0C3
        and.b   S3(%a5),%d0
        cmp.b   #0x48,%d0
        beq     d0c3
        moveq   #-8,%d0
        and.b   S4(%a5),%d0
        cmp.b   #0x48,%d0
        beq     d0c3
        move.b  XS(%a5),%d0                     | $D125: keep the speed within -8..8
        bmi.s   1f
        cmp.b   #8,%d0
        bcs.s   2f
        move.b  #8,XS(%a5)
        bra.s   2f
1:      cmp.b   #0xF8,%d0
        bcc.s   2f
        move.b  #0xF8,XS(%a5)
2:      move.w  V_HELD(%a5),%d1
        btst    #HELD_R,%d1
        beq.s   3f
        bsr     d17d
        moveq   #0,%d0
        rts
3:      btst    #HELD_L,%d1
        beq.s   4f
        bsr     d188
        moveq   #0,%d0
        rts
4:      move.b  XS(%a5),%d0
        beq.s   still_right
        cmp.b   #0xFF,%d0
        beq.s   still_left
        cmp.b   #2,%d0
        bcs.s   5f
        cmp.b   #0xFE,%d0
        bcc.s   6f
        tst.b   %d0
        bmi.s   7f
        subq.b  #1,XS(%a5)                      | slowing down
        moveq   #0,%d0
        rts
7:      addq.b  #1,XS(%a5)
        moveq   #0,%d0
        rts
d0e1:
5:      subq.b  #1,XS(%a5)
        bra.s   still_right
d0ed:
6:      addq.b  #1,XS(%a5)
still_left:
        moveq   #6,%d0
        bra.s   still
still_right:
        moveq   #7,%d0
still:  bsr     pose_select                     | $D0E7, then $D19C: the wall push on even frames
        btst    #0,V_FC+1(%a5)
        bne.s   1f
        bsr     d1a1
1:      moveq   #1,%d0
        rts

| $D0C3: on ice the speed goes up to 64 either way, one a frame, and comes down one a frame when nothing is
| held: Pit still moves a pixel a frame, or one every second frame while he slides with a speed under $30,
| so the speed is how long he slides. Held against the way he goes it comes down two a frame, and he is
| shown turned round ($D100, $D11C), moving on even frames.
d0c3:
        move.w  V_HELD(%a5),%d1
        btst    #HELD_R,%d1
        beq.s   2f
        move.b  XS(%a5),%d0                     | $D0F5
        bmi.s   1f
        cmp.b   #0x40,%d0
        bcc.s   0f
        addq.b  #1,XS(%a5)
0:      moveq   #0,%d0
        rts
1:      addq.b  #2,XS(%a5)                      | $D100
        bra.s   8f
2:      btst    #HELD_L,%d1
        beq.s   4f
        move.b  XS(%a5),%d0                     | $D111
        bpl.s   3f
        cmp.b   #0xC0,%d0
        bcs.s   0b
        subq.b  #1,XS(%a5)
        bra.s   0b
3:      subq.b  #2,XS(%a5)                      | $D11C
8:      move.w  V_FC(%a5),%d0                   | $D106: the walking pose of the other side, then $D19C
        lsr.w   #2,%d0
        and.w   #3,%d0
        lea     walk_poses(%pc),%a0
        move.b  0(%a0,%d0.w),%d0
        tst.b   XS(%a5)
        bmi.s   9f
        addq.b  #1,%d0
9:      eor.b   #1,%d0
        bra     still
4:      move.b  XS(%a5),%d0                     | $D0CB: nothing held
        beq     still_right
        cmp.b   #0xFF,%d0
        beq     still_left
        cmp.b   #0x30,%d0
        bcs     d0e1
        cmp.b   #0xD0,%d0
        bcc     d0ed
        tst.b   %d0
        bmi.s   5f
        subq.b  #1,XS(%a5)
        bra.s   0b
5:      addq.b  #1,XS(%a5)
        bra.s   0b

d17d:                                           | speed up to the right
        move.b  XS(%a5),%d0
        bmi.s   1f
        cmp.b   #8,%d0
        bcc.s   2f
1:      addq.b  #1,XS(%a5)
2:      rts
d188:                                           | speed up to the left
        move.b  XS(%a5),%d0
        bpl.s   1f
        cmp.b   #0xF8,%d0
        bcs.s   2f
1:      subq.b  #1,XS(%a5)
2:      rts
d193:                                           | in the air: steer, no slowing down
        move.w  V_HELD(%a5),%d1
        btst    #HELD_R,%d1
        bne.s   d17d
        btst    #HELD_L,%d1
        bne.s   d188
        rts

| $D1A1: walls push Pit out, then walk one pixel (not while aiming up, not when stopped)
d1a1:
        cmp.b   #0x50,S5(%a5)                   | $D090
        bcs.s   1f
        subq.b  #1,PX(%a5)
        bra.s   2f
1:      cmp.b   #0x50,S6(%a5)
        bcs.s   2f
        addq.b  #1,PX(%a5)
2:      btst    #HELD_U,V_HELD+1(%a5)           | aiming up: stand still
        bne.s   9f
        move.b  XS(%a5),%d0
        beq.s   9f
        cmp.b   #0xFF,%d0
        beq.s   9f
        tst.b   %d0
        bmi.s   d1f1
        bra.s   d1bd
9:      rts

d1bd:                                           | one pixel right, if nothing is in the way
        cmp.b   #0x50,S5(%a5)
        bcc.s   9f
        move.b  S7(%a5),%d0
        cmp.b   #0x70,%d0
        bcc.s   1f
        cmp.b   #0x50,%d0
        bcs.s   1f
        btst    #HELD_D,V_HELD+1(%a5)           | a low ceiling: only when ducking
        beq.s   9f
1:      addq.b  #1,PX(%a5)
        bra.s   d1d2
9:      rts
d1f1:                                           | one pixel left
        cmp.b   #0x50,S6(%a5)
        bcc.s   9f
        move.b  S8(%a5),%d0
        cmp.b   #0x70,%d0
        bcc.s   1f
        cmp.b   #0x50,%d0
        bcs.s   2f
        btst    #HELD_D,V_HELD+1(%a5)
        beq.s   9f
        bra.s   1f
2:      tst.w   V_W2(%a5)                       | $D203: a sideways stage has a left edge: not past x 6
        beq.s   1f
        cmp.b   #6,PX(%a5)
        bcs.s   9f
1:      subq.b  #1,PX(%a5)
d1d2:   move.w  V_DOOR(%a5),%d0                 | $D1D2: a step on the ground in a chamber or the score
        or.w    V_NEXT(%a5),%d0                 | corridor ($3A 1-15) sounds every 16 frames
        beq.s   9f
        tst.b   STATE(%a5)
        bne.s   9f
        moveq   #0x0F,%d0
        and.w   V_FC(%a5),%d0
        bne.s   9f
        snd     0,0x08
9:      rts

| $D044: in the air, walls stop Pit; then move by the speed (every other frame below 8)
d044:
        move.b  XS(%a5),%d0
        tst.w   V_W2(%a5)                       | (the walls' own check is the upright stages', $943C; the
        bne.s   5f                              | sideways ones have none: their $7F0F is an rts)
        tst.b   %d0
        bpl.s   3f
        cmp.b   #0x50,S6(%a5)
        bcs.s   1f
        move.b  #0xFF,XS(%a5)
        addq.b  #1,PX(%a5)
        rts
1:      cmp.b   #0x50,S5(%a5)
        bcs.s   5f
        move.b  #0xFF,XS(%a5)
        subq.b  #1,PX(%a5)
        rts
3:      cmp.b   #0x50,S5(%a5)
        bcs.s   4f
        clr.b   XS(%a5)
        subq.b  #1,PX(%a5)
        rts
4:      cmp.b   #0x50,S6(%a5)
        bcs.s   5f
        clr.b   XS(%a5)
        addq.b  #1,PX(%a5)
        rts
5:      cmp.b   #0xFE,%d0
        bcc.s   9f
        cmp.b   #2,%d0
        bcs.s   9f
        cmp.b   #0xF8,%d0
        bcs.s   6f
        btst    #0,V_FC+1(%a5)
        bne.s   9f
        bra     d1f1
6:      cmp.b   #8,%d0
        bcc.s   7f
        btst    #0,V_FC+1(%a5)
        bne.s   9f
        bra     d1bd
7:      tst.b   %d0
        bmi     d1f1
        bra     d1bd
9:      rts

| $D271: the y speed in the air: gravity, bumping the head, landing
d271:
        move.b  YS(%a5),%d0
        bpl.s   5f
        cmp.b   #0x0C,PY(%a5)                   | rising
        bcs.s   2f
        move.b  S9(%a5),%d1
        cmp.b   #0x70,%d1
        bcs.s   3f
        moveq   #0,%d0                          | $D292: under a $70+ block only at some heights
        move.b  PY(%a5),%d0
        addq.w  #8,%d0
        add.w   V_CAM(%a5),%d0
        and.w   #0x0C,%d0
        beq.s   2f
        bra.s   4f
3:      cmp.b   #0x50,%d1
        bcc.s   2f
4:      btst    #HELD_A,V_HELD+1(%a5)           | A held: rise longer
        bne.s   1f
        addq.b  #1,YS(%a5)
1:      addq.b  #1,YS(%a5)
        rts
2:      clr.b   YS(%a5)
        rts
5:      move.b  S3(%a5),%d1                     | falling
        cmp.b   #0xFF,%d1
        beq.s   8f
        cmp.b   #0x40,%d1
        bcc.s   6f
        cmp.b   #0x40,S4(%a5)
        bcs.s   7f
6:      moveq   #0,%d1                          | $D2BF: land only when the feet line up with the block
        move.b  PY(%a5),%d1
        add.w   V_CAM(%a5),%d1
        and.w   #0x0C,%d1
        cmp.w   #8,%d1
        beq.s   8f
7:      cmp.b   #0x60,%d0
        bcc.s   9f
        addq.b  #1,YS(%a5)
9:      rts
8:      clr.b   STATE(%a5)
        clr.b   YS(%a5)
        rts

| $D2D6: move by the y speed: up 1-3 pixels, down 0-3
d2d6:
        move.b  YS(%a5),%d0
        bpl.s   4f
        cmp.b   #0xF8,%d0
        bcc.s   3f
        cmp.b   #0xF0,%d0
        bcc.s   2f
        subq.b  #1,PY(%a5)
2:      subq.b  #1,PY(%a5)
3:      subq.b  #1,PY(%a5)
        rts
4:      cmp.b   #8,%d0
        bcs.s   9f
        cmp.b   #0x10,%d0
        bcs.s   7f
        cmp.b   #0x18,%d0
        bcs.s   6f
        addq.b  #1,PY(%a5)
6:      addq.b  #1,PY(%a5)
7:      addq.b  #1,PY(%a5)
9:      rts

| $CD5C: a door at Pit's side (map number $20-$2F) takes him in (not while flying). The exit door ($29) ends the stage;
| $20-$27 lead to the chambers (bank 6 $8075: V_DOOR = $3B).
doors:
        tst.w   V_FLY(%a5)
        bne     9f
        move.b  S5(%a5),%d0
        move.b  %d0,%d1
        and.b   #0xF0,%d1
        cmp.b   #0x20,%d1
        beq.s   1f
        move.b  S6(%a5),%d0
        move.b  %d0,%d1
        and.b   #0xF0,%d1
        cmp.b   #0x20,%d1
        bne.s   9f
1:      cmp.b   #EXIT_DOOR,%d0
        bne.s   2f
        move.w  #1,V_NEXT(%a5)
9:      rts
2:      cmp.b   #0x28,%d0
        bcc.s   9b
        and.w   #0xFF,%d0
        move.w  %d0,V_DOOR(%a5)
        rts

| Bank 2 $9411: above line 128 the camera moves up a line and Pit down a line, until the stage's top.
camera:
        clr.w   V_SCROLLED(%a5)                 | $27
        tst.b   V_INV+1(%a5)                    | (here: the hurt counter, $DD16)
        beq.s   1f
        subq.b  #1,V_INV+1(%a5)
1:      tst.w   V_W2(%a5)
        bne     w2_camera                       | (world2.s)
        tst.w   V_CAM(%a5)
        beq.s   9f
        cmp.b   #0x80,PY(%a5)
        bcc.s   9f
        addq.b  #1,PY(%a5)
        subq.w  #1,V_CAM(%a5)
        move.w  #1,V_SCROLLED(%a5)
9:      bra     crystals                        | ($D8EF: as the NES has them, with Pit's line after the camera)

| $CF9E: the map at Pit's side ($04D5): $38-$3F heals one every 32 frames up to the cells' top, $30-$37 harms
| one every 32 frames (the hurt counter set, but harming even so; a bottle or death as from an enemy)
health_tiles:
        move.b  S5(%a5),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x38,%d0
        beq.s   1f
        cmp.b   #0x30,%d0
        bne.s   9f
        moveq   #0x1F,%d0
        and.w   V_FC(%a5),%d0
        bne.s   9f
        move.b  #0x7F,INV(%a5)
        snd     1,0x80
        subq.b  #1,HEALTH(%a5)
        bra     health_out
1:      moveq   #0x1F,%d0
        and.w   V_FC(%a5),%d0
        bne.s   9f
        move.w  V_BARS(%a5),%d0
        addq.w  #1,%d0
        lsl.w   #3,%d0
        subq.w  #1,%d0
        cmp.b   HEALTH(%a5),%d0
        bcs.s   9f
        addq.b  #1,HEALTH(%a5)
        snd     1,0x01
9:      rts

| ---- the feather ($CCB3, $CD76, $CDAA): out at the bottom with a feather, Pit flies up for 255 frames ----
| ($A7 counts down; weapons_on bit 3). A held: the y speed goes up to -8 (or stays above, as after the
| start's -64), else down to +8; left and right steer the x speed between -8 and +8, back to 0 otherwise;
| speeds of 8 or more move a pixel a frame, smaller ones every other frame; walls stop him, a ceiling turns
| him down ($10, 4 lower); at line $D0 or below the y speed is $D0. Poses 8 and $0A (flapping) +1 facing right.
feather_start:
        moveq   #0,%d0
        tst.b   V_ITEMS+1(%a5)
        beq.s   9f
        subq.b  #1,V_ITEMS+1(%a5)
        move.w  #0xFF,V_FLY(%a5)
        move.b  #0xC0,YS(%a5)
        subq.b  #4,PY(%a5)
        clr.w   V_PITDEAD(%a5)
        moveq   #1,%d0
9:      rts

pit_fly:
        subq.w  #1,V_FLY(%a5)
        bne.s   1f
        rts                                     | ($CD86: the flight ends)
1:
        tst.b   V_SKYMODE(%a5)
        bne.s   20f
        bsr     take_samples
20:
        clr.w   V_HSHIFT(%a5)
        tst.b   AW(%a5)                         | $CF80: shots as on foot
        beq.s   2f
        tst.b   V_SKYMODE(%a5)
        beq.s   21f
        btst    #0,V_FC+1(%a5)                  | $CF8F: the sky shot timer runs on odd frames
        beq.s   3f
21:
        subq.b  #1,AW(%a5)
        bra.s   3f
2:      btst    #HELD_B,V_NEW+1(%a5)
        beq.s   3f
        move.b  #0x10,AW(%a5)
3:      move.b  YS(%a5),%d0                     | $CE79: the y speed
        tst.b   V_SKYMODE(%a5)
        beq.s   21f
        btst    #HELD_D,V_HELD+1(%a5)           | $CE67: down, up, or a gentle automatic oscillation
        bne.s   5f
        btst    #HELD_U,V_HELD+1(%a5)
        bne.s   4f
        btst    #4,V_FC+1(%a5)
        bne.s   5f
        bra.s   22f
21:
        btst    #HELD_A,V_HELD+1(%a5)
        beq.s   5f
22:
4:
        tst.b   %d0                             | up
        bpl.s   4f
        cmp.b   #0xF8,%d0
        bcs.s   6f
4:      subq.b  #1,YS(%a5)
        bra.s   6f
5:      tst.b   %d0                             | down
        bmi.s   51f
        cmp.b   #8,%d0
        bcc.s   6f
51:     addq.b  #1,YS(%a5)
6:      move.b  YS(%a5),%d0                     | $CEA6: y moves
        bsr     fly_step
        beq.s   8f
        tst.b   YS(%a5)
        bmi.s   7f
        tst.b   V_SKYMODE(%a5)
        bne.s   20f
        cmp.b   #0x40,S3(%a5)                   | down, unless on something
        bcc.s   8f
        cmp.b   #0x40,S4(%a5)
        bcc.s   8f
20:
        addq.b  #1,PY(%a5)
        bra.s   8f
7:
        tst.b   V_SKYMODE(%a5)
        bne.s   21f
        cmp.b   #0x50,S9(%a5)                   | up, unless a ceiling: then turned down
        bcc.s   71f
21:
        subq.b  #1,PY(%a5)
        bra.s   8f
71:     move.b  #0x10,YS(%a5)
        addq.b  #4,PY(%a5)
8:      move.b  XS(%a5),%d0                     | $CDD6: the x speed
        btst    #HELD_R,V_HELD+1(%a5)
        beq.s   10f
        tst.b   %d0
        bmi.s   9f
        cmp.b   #8,%d0
        bcc.s   12f
9:      addq.b  #1,XS(%a5)
        bra.s   12f
10:     btst    #HELD_L,V_HELD+1(%a5)
        beq.s   11f
        tst.b   %d0
        bpl.s   101f
        cmp.b   #0xF8,%d0
        bcs.s   12f
101:    subq.b  #1,XS(%a5)
        bra.s   12f
11:     tst.b   %d0                             | neither: back towards 0
        beq.s   12f
        cmp.b   #0xFF,%d0
        beq.s   12f
        bmi.s   9b
        subq.b  #1,XS(%a5)
12:     move.b  XS(%a5),%d0                     | $CE0B: x moves
        bsr     fly_step
        beq.s   14f
        tst.b   XS(%a5)
        bmi.s   13f
        tst.b   V_SKYMODE(%a5)
        bne.s   20f
        cmp.b   #0x50,S5(%a5)                   | right, unless a wall
        bcc.s   14f
        cmp.b   #0x50,S7(%a5)
        bcc.s   14f
20:
        addq.b  #1,PX(%a5)
        bra.s   14f
13:     cmp.b   #8,PX(%a5)                      | left, unless the edge or a wall
        bcs.s   14f
        tst.b   V_SKYMODE(%a5)
        bne.s   20f
        cmp.b   #0x50,S6(%a5)
        bcc.s   14f
        cmp.b   #0x50,S8(%a5)
        bcc.s   14f
20:
        subq.b  #1,PX(%a5)
14:     moveq   #8,%d0                          | $CF00: the pose
        move.b  YS(%a5),%d1
        bpl.s   17f
        cmp.b   #0xF0,%d1
        bcs.s   15f
        btst    #3,V_FC+1(%a5)
        bne.s   17f
        bra.s   16f
15:     btst    #4,V_FC+1(%a5)
        bne.s   17f
16:     moveq   #0x0A,%d0
17:     tst.b   XS(%a5)
        bmi.s   18f
        addq.b  #1,%d0
18:
        tst.b   V_SKYMODE(%a5)
        beq.s   20f
        cmp.b   #0x10,AW(%a5)                  | $CF25: fire horizontally, regardless of up/down
        bne.s   181f
        bsr     shoot
181:
        move.w  %d0,V_POSE(%a5)
        bra.s   21f
20:
        bsr     pose_select
21:
        moveq   #2,%d0                          | (head_shift)
        tst.b   XS(%a5)
        bpl.s   19f
        moveq   #-2,%d0
19:     move.w  %d0,V_HSHIFT(%a5)
        tst.b   V_SKYMODE(%a5)
        bne.s   21f
        moveq   #0x1F,%d0                       | $CDB0: the wings, every 32 frames
        and.w   V_FC(%a5),%d0
        bne.s   21f
        snd     0,0x04
21:
        cmp.b   #0xD0,PY(%a5)                   | $CDBB
        bcs.s   20f
        move.b  #0xD0,YS(%a5)
20:     rts

| a speed d0 moves this frame? 0 and -1 never; under 8 either way only on odd frames; else always (NE = move)
fly_step:
        tst.b   %d0
        beq.s   9f
        cmp.b   #0xFF,%d0
        beq.s   9f
        cmp.b   #8,%d0
        bcs.s   1f
        cmp.b   #0xF8,%d0
        bcs.s   2f
1:      btst    #0,V_FC+1(%a5)
        rts
2:      moveq   #1,%d0
        rts
9:      moveq   #0,%d0
        rts
