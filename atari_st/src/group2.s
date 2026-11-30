| The second enemy group: four slots of 16 bytes (V_G2, as $0760-$079F; the first 8 bytes as a walker's,
| then hit points and the flash timer). Bank 2 $862A runs it after the walkers. When all four are free
| they get the type of the screen at the camera's top ($7CD0 per stage; a type at most four times running,
| $DCD5). Done: type $40, the flyer; $28, the crawler; $50, the hopper; $78, the moving platform (placed by $8B2B). A jumper in slot 0 ($8686/$8C0A, $7D05) as the walkers'. 

G_HP    = 7
G_FL    = 8

group2:
        bsr     fixed_place                     | $8B2B
        bsr     place68_2                       | $8686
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
5:      bsr     jumper2                         | $8C0A
        moveq   #0,%d7                          | $89DF, $86BD: each slot
1:      move.w  %d7,%d0
        lsl.w   #4,%d0
        lea     V_G2(%a5),%a2
        add.w   %d0,%a2
        lea     V_G2PIC(%a5),%a3
        move.w  %d7,%d0
        lsl.w   #2,%d0
        add.w   %d0,%a3
        move.b  E_FL(%a2),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x68,%d0                       | the jumper (run above) keeps its pictures
        beq.s   2f
        move.w  #0xFFFF,(%a3)                   | nothing to draw unless set below
        tst.w   V_W3(%a5)                       | (World 3's own kinds: w3enemy.s)
        beq.s   7f
        bsr     w3_g2
7:      cmp.b   #0x40,%d0
        bne.s   3f
        bsr.s   flyer40
        bra.s   2f
3:      cmp.b   #0x28,%d0
        bne.s   4f
        bsr     crawler
        bra.s   2f
4:      cmp.b   #0x50,%d0
        bne.s   5f
        bsr     hopper
        bra.s   2f
5:      cmp.b   #0x78,%d0
        bne.s   2f
        bsr     platform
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
        tst.w   V_W3(%a5)                       | (World 3's, $84E9: it does not go down with the camera)
        bne.s   0f
        move.w  V_SCROLLED(%a5),%d1
        add.b   %d1,E_Y(%a2)
0:      moveq   #0x30,%d4                       | $857A / $85D6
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
        bsr     hit_all         | $D9C8, $DA1F
        bne.s   2f
g_hit3:                                         | (World 2's flyer too: $9E87)
        move.b  #0xF8,(%a0)
        snd     0,0x80
        tst.b   G_FL(%a2)                       | $DCE1: no harm while it flashes
        bne.s   9f
        bsr     arrow_power                     | $DCE1: by strength
        sub.b   %d0,G_HP(%a2)
        beq.s   3f
        bcs.s   3f
        move.b  #16,G_FL(%a2)
9:      rts
3:      and.b   #0xF8,E_FL(%a2)                 | none left: state 3, timer $FF
        or.b    #3,E_FL(%a2)
        move.b  #0xFF,E_TG(%a2)
        snd     1,0x08
        bra     score_kill                      | $8569
2:      bsr     touch_pit                       | $DA41
        bsr     hammer_form                     | $DF9A
        bsr     move_obj                        | $DBF8
        moveq   #0,%d0
        move.b  E_TG(%a2),%d1
        and.b   #0x0F,%d1
        cmp.b   #8,%d1
        bcc.s   4f
        moveq   #1,%d0
4:      move.b  #0xFE,(%a3)                     | a 16 x 16 picture from x - 4
        tst.w   V_W3(%a5)                       | (World 3's, $85F1: poses $94/$95 of $C4CD by frame
        beq.s   6f                              | counter bit 3)
        move.b  #0xFC,(%a3)
        moveq   #62,%d0
        btst    #3,FC(%a5)
        bne.s   6f
        moveq   #63,%d0
6:      move.b  %d0,1(%a3)
        move.b  E_X(%a2),%d0
        subq.b  #4,%d0
        move.b  %d0,2(%a3)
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
        tst.w   V_W3(%a5)
        beq.s   0f
        bsr     w3_hp_set                       | (World 3: its table, $855D)
0:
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
        lea     V_G2PIC(%a5),%a2
        lea     V_G2(%a5),%a4
        far     spr16_gfx,%a1
        moveq   #26,%d4
        moveq   #16,%d5
        bsr     draw_big
        bsr     draw_plats
        lea     V_G2PIC(%a5),%a0                | the ends, as the walkers
        lea     V_G2(%a5),%a1
        moveq   #26,%d0
        move.w  #16,V_GSTEP(%a5)
        bsr     draw_group
        move.w  #8,V_GSTEP(%a5)
        rts

| $8A24: the crawler (type $28), run in the frame order of $862A after the flyers' types ($89DF runs before
| $86BD on the NES: see group2). a2 = it, a3 = its picture, d7 = its number.
crawler:
        move.w  V_SCROLLED(%a5),%d1             | $8A2D, $DD47
        add.b   %d1,E_Y(%a2)
        cmp.b   #0xF8,E_Y(%a2)
        bcc     g_gone
        move.b  E_FL(%a2),%d0
        and.w   #7,%d0
        beq     c_wait
        cmp.w   #1,%d0
        beq.s   1f
        bsr     esamples                        | $8ABD: hit for good: the end ($DD9D)
        bra     dying_noscroll
1:      bsr     esamples
        move.b  E_Y(%a2),%d0                    | Pit at its height while an arrow is new: it ducks
        sub.b   PY(%a5),%d0
        bcc.s   2f
        not.b   %d0
2:      cmp.b   #8,%d0
        bcc.s   3f
        cmp.w   #8,V_AW(%a5)                    | arrow_wait
        bcs.s   3f
        move.b  E_TG(%a2),%d0                   | $8A73: stop, facing as it was
        and.b   #0xF0,E_TG(%a2)
        btst    #3,%d0
        beq.s   4f
        or.b    #0x0F,E_TG(%a2)
4:      bsr     c_ai
        bsr     move_obj
        moveq   #4,%d0                          | pose $54
        bra     c_pose
3:      bsr     hit_all                         | $D9C8, $DA1F
        bne.s   6f
5:      move.b  #0xF8,(%a0)
        snd     0,0x80
        tst.b   G_FL(%a2)                       | $DCE1
        bne.s   9f
        bsr     arrow_power                     | $DCE1: by strength
        sub.b   %d0,G_HP(%a2)
        beq.s   7f
        bcs.s   7f
        move.b  #16,G_FL(%a2)
9:      rts
7:      and.b   #0xF8,E_FL(%a2)                 | none left: state 2 (the end), timer $FF
        or.b    #2,E_FL(%a2)
        move.b  #0xFF,E_TG(%a2)
        snd     1,0x08
        bra     score_kill                      | $8AB7
6:      bsr     touch_pit                       | $DA41
        bsr     hammer_form                     | $DF9A
        bsr     c_ai                            | $8AD7
        bsr     move_obj                        | $DBF8
        moveq   #0,%d0                          | $8B0D: $50 or $52 every 8 frames
        btst    #3,FC(%a5)
        beq.s   c_pose
        moveq   #2,%d0
c_pose:
        move.b  E_TG(%a2),%d1                   | +1 going right
        and.b   #0x0F,%d1
        cmp.b   #8,%d1
        bcc.s   1f
        addq.b  #1,%d0
1:      addq.b  #2,%d0                          | spr16_gfx: the crawler from picture 2
        move.b  #0xFE,(%a3)
        move.b  %d0,1(%a3)
        move.b  E_X(%a2),%d0
        subq.b  #4,%d0
        move.b  %d0,2(%a3)
        tst.b   G_FL(%a2)                       | $DD16
        beq.s   9f
        subq.b  #1,G_FL(%a2)
9:      rts

| $8AD7: on the ground walk (3 right, $0C left), turning at a wall; in the air fall towards Pit
c_ai:
        cmp.b   #0x40,ES3(%a5)
        bcc.s   1f
        cmp.b   #0x40,ES4(%a5)
        bcc.s   1f
        move.b  #0x60,E_TG(%a2)                 | $8AC3
        move.b  PX(%a5),%d0
        cmp.b   E_X(%a2),%d0
        bcc.s   9f
        move.b  #0x6F,E_TG(%a2)
9:      rts
1:      clr.b   E_VY(%a2)
        move.b  E_TG(%a2),%d0
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcc.s   2f
        cmp.b   #0x40,ES5(%a5)
        bcc.s   4f
3:      move.b  #0x03,E_TG(%a2)
        rts
2:      cmp.b   #0x40,ES6(%a5)
        bcc.s   3b
4:      move.b  #0x0C,E_TG(%a2)
        rts

| $89F3: in its quarter of every 64 frames, when the camera's line is at a block's top, it tries to appear
| at the top (y 8, x $50 or $B0 by the random byte $26) with nothing in front and ground under it
c_wait:
        move.w  %d7,%d0
        lsl.b   #4,%d0
        move.b  FC(%a5),%d1
        and.b   #0x30,%d1
        cmp.b   %d0,%d1
        bne.s   9f
        bsr     cam_fd
        and.b   #0x0F,%d0
        bne.s   9f
        move.b  #8,E_Y(%a2)                     | $89CE
        move.b  #0x50,E_X(%a2)
        tst.b   V_RNG+1(%a5)
        bpl.s   1f
        move.b  #0xB0,E_X(%a2)
1:      bsr     esamples
        cmp.b   #0x40,ES5(%a5)
        bcc.s   9f
        cmp.b   #0x40,ES3(%a5)
        bcs.s   9f
        move.b  #2,E_TG(%a2)                    | $89C5
        move.b  #CRAWL_HP,G_HP(%a2)
        clr.b   G_FL(%a2)
        addq.b  #1,E_FL(%a2)
9:      rts

| $8718: the hopper (type $50): comes up from the bottom and hops at Pit. a2 = it, a3 = its picture,
| d7 = its number.
hopper:
        bsr     esamples                        | $E0BF, scroll, $DD47
        move.w  V_SCROLLED(%a5),%d1
        add.b   %d1,E_Y(%a2)
        cmp.b   #0xF8,E_Y(%a2)
        bcc     g_gone
        move.b  E_FL(%a2),%d0
        and.w   #7,%d0
        beq     h_wait
        cmp.w   #1,%d0
        bne     dying_noscroll                  | $8748: the end ($DD9D)
        bsr     hit_all         | $D9C8, $DA1F
        bne.s   2f
1:      move.b  #0xF8,(%a0)
        snd     0,0x80
        tst.b   G_FL(%a2)                       | $DCE1
        bne.s   9f
        bsr     arrow_power                     | $DCE1: by strength
        sub.b   %d0,G_HP(%a2)
        beq.s   3f
        bcs.s   3f
        move.b  #16,G_FL(%a2)
9:      rts
3:      addq.b  #1,E_FL(%a2)                    | none left: state 2 (the end), timer $FF
        move.b  #0xFF,E_TG(%a2)
        snd     1,0x08
        bra     score_kill                      | $8788
2:      bsr     touch_pit                       | $DA41
        bsr     hammer_form                     | $DF9A
        bsr     h_hop                           | $87D8
        move.b  E_VY(%a2),%d0                   | $DC12, $DC01: move by the speeds as they are
        lea     E_Y(%a2),%a0
        bsr     step_pos
        move.b  E_VX(%a2),%d0
        lea     E_X(%a2),%a0
        bsr     step_pos
        moveq   #8,%d0                          | $8800: pose $14, or $15 every 8 frames
        btst    #3,FC(%a5)
        beq.s   4f
        moveq   #9,%d0
4:      move.b  #0xFE,(%a3)
        tst.w   V_W3(%a5)                       | (World 3's, $87D5: poses $50-$53 of $C4CD, +1 not going
        beq.s   6f                              | left, +2 with frame counter bit 3)
        move.b  #0xFC,(%a3)
        moveq   #64,%d0
        tst.b   E_VX(%a2)
        bmi.s   5f
        addq.b  #1,%d0
5:      btst    #3,FC(%a5)
        beq.s   6f
        addq.b  #2,%d0
6:      move.b  %d0,1(%a3)
        move.b  E_X(%a2),%d0
        subq.b  #4,%d0
        move.b  %d0,2(%a3)
        tst.b   G_FL(%a2)                       | $DD16
        beq.s   9b
        subq.b  #1,G_FL(%a2)
        rts

| $87D8: the hop, timed by J_T ($0706): from $80 up by 2 a frame while rising (y speed its top bits),
| then from 1 up to $78 while falling, until it lands on a block row with ground under it; resting, it
| hops again in its own frame of every 64, towards Pit
h_hop:
        move.b  6(%a2),%d0
        bmi.s   1f
        bne.s   2f
        move.w  %d7,%d1                         | resting
        lsl.b   #4,%d1
        add.b   FC(%a5),%d1
        and.b   #0x3F,%d1
        bne.s   9f
        move.b  #0x40,E_VX(%a2)
        move.b  PX(%a5),%d1
        cmp.b   E_X(%a2),%d1
        bcc.s   3f
        move.b  #0xB0,E_VX(%a2)
3:      move.b  #0x80,6(%a2)
9:      rts
1:      addq.b  #2,%d0                          | $87BF: rising
        move.b  %d0,6(%a2)
        cmp.b   #0xF8,%d0
        bcc.s   4f
        and.b   #0xF0,%d0
        move.b  %d0,E_VY(%a2)
        rts
4:      move.b  #1,6(%a2)
        rts
2:      moveq   #0,%d1                          | $878E: falling; landed on a block row with ground
        move.b  E_Y(%a2),%d1
        add.w   V_CAM(%a5),%d1
        and.w   #0x0C,%d1
        cmp.w   #8,%d1
        bne.s   5f
        cmp.b   #0x40,ES3(%a5)
        bcc.s   6f
        cmp.b   #0x40,ES4(%a5)
        bcc.s   6f
5:      cmp.b   #0x78,%d0
        bcc.s   7f
        addq.b  #2,%d0
7:      move.b  %d0,6(%a2)
        and.b   #0xF0,%d0
        move.b  %d0,E_VY(%a2)
        rts
6:      clr.b   6(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        rts

| $8737: in its frame of every 64 (its slot address / 4 + the frame counter), it starts from the bottom
| (y $F0) at x $40, $60, $80 or $A0, rising ($86DE)
h_wait:
        move.w  %d7,%d0
        lsl.b   #2,%d0
        add.b   #0x18,%d0                       | ($60 + 16 k) / 4
        add.b   FC(%a5),%d0
        and.b   #0x3F,%d0
        bne.s   9f
        move.b  #2,E_TG(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        move.b  #0x80,6(%a2)
        move.b  #HOP_HP,G_HP(%a2)
        clr.b   G_FL(%a2)
        tst.w   V_W3(%a5)
        beq.s   0f
        bsr     w3_hp_set                       | (World 3: its table, $855D)
0:
        move.b  #0xF0,E_Y(%a2)
        move.w  %d7,%d0
        lsl.b   #5,%d0
        add.b   #0x40,%d0
        move.b  %d0,E_X(%a2)
        addq.b  #1,E_FL(%a2)
9:      rts

| $8B2B: the stage's fixed objects: each slot has 8 entries in $7B60 (stage, screen, camera line); when one
| matches, the slot becomes a moving platform at (0, $80) going left. $FF ends a slot's list.
fixed_place:
        far     fixed_objects,%a0
        tst.w   V_W3(%a5)
        beq.s   1f
        far     w3_fixed,%a0
1:      lea     V_G2(%a5),%a2
        bsr     screen_no
        move.w  %d0,%d4
        bsr     cam_fd
        move.b  %d0,%d5
        moveq   #3,%d6
1:      moveq   #7,%d3
        move.l  %a0,%a1
2:      move.b  (%a1),%d0
        cmp.b   #0xFF,%d0
        beq.s   4f
        cmp.b   V_STAGE+1(%a5),%d0
        bne.s   3f
        cmp.b   1(%a1),%d4
        bne.s   3f
        cmp.b   2(%a1),%d5
        bne.s   3f
        move.b  #0x78,E_FL(%a2)
        move.b  #0x0C,E_TG(%a2)
        clr.b   E_Y(%a2)
        move.b  #0x80,E_X(%a2)
3:      addq.w  #4,%a1
        dbra    %d3,2b
4:      lea     32(%a0),%a0
        lea     16(%a2),%a2
        dbra    %d6,1b
        rts

| $8B98: the moving platform (type $78): samples 24 right and 16 left ($E081), off the bottom it goes,
| else it walks and turns at walls ($8BC2) and moves; drawn as two 16 x 8 halves from x - 12
platform:
        move.b  E_Y(%a2),%d2                    | $E081
        subq.b  #7,%d2
        move.b  E_X(%a2),%d3
        add.b   #0x18,%d3
        bsr     sample_at
        move.b  %d0,ES5(%a5)
        add.b   #16,%d2
        bsr     sample_under
        move.b  %d0,ES3(%a5)
        sub.b   #0x28,%d3
        bsr     sample_under
        move.b  %d0,ES4(%a5)
        sub.b   #16,%d2
        bsr     sample_at
        move.b  %d0,ES6(%a5)
        move.w  V_SCROLLED(%a5),%d1
        add.b   %d1,E_Y(%a2)
        cmp.b   #0xF8,E_Y(%a2)
        bcs.s   1f
        clr.b   E_FL(%a2)
        rts
1:      clr.b   E_VY(%a2)                       | $8BC2
        move.b  E_TG(%a2),%d0
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcc.s   2f
        cmp.b   #0x40,ES5(%a5)
        bcc.s   4f
3:      move.b  #0x03,E_TG(%a2)
        bra.s   5f
2:      cmp.b   #0x40,ES6(%a5)
        bcc.s   3b
4:      move.b  #0x0C,E_TG(%a2)
5:      bsr     move_obj                        | $DBF8
        move.b  #0xFD,(%a3)                     | drawn by draw_plats
        rts

| $E0E3, after Pit's samples: standing on a platform (Pit 12 lines above it, |dx| < 16, or both near
| the wrapping edges: $DAE9) makes the ground under him solid and carries him by its speeds
on_platform:
        lea     V_G2(%a5),%a2
        moveq   #3,%d6
1:      move.b  E_FL(%a2),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x78,%d0
        bne.s   8f
        move.b  E_Y(%a2),%d0                    | $DAE9
        sub.b   #0x0C,%d0
        sub.b   PY(%a5),%d0
        bcc.s   2f
        not.b   %d0
2:      cmp.b   #4,%d0
        bcc.s   8f
        move.b  E_X(%a2),%d0
        sub.b   PX(%a5),%d0
        bcc.s   3f
        not.b   %d0
3:      cmp.b   #0x10,%d0
        bcs.s   5f
        move.b  E_X(%a2),%d0                    | far apart: on only if both are at the wrapping edges
        cmp.b   #0x0C,%d0
        bcs.s   4f
        cmp.b   #0xF4,%d0
        bcs.s   8f
4:      move.b  PX(%a5),%d0
        cmp.b   #0x0C,%d0
        bcs.s   5f
        cmp.b   #0xF4,%d0
        bcs.s   8f
5:      st      S3(%a5)
        st      S4(%a5)
        move.b  E_VX(%a2),%d0
        lea     PX(%a5),%a0
        bsr     step_pos
        move.b  E_VY(%a2),%d0
        lea     PY(%a5),%a0
        bsr     step_pos
8:      lea     16(%a2),%a2
        dbra    %d6,1b
        rts

| Draw the platforms (save slots 26-33, two a slot): halves at x - 12 and x + 4, from line y - 7
draw_plats:
        moveq   #0,%d7
1:      move.w  %d7,%d0
        lsl.w   #2,%d0
        lea     V_G2PIC(%a5),%a2
        cmp.b   #0xFD,0(%a2,%d0.w)
        bne.s   3f
        move.w  %d7,%d0
        lsl.w   #4,%d0
        lea     V_G2(%a5),%a4
        add.w   %d0,%a4
        moveq   #0,%d4
2:      far     plat_gfx,%a0
        tst.w   V_W2(%a5)                       | (World 2: its own tile and colours)
        beq.s   5f
        far     w2_plat_gfx,%a0
5:      moveq   #0,%d3
        move.b  E_Y(%a4),%d3
        subq.w  #7,%d3
        bsr     nes_row
        moveq   #0,%d0
        move.b  E_X(%a4),%d0
        sub.b   #12,%d0
        tst.w   %d4
        beq.s   4f
        add.b   #16,%d0
4:      moveq   #8,%d6
        move.w  %d7,%d1
        add.w   %d1,%d1
        add.w   #26,%d1
        add.w   %d4,%d1
        movem.l %d4/%d7/%a4,-(%sp)
        bsr     draw_sprite
        movem.l (%sp)+,%d4/%d7/%a4
        addq.w  #1,%d4
        cmp.w   #2,%d4
        bne.s   2b
3:      addq.w  #1,%d7
        cmp.w   #4,%d7
        bne.s   1b
        rts
