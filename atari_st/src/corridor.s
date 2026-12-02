| The score corridor between stages (bank 6 sets it up, `$91B7` on): a still screen, bricks above and below,
| a doorway at each end, "TOTAL SCORE" and "SCORE" with their numbers. Pit starts at (144, 8) and walks right
| with his own movement (the pad held right; `$9183` keeps the state in `$0724`). At x 128 he stands (pad up)
| while the tally runs (`$9307`, a small state machine in `$0760`/`$0761`): the score goes into `total_score`
| 100 a frame, then 10, then 1; then skill goes into `total_skill` at once and the health containers follow
| from `total_score` (20,000: 1, 50,000: 2, 100,000: 3, 200,000: 4); when that adds one, "POWER UP!" is
| written above him (the chambers' text, script 13, on name table 2) and the new cell comes when it ends.
| At x $F8 he is put at 255 and the next stage begins a frame later. Not done yet: the door's entry
| animation.

corridor:
        bsr     wait_vbl_far                    | the picture: black, then the corridor in 1-1's colours
        move.l  V_WIN(%a5),%a0
        move.w  #200*LINE/4-1,%d0
1:      clr.l   (%a0)+
        dbra    %d0,1b
        bsr     corr_which
        bmi.s   20f
        bsr.s   corr_rooms                      | World 2 or 3: its corridor's colours (World 2's background
        move.l  0(%a0,%d2.w),%d0                | colour is ST colour 0 there, as in its rooms)
        add.l   %d0,%a0
        bra.s   21f
| d2.w = 16 * the corridor's place in the world's rooms (World 2 or 3), negative in World 1
corr_which:
        move.w  #16*W2_CORR,%d2
        cmp.w   #4,V_STAGE(%a5)
        bcc.s   1f
        move.w  #16*W3_CORR,%d2
        tst.w   V_W3(%a5)
        bne.s   1f
        moveq   #-1,%d2
1:      tst.w   %d2
        rts
| World 2's rooms unpacked clear of the window the corridor is drawn in; a0 = their table
corr_rooms:
        move.l  #190000,%d1
        move.l  V_WIN(%a5),%d0
        sub.l   V_BUF(%a5),%d0
        cmp.l   #100000,%d0
        bcs.s   1f
        moveq   #0,%d1
1:      bra     w2_rooms
20:     lea     stage_table(%pc),%a0            | stage 0's palette
        move.l  (%a0),%d0
        add.l   %a0,%d0
        move.l  %d0,%a0
21:
        lea     0xffff8240.w,%a1
        moveq   #15,%d0
2:      move.w  (%a0)+,(%a1)+
        dbra    %d0,2b
        moveq   #7,%d7                          | (8 frames of black, as the NES)
3:      bsr     wait_vbl_far
        dbra    %d7,3b
        bsr.s   corr_which
        bmi.s   22f
        bsr.s   corr_rooms                      | World 2: the corridor's screen ($B802: rocks above and
        move.l  %a0,%a1                         | below, no doorways) as a room's, NES line 32 at the top;
        move.l  4(%a1,%d2.w),%d0                | World 3's the first of its pairs ($7731)
        lea     0(%a1,%d0.l),%a3
        move.l  8(%a1,%d2.w),%d0
        lea     0(%a1,%d0.l),%a4
        moveq   #2,%d0
        bsr     room_draw
        bra.s   23f
22:     bsr     corr_draw
23:     move.l  V_WIN(%a5),%a0                  | the hearts and health, as on the NES
        bsr     draw_hud
        moveq   #7,%d0                          | the words ($9483)
        moveq   #5,%d1
        lea     total_text(%pc),%a2
        bsr     pw_text
        moveq   #8,%d0
        moveq   #11,%d1
        lea     total_text+6(%pc),%a2
        bsr     pw_text
        bsr     corr_numbers
        bsr     text_reset
        move.w  V_CAM(%a5),V_CCAM(%a5)          | Pit's world: NES lines as they are, the corridor's map
        move.w  #14,V_CAM(%a5)                  | the NES's camera there is $EE: 14 in its block row
        move.w  #14+32,V_DISP(%a5)
        lea     corr_coll(%pc),%a0
        move.l  %a0,V_SCOLL(%a5)
        move.w  #15,V_SROWS(%a5)
        snd     4,0x40                          | $91D3: the corridor's tune (the stage's music plays until it)
        clr.w   V_HAMT(%a5)                     | ($C3C9: the harp's timer ends)
        move.w  #8,V_PX(%a5)                    | $91B7: Pit at (144, 8)
        move.w  #0x90,V_PY(%a5)
        clr.w   V_ST(%a5)                       | on the ground ($1E); he drops off the doorway step
        clr.w   V_XS(%a5)
        clr.w   V_YS(%a5)
        clr.l   V_CS(%a5)                       | V_CS 1, $0760 = 1, $0761 $0762 0 ($92AF)
        move.b  #1,V_CS(%a5)
        move.b  #1,V_CT(%a5)
        move.b  #5,V_C66(%a5)
        clr.l   V_ARR(%a5)
        clr.l   V_ARR+4(%a5)
        move.b  #0xF8,V_ARR(%a5)
        move.b  #0xF8,V_ARR+4(%a5)
.ifdef CORRTEST
        move.w  #FCSET,V_FC(%a5)                | the NES's frame counter there (it stops during the 8 black frames)
.endif
        bsr     wait_vbl_far                    | the setting-up frame: Pit placed, not moved
        bsr     draw_pit
        addq.w  #1,V_FC(%a5)
.ifdef CORRTEST
        bsr     corr_log
.endif
c_frame:
        bsr     wait_vbl_far
        move.w  V_K(%a5),%d0
        bsr     restore_sprites
        bsr     text_step                       | the chambers' text ($95D4), before the corridor's code
        move.w  #0x01,V_HELD(%a5)               | $9197: right
        clr.w   V_NEW(%a5)
        move.b  V_CS(%a5),%d0
        cmp.b   #1,%d0
        beq.s   2f
        cmp.b   #2,%d0
        beq.s   3f
        cmp.b   #4,%d0
        bcc.s   5f
        cmp.b   #0xF8,V_PX+1(%a5)               | $91AA: at x $F8 he is put at 255, and a frame later it ends
        bcs.s   1f
        st      V_PX+1(%a5)
        move.b  #4,V_CS(%a5)
        bra.s   4f
5:      move.b  #5,V_CS(%a5)
        bra.s   4f
2:      cmp.b   #0x80,V_PX+1(%a5)               | $91DD: at x 128 a frame without moving, then the tally
        bne.s   1f
        move.b  #2,V_CS(%a5)
        bra.s   4f
3:      bsr     c_tally                         | $91E8
        tst.b   V_CT(%a5)
        bne.s   7f
        cmp.b   #4,V_C63(%a5)
        beq.s   6f
        moveq   #0,%d0                          | the containers into health_bars, and walk on
        move.b  V_C67(%a5),%d0
        cmp.w   V_BARS(%a5),%d0
        beq.s   31f
        snd     3,0x80                          | $9204: one more
31:     move.w  %d0,V_BARS(%a5)
        move.l  V_WIN(%a5),%a0                  | (the new cells on the status)
        bsr     draw_hud
        addq.b  #1,V_CS(%a5)
        bra.s   7f
6:      tst.b   V_C62(%a5)                      | $921F: skill and the containers, once
        bne.s   7f
        bsr     c_skill
7:      move.w  #0x08,V_HELD(%a5)               | $920C: standing, pad up (and A pressed every 32 frames)
        moveq   #0x1F,%d0
        and.w   V_FC(%a5),%d0
        bne.s   1f
        move.w  #0x80,V_NEW(%a5)
1:      bsr     pit_update
4:      bsr     draw_text_cells                 | (NES row 14: above Pit)
        bsr     draw_pit
        addq.w  #1,V_FC(%a5)
.ifdef CORRTEST
        bsr     corr_log
        cmp.w   #800,V_CTEST(%a5)
        bcc.s   9f
.endif
        cmp.b   #5,V_CS(%a5)
        bne     c_frame
9:      move.w  V_K(%a5),%d0
        bsr     restore_sprites
        rts

.ifdef CORRTEST
corr_log:                                       | check build: Pit's y and x, the score's and total's low bytes
        move.l  V_TESTP(%a5),%a0
        move.b  V_PY+1(%a5),(%a0)+
        move.b  V_PX+1(%a5),(%a0)+
        move.b  V_SCORE(%a5),(%a0)+
        move.b  V_TSCORE(%a5),(%a0)+
        move.l  %a0,V_TESTP(%a5)
        addq.w  #1,V_CTEST(%a5)
        rts
.endif

| $9307: the tally's steps. $0760 (V_CT) is the next step, $0761 (V_C61) the one running: 1 picks the
| 100s, 2 counts the score into total_score, 3 and 5 end a stretch ($0763 = the step after), 4 waits
| for the status picture when the containers grow
c_tally:
        move.b  V_CT(%a5),%d0
        beq.s   9f
        move.b  V_C61(%a5),%d0
        bne.s   1f
        move.b  V_CT(%a5),%d0
        move.b  %d0,V_C61(%a5)
        addq.b  #1,V_CT(%a5)
1:      cmp.b   #1,%d0
        beq.s   t1
        cmp.b   #2,%d0
        beq.s   t2
        cmp.b   #4,%d0
        beq.s   t4
        cmp.b   #6,%d0
        bcc.s   9f
        move.b  V_CT(%a5),V_C63(%a5)            | 3, 5 ($9332)
        clr.b   V_CT(%a5)
        bra     t_end
t1:     move.b  #4,V_C66(%a5)                   | $9358: from the 100s
t_end:  clr.b   V_C61(%a5)                      | $933D
        clr.b   V_C62(%a5)
9:      rts
t2:     moveq   #0x0F,%d0                       | $934C: a tick every 16 frames
        and.w   V_FC(%a5),%d0
        bne.s   21f
        snd     1,0x01
21:     moveq   #0,%d0                          | $9360: one step of the largest chunk left
        move.b  V_C66(%a5),%d0
        cmp.b   #7,%d0
        bcc     t_end
        lsl.w   #2,%d0
        lea     tally_chunks(%pc),%a0
        move.l  0(%a0,%d0.w),%d2
        lea     V_SCORE(%a5),%a0
        bsr     get3
        sub.l   %d2,%d0
        bcs.s   1f
        bsr     put3
        lea     V_TSCORE(%a5),%a0
        bsr     get3
        add.l   %d2,%d0
        cmp.l   #0xFFFFFF,%d0
        bhi     corr_numbers
        bsr     put3
        bra     corr_numbers                    | $9411
1:      addq.b  #1,V_C66(%a5)
        bra.s   t2
t4:     tst.b   V_C63(%a5)                      | $9458: "POWER UP!" (text script 13, about 80 frames),
        beq     t_end                           | then on when it has ended ($04E2 = 0)
        tst.b   V_C62(%a5)
        bne.s   1f
        move.w  #13,V_TXS(%a5)
        move.b  #1,V_C62(%a5)
        rts
1:      tst.w   V_TXS(%a5)
        beq     t_end
        rts

| $921F: skill into total_skill (chunk by chunk, a chunk that would pass 2^24 is lost), the containers
| from total_score ($0767); unchanged ones skip the status picture ($0763 = 0)
c_skill:
        lea     V_SKILL(%a5),%a0
        bsr     get3
        move.l  %d0,%d3
        lea     V_TSKILL(%a5),%a0
        bsr     get3
        lea     tally_chunks(%pc),%a1
        moveq   #6,%d4
1:      move.l  (%a1)+,%d2
2:      cmp.l   %d2,%d3
        bcs.s   3f
        sub.l   %d2,%d3
        add.l   %d2,%d0
        cmp.l   #0xFFFFFF,%d0
        bls.s   2b
        sub.l   %d2,%d0
        bra.s   2b
3:      dbra    %d4,1b
        bsr     put3
        lea     V_SKILL(%a5),%a0
        move.l  %d3,%d0
        bsr     put3
        lea     V_TSCORE(%a5),%a0
        bsr     get3
        moveq   #0,%d1
        cmp.l   #20000,%d0
        bcs.s   9f
        moveq   #1,%d1
        cmp.l   #50000,%d0
        bcs.s   9f
        moveq   #2,%d1
        cmp.l   #100000,%d0
        bcs.s   9f
        moveq   #3,%d1
        cmp.l   #200000,%d0
        bcs.s   9f
        moveq   #4,%d1
9:      move.b  %d1,V_C67(%a5)
        cmp.w   V_BARS(%a5),%d1
        bne.s   1f
        clr.b   V_C63(%a5)
1:      move.b  #4,V_CT(%a5)
        rts

tally_chunks:                                   | $EAA8
        .long   1000000, 100000, 10000, 1000, 100, 10, 1

| $9411: total_score on NES row 7 and the score on row 8, 7 digits from column 17, leading zeros blank
corr_numbers:
        lea     V_TSCORE(%a5),%a0
        moveq   #7,%d5
        bsr.s   1f
        lea     V_SCORE(%a5),%a0
        moveq   #8,%d5
1:      bsr     get3
        lea     V_CLINE(%a5),%a2
        lea     tally_chunks(%pc),%a1
        moveq   #6,%d4
        moveq   #0x12,%d6                       | blank until the first digit
2:      move.l  (%a1)+,%d2
        moveq   #0,%d1
3:      cmp.l   %d2,%d0
        bcs.s   4f
        sub.l   %d2,%d0
        addq.b  #1,%d1
        bra.s   3b
4:      tst.b   %d1
        beq.s   5f
        moveq   #0,%d6
5:      tst.w   %d4
        bne.s   6f
        moveq   #0,%d6
6:      tst.b   %d1
        bne.s   7f
        move.b  %d6,%d1
7:      move.b  %d1,(%a2)+
        dbra    %d4,2b
        move.b  #0xFF,(%a2)
        move.w  %d5,%d0                         | clear the 7 places first (the font only sets its bits)
        lsl.w   #3,%d0
        sub.w   #VIEW_TOP,%d0
        mulu    #LINE,%d0
        move.l  V_WIN(%a5),%a0
        lea     PF+8*8+1(%a0,%d0.l),%a0         | column 17: group 8, right half
        moveq   #7,%d2
8:      moveq   #0,%d1
        move.b  %d1,(%a0)                       | columns 17, 18-19, 20-21, 22-23
        move.b  %d1,2(%a0)
        move.b  %d1,4(%a0)
        move.b  %d1,6(%a0)
        move.l  %d1,7(%a0)
        move.l  %d1,11(%a0)
        move.l  %d1,15(%a0)
        move.l  %d1,19(%a0)
        move.l  %d1,23(%a0)
        move.l  %d1,27(%a0)
        lea     LINE(%a0),%a0
        dbra    %d2,8b
        move.w  %d5,%d0
        moveq   #17,%d1
        lea     V_CLINE(%a5),%a2
        bra     pw_text

total_text:
        .byte   0x29,0x24,0x29,0x16,0x21,0x12,0x28,0x18,0x24,0x27,0x1A,0xFF   | TOTAL SCORE
        .even

get3:
        moveq   #0,%d0
        move.b  2(%a0),%d0
        swap    %d0
        move.b  1(%a0),%d0
        lsl.w   #8,%d0
        move.b  (%a0),%d0
        rts
put3:
        move.b  %d0,(%a0)
        lsr.l   #8,%d0
        move.b  %d0,1(%a0)
        lsr.l   #8,%d0
        move.b  %d0,2(%a0)
        rts

| The corridor's tiles (corr_tiles: 8 lines of 4 plane bytes each): NES rows 12-13 and 20-23 bricks
| (tiles 0 and 1 alternating, the odd rows the other way round), and in rows 14-19 a doorway of two
| columns at each end (corr_doors)
corr_draw:
        lea     corr_rows(%pc),%a3
1:      moveq   #0,%d0
        move.b  (%a3)+,%d0
        bmi.s   4f
        moveq   #0,%d1
2:      move.w  %d1,%d3
        add.w   %d0,%d3
        and.w   #1,%d3                          | column + row: which brick tile
        bsr.s   corr_tile
        addq.w  #1,%d1
        cmp.w   #32,%d1
        bne.s   2b
        bra.s   1b
4:      lea     corr_doors(%pc),%a3
        moveq   #14,%d0
5:      moveq   #0,%d3
        move.b  (%a3)+,%d3
        moveq   #0,%d1
        bsr.s   corr_tile
        moveq   #30,%d1
        bsr.s   corr_tile
        move.b  (%a3)+,%d3
        moveq   #1,%d1
        bsr.s   corr_tile
        moveq   #31,%d1
        bsr.s   corr_tile
        addq.w  #1,%d0
        cmp.w   #20,%d0
        bne.s   5b
        rts
corr_rows:
        .byte   12, 13, 20, 21, 22, 23, 0xFF
        .even

| tile d3 at NES row d0, column d1 (keeps all but a0, a1)
corr_tile:
        movem.l %d0-%d3/%a2-%a4,-(%sp)
        lea     stage_table(%pc),%a0
        add.l   #corr_tiles-stage_table,%a0
        and.w   #0xFF,%d3
        lsl.w   #5,%d3
        add.w   %d3,%a0
        lsl.w   #3,%d0                          | NES line -> window line
        sub.w   #VIEW_TOP,%d0
        mulu    #LINE,%d0
        move.l  V_WIN(%a5),%a1
        add.l   %d0,%a1
        move.w  %d1,%d0
        lsr.w   #1,%d0
        lsl.w   #3,%d0
        lea     PF(%a1,%d0.w),%a1
        and.w   #1,%d1
        add.w   %d1,%a1
        moveq   #7,%d2
1:      move.b  (%a0)+,(%a1)
        move.b  (%a0)+,2(%a1)
        move.b  (%a0)+,4(%a1)
        move.b  (%a0)+,6(%a1)
        lea     LINE(%a1),%a1
        dbra    %d2,1b
        movem.l (%sp)+,%d0-%d3/%a2-%a4
        rts

| the doorways: corr_tiles 2-9 ($8F $90 $91 $92 $93 $95 $6D $6E) in columns 0-1 and 30-31 of rows 14-19
corr_doors:
        .byte   2, 3,  4, 5,  6, 5,  7, 5,  4, 5,  8, 9

| the corridor's collision rows (16 a row, from camera line 14): open above NES line 162, solid from there
corr_coll:
        .space  11*16
        .rept   4*16
        .byte   0x50
        .endr
        .even
