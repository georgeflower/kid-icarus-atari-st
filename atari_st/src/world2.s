| World 2: the sideways stages (stages 4-6 here; the NES's bank 2 from $99FA, with its own row of JMPs).
|
| The picture. The camera moves right only, a pixel a frame at most ($AB3E). The ST has no fine scroll and
| cannot move the screen address by a word, so the stage is kept in eight buffers of one picture each,
| buffer k drawn 2k pixels to the left of buffer 0: the camera's low four bits pick the buffer, and the view
| moves in steps of two pixels. When the camera has gone on 16 pixels a buffer is needed again one column of
| blocks further on. It gets there in the 14 frames in between, a few words a frame (w2_work): every word
| (16 pixels, 16 lines) takes the place of the one on its left, but only where that changes the picture:
| V_WDIFF has a bit for every block that is not the same as its right neighbour, and about one block in
| eight is; the word that comes in at the right edge is drawn from the blocks.
|
| A buffer is a window of 200 lines: 4 black, the picture's 192 (NES lines 32-223: rows 2-13 of blocks),
| 4 black. The buffers are W2STRIDE (123 * 256) bytes apart: the screen address has no low byte, and
| that keeps the eight in the memory the four rings of the upright stages have (the last 512 bytes of a
| window, in its lower black bar, are the first of the next window's upper bar).
|
| Sprites and the status are drawn as in the upright stages (main.s: show): into the buffer about to be
| shown when the view moves, on the one shown when it does not. The camera can be a pixel ahead of the
| picture, so V_XOFF is added to every sprite's x.

W2TOP           = 4                             | the picture's first line in a window
W2ROWS          = 12                            | rows of blocks shown
W2ROW0          = 2                             | the first of them
.ifdef W2FINE
W2WORK          = 48                            | (sixteen buffers: twice the work)
.else
W2WORK          = 24                            | the scroll's allowance a frame: rows looked at and words moved
.endif

| not a sideways stage (any more)
w2_off: clr.w   V_W2(%a5)
        clr.w   V_XOFF(%a5)
.ifdef STE
        move.w  #0x0400,V_HSC(%a5)
.endif
        clr.w   V_CLIPT(%a5)
        move.w  #200,V_CLIPB(%a5)
        rts

| ---- a stage begins ($9A08) ------------------------------------------------------------------------
w2_start:
        moveq   #26,%d0                         | the overlay: World 2's enemies, or the sky's code
        tst.b   V_SKYMODE(%a5)
        beq.s   0f
        moveq   #22,%d0
0:      bsr     ovl_load
        far     stage_table,%a3
        add.l   #w2_table-stage_table,%a3
        move.w  V_STAGE(%a5),%d0
        subq.w  #4,%d0
        lsl.w   #4,%d0
        lea     0(%a3,%d0.w),%a4                | its entry: palette, doors; columns, blocks
        tst.b   V_SKYMODE(%a5)
        beq.s   0f
        far     stage_table,%a4
        add.l   #sky_table-stage_table,%a4
0:
        move.l  4(%a4),%d0
        add.l   %a3,%d0
        move.l  %d0,V_WDOORS(%a5)
        move.l  12(%a4),%d0
        add.l   %a3,%d0
        move.l  %d0,V_WTYPES(%a5)
        tst.b   V_SKYMODE(%a5)
        beq.s   1f
        bsr     sky_setup
        bra.s   2f
1:
        far     stage_table,%a0                 | World 2's enemies: hearts' worth and damage by type
        add.l   #w2_etab-stage_table,%a0
        move.l  %a0,V_ETAB(%a5)
2:
        move.w  V_STAGE(%a5),%d0
        tst.b   V_SKYMODE(%a5)
        beq.s   3f
        moveq   #20,%d0
3:
        bsr     pack_get
        far     stage_table,%a1
        add.l   #stage_buf-stage_table,%a1
        move.l  %a1,V_WMT(%a5)                  | block -> metatile, the map, the blocks
        lea     64(%a1),%a6
        move.l  %a6,V_WMAP(%a5)
        moveq   #0,%d0
        move.w  8(%a4),%d0
        move.w  %d0,V_WCOLS(%a5)
        addq.w  #2,%d0                          | (two columns more: the scroll looks ahead)
        lsl.l   #4,%d0
        add.l   %d0,%a6
        move.l  %a6,V_WBLK(%a5)
        move.w  8(%a4),%d0                     | the camera stops at the last screen ($AE1B: $5C bit 6)
        sub.w   #16,%d0
        lsl.w   #4,%d0
        move.w  %d0,V_CXMAX(%a5)
        move.l  (%a4),%d0
        add.l   %a3,%d0
        move.l  %d0,V_SPAL(%a5)
        bsr     lz_unpack
        tst.b   V_SKYMODE(%a5)
        beq.s   4f
        move.l  V_WMAP(%a5),%a0
        lea     (16*16)(%a0),%a1               | screen 1 follows screen 12 while looping
        lea     (13*16*16)(%a0),%a2
        moveq   #63,%d0
1:      move.l  (%a1)+,(%a2)+
        dbra    %d0,1b
4:
        bsr     wait_vbl
        move.l  V_SPAL(%a5),%a0
        lea     0xffff8240.w,%a1
        moveq   #15,%d0
1:      move.w  (%a0)+,(%a1)+
        dbra    %d0,1b
        move.w  #1,V_W2(%a5)
        move.w  #W2TOP,V_CLIPT(%a5)
        move.w  #W2TOP+W2ROWS*16,V_CLIPB(%a5)
        move.w  #1,V_CX(%a5)                    | $AE00: the camera starts a pixel in
.ifdef TEST_CX
        move.w  #TEST_CX,V_CX(%a5)              | test build: the camera of the NES state it starts from
.endif
        clr.w   V_CAM(%a5)                      | (the upright stages' camera: NES lines as they are)
        move.w  #VIEW_TOP-W2TOP,V_DISP(%a5)     | NES line 32 on the window's line 4
        move.w  #15,V_SROWS(%a5)
        move.w  #240,V_SLINES(%a5)
        clr.w   V_NEXT(%a5)
        clr.w   V_FLY(%a5)
        move.w  #0x34,V_PX(%a5)                 | $9B24: Pit at (186, 52)
        move.w  #0xBA,V_PY(%a5)
.ifdef START_EXIT
        move.w  V_CXMAX(%a5),V_CX(%a5)          | check build: at the stage's last screen, to see the exit
        move.w  #0x70,V_PX(%a5)
.endif
        bsr     stage_objects
        tst.b   V_SKYMODE(%a5)
        beq.s   5f
        move.w  #0x24,V_PX(%a5)
        move.w  #0xB0,V_PY(%a5)
        move.w  #0xFF,V_FLY(%a5)
.ifdef START_SKY
        move.w  #0x27,V_HEALTH(%a5)
.endif
        move.b  #0x0A,V_WON(%a5)
5:
        bsr.s   w2_diff
        bra     w2_view
| V_WDIFF from the map (the stage's start; a door shut)
w2_diff:
        lea     V_WDIFF(%a5),%a1                | a bit a block: not the same as the block on its right
        move.w  #12*64/4-1,%d0
1:      clr.l   (%a1)+
        dbra    %d0,1b
        moveq   #0,%d7
2:      move.l  V_WMAP(%a5),%a0
        lea     W2ROW0(%a0,%d7.w),%a0
        lea     V_WDIFF(%a5),%a1
        move.w  %d7,%d0
        lsl.w   #6,%d0
        add.w   %d0,%a1
        move.w  V_WCOLS(%a5),%d6
        moveq   #0,%d1
        moveq   #7,%d2
3:      move.b  (%a0),%d0
        lea     16(%a0),%a0
        cmp.b   (%a0),%d0
        sne     %d3
        lsr.b   #1,%d3
        roxl.b  #1,%d1
        subq.w  #1,%d2
        bpl.s   4f
        move.b  %d1,(%a1)+
        moveq   #7,%d2
        moveq   #0,%d1
4:      dbra    %d6,3b
        addq.w  #1,%d2                          | (the last byte's bits to its top)
        lsl.b   %d2,%d1
        move.b  %d1,(%a1)
        addq.w  #1,%d7
        cmp.w   #W2ROWS,%d7
        bne.s   2b
        rts
| World 2's rooms (pack 8: 16 bytes a room, palette, blocks, map, map numbers from the pack's start, then
| the rooms) unpacked d1.l bytes into the scroll buffers' memory, where no window in use is.
| -> a0 = the rooms' table. Keeps all but d0, d1, a0.
w2_rooms:
        movem.l %d2-%d7/%a1-%a6,-(%sp)
        move.l  %d1,%d7
        moveq   #8,%d0
        tst.w   V_W3(%a5)                       | (World 3's: pack 16)
        beq.s   1f
        moveq   #16,%d0
1:
        bsr     pack_get
        move.l  V_BUF(%a5),%a1
        add.l   %d7,%a1
        move.l  %a1,%d7
        bsr     lz_unpack
        move.l  %d7,%a0
        movem.l (%sp)+,%d2-%d7/%a1-%a6
        rts
| the door Pit came back through is shut ($8333: $51 over $52): the one with his door's number within
| three columns of him
w2_shut:
        move.l  V_WDOORS(%a5),%a0
        move.w  V_CX(%a5),%d1
        add.w   V_RPX(%a5),%d1
        lsr.w   #4,%d1                          | Pit's column
1:      move.w  (%a0)+,%d0
        bmi.s   9f
        move.b  (%a0),%d2
        cmp.b   V_DOOR+1(%a5),%d2
        bne.s   2f
        move.w  %d0,%d2
        lsr.w   #4,%d2
        sub.w   %d1,%d2
        bpl.s   3f
        neg.w   %d2
3:      cmp.w   #3,%d2
        bcc.s   2f
        move.l  V_WMAP(%a5),%a1
        move.b  2(%a0),0(%a1,%d0.w)
        move.b  1(%a0),-1(%a1,%d0.w)
        bra     w2_diff
2:      addq.w  #4,%a0
        bra.s   1b
9:      rts
| the whole picture again, in all eight buffers (a stage's start; after a chamber or the pause screen)
w2_view:
        move.w  #1,V_W2(%a5)
        move.w  #W2TOP,V_CLIPT(%a5)
        move.w  #W2TOP+W2ROWS*16,V_CLIPB(%a5)
        clr.w   V_CAM(%a5)
        move.w  #VIEW_TOP-W2TOP,V_DISP(%a5)
        move.l  V_BUF(%a5),%a0                  | everything black (the bars and the margins stay so)
        move.w  #BUFTOTAL/16-1,%d0
        moveq   #0,%d1
1:      move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        dbra    %d0,1b
        move.w  V_CX(%a5),%d0
.if W2PX == 2
        and.w   #0xFFFE,%d0
.endif
        move.w  %d0,V_DX(%a5)
        moveq   #W2BUFS-1,%d7
2:      bsr     w2_target
        lea     V_WCOL(%a5),%a0
        move.w  %d7,%d1
        add.w   %d1,%d1
        move.w  %d0,0(%a0,%d1.w)
        lea     V_WROW(%a5),%a0
        clr.w   0(%a0,%d1.w)
        bsr     w2_draw
.ifdef STE
        lea     V_EDGE(%a5),%a0                 | (no fine scroll's edges in it)
        clr.b   0(%a0,%d7.w)
        lea     V_HUDSH(%a5),%a0
        clr.b   0(%a0,%d7.w)
.ifdef STEDGE
        fcall   fe_clr288
.endif
.endif
        dbra    %d7,2b
        lea     V_HUDA(%a5),%a0                 | no status anywhere yet
        lea     V_WHUDB(%a5),%a1
        moveq   #W2BUFS-1,%d0
3:      clr.l   (%a0)+
        move.l  #-1,(%a1)+
        dbra    %d0,3b
        move.w  V_DX(%a5),%d0
        and.w   #15,%d0
.if W2PX == 2
        lsr.w   #1,%d0
.endif
        move.w  %d0,V_K(%a5)
        move.w  %d0,V_OLDK(%a5)
        move.w  #-1,V_PEND(%a5)
        bsr     w2_xoff
        bsr     w2_hud
        move.w  V_K(%a5),%d1
        bsr     window
        bsr     set_base
        bra     draw_sprites

| d0 = the column buffer d7 has to be at: where the camera will be when it is shown next
w2_target:
        move.w  %d7,%d0
.if W2PX == 2
        add.w   %d0,%d0
.endif
        sub.w   V_DX(%a5),%d0
        and.w   #15,%d0
        add.w   V_DX(%a5),%d0
        lsr.w   #4,%d0
        rts

| buffer d7's whole picture, from its column
w2_draw:
        move.w  %d7,%d1
        bsr     window
        lea     (W2TOP*LINE+PF)(%a0),%a1
        lea     V_WCOL(%a5),%a0
        move.w  %d7,%d5
        add.w   %d5,%d5                         | (the buffer's shift: 2k pixels)
        move.w  0(%a0,%d5.w),%d4
.if W2PX == 1
        lsr.w   #1,%d5                          | (sixteen buffers: k pixels)
.endif
        lsl.w   #4,%d4
        moveq   #0,%d6
1:      move.l  V_WMAP(%a5),%a4
        add.w   %d4,%a4
        lea     W2ROW0(%a4,%d6.w),%a4
        moveq   #15,%d3
2:      bsr.s   w2_word
        dbra    %d3,2b
        lea     (16*LINE-128)(%a1),%a1
        addq.w  #1,%d6
        cmp.w   #W2ROWS,%d6
        bne.s   1b
        rts

| One word of the picture, 16 lines, at a1: the block at a4 in the map moved d5 pixels left, and the
| start of the next column's after it. a1 goes on to the next word, a4 to the next column.
| Uses d0, d2, a0, a2, a3.
w2_word:
        moveq   #0,%d0
        move.b  (%a4),%d0
        lsl.w   #7,%d0
        move.l  V_WBLK(%a5),%a2
        add.w   %d0,%a2
        moveq   #0,%d0
        move.b  16(%a4),%d0
        lsl.w   #7,%d0
        move.l  V_WBLK(%a5),%a3
        add.w   %d0,%a3
        lea     16(%a4),%a4
        move.l  %a1,%a0
        addq.l  #8,%a1
        moveq   #15,%d2
        tst.w   %d5
        beq.s   2f
1:
        .rept   4
        move.w  (%a2)+,%d0
        swap    %d0
        move.w  (%a3)+,%d0
        lsl.l   %d5,%d0
        swap    %d0
        move.w  %d0,(%a0)+
        .endr
        lea     LINE-8(%a0),%a0
        dbra    %d2,1b
        rts
2:      move.l  (%a2)+,(%a0)+                   | (buffer 0: the block as it is)
        move.l  (%a2)+,(%a0)+
        lea     LINE-8(%a0),%a0
        dbra    %d2,2b
        rts

| ---- the scroll ---------------------------------------------------------------------------------------
| One row of blocks of buffer d7's step to its next column: every word that the step changes takes the
| next word's picture, the last one the blocks'. d6: the allowance, less what this cost. Keeps d7.
w2_row:
.ifdef STEDGE
        lea     V_EDGE(%a5),%a0                 | (its edges as without fine scroll first)
        tst.b   0(%a0,%d7.w)
        beq.s   0f
        clr.b   0(%a0,%d7.w)
        movem.l %d6-%d7,-(%sp)
        fcall   fe_back
        movem.l (%sp)+,%d6-%d7
0:
.endif
        move.w  %d7,%d5
        add.w   %d5,%d5
        lea     V_WCOL(%a5),%a0
        move.w  0(%a0,%d5.w),%d4                | its column
        lea     V_WROW(%a5),%a0
        move.w  0(%a0,%d5.w),%d3                | the row
        subq.w  #1,%d6
        lea     V_WDIFF(%a5),%a3                | the 16 words' bits: from the column on
        move.w  %d3,%d1
        lsl.w   #6,%d1
        add.w   %d1,%a3
        move.w  %d4,%d1
        tst.b   V_SKYMODE(%a5)
        beq.s   0f
        bpl.s   0f
        move.w  #0xBF,%d1                       | the last column before the camera wrapped
0:
        lsr.w   #3,%d1
        add.w   %d1,%a3
        move.b  (%a3)+,%d0
        lsl.w   #8,%d0
        move.b  (%a3)+,%d0
        swap    %d0
        move.b  (%a3)+,%d0
        lsl.w   #8,%d0
        move.b  (%a3),%d0
        moveq   #7,%d1
        and.w   %d4,%d1
        lsl.l   %d1,%d0
        tst.w   %d5                             | (buffer 0: a word is one block; the others: parts of two)
        beq.s   1f
        move.l  %d0,%d1
        add.l   %d1,%d1
        or.l    %d1,%d0
1:      swap    %d0                             | bit 15: the first word ... bit 0: the last
        tst.w   %d0
        beq.s   8f
        move.w  %d0,-(%sp)
        move.w  %d7,%d1
        bsr     window
        lea     (W2TOP*LINE+PF)(%a0),%a1
        move.w  %d3,%d1
        mulu    #16*LINE,%d1
        add.l   %d1,%a1
        move.w  (%sp)+,%d0
        moveq   #14,%d2
2:      add.w   %d0,%d0
        bcc.s   3f
        bsr.s   w2_copy
        subq.w  #1,%d6
3:      addq.l  #8,%a1
        dbra    %d2,2b
        add.w   %d0,%d0
        bcc.s   8f
        move.l  V_WMAP(%a5),%a4                 | the last word: blocks 16 and 17 columns on
        lsl.w   #4,%d4
        add.w   %d4,%a4
        add.w   %d3,%a4
        lea     (16*16+W2ROW0)(%a4),%a4
.if W2PX == 1
        lsr.w   #1,%d5                          | (the shift: k pixels)
        bsr     w2_word
        add.w   %d5,%d5
.else
        bsr     w2_word
.endif
        subq.w  #4,%d6
8:      lea     V_WROW(%a5),%a0                 | the row done; after the last, the buffer is a column on
        addq.w  #1,0(%a0,%d5.w)
        cmp.w   #W2ROWS,0(%a0,%d5.w)
        bcs.s   9f
        clr.w   0(%a0,%d5.w)
        lea     V_WCOL(%a5),%a0
        addq.w  #1,0(%a0,%d5.w)
9:      rts
| the word at a1 takes the next word's picture, 16 lines (uses a0)
w2_copy:
        move.l  %a1,%a0
        .rept   15
        move.l  8(%a0),(%a0)+
        move.l  8(%a0),(%a0)+
        lea     LINE-8(%a0),%a0
        .endr
        move.l  8(%a0),(%a0)+
        move.l  8(%a0),(%a0)+
        rts

| Each frame, after the picture: the buffers that are behind go on, the one needed soonest first, as far
| as the frame's allowance goes.
w2_work:
        moveq   #W2WORK,%d6
        move.w  V_K(%a5),%d7
        moveq   #W2BUFS-2,%d0
1:      move.w  %d0,-(%sp)
        addq.w  #1,%d7
        and.w   #W2BUFS-1,%d7
        cmp.w   V_OLDK(%a5),%d7                 | (the one shown before still has its sprites in it until
        beq.s   3f                              | the next frame takes them off: tidy_old)
2:      bsr     w2_target
        lea     V_WCOL(%a5),%a0
        move.w  %d7,%d1
        add.w   %d1,%d1
        tst.b   V_SKYMODE(%a5)
        beq.s   4f
        cmp.w   0(%a0,%d1.w),%d0
        ble.s   3f
        bra.s   5f
4:
        cmp.w   0(%a0,%d1.w),%d0
        bls.s   3f
5:
        bsr     w2_row
        tst.w   %d6
        bgt.s   2b
        addq.l  #2,%sp
        rts
3:      move.w  (%sp)+,%d0
        dbra    %d0,1b
        rts

| buffer d7 is to be shown now: the rest of its way at once (it was not ready: a late frame)
w2_ready:
1:      move.w  V_DX(%a5),%d0
        lsr.w   #4,%d0
        lea     V_WCOL(%a5),%a0
        move.w  %d7,%d1
        add.w   %d1,%d1
        tst.b   V_SKYMODE(%a5)
        beq.s   4f
        cmp.w   0(%a0,%d1.w),%d0
        ble.s   9f
        bra.s   5f
4:
        cmp.w   0(%a0,%d1.w),%d0
        bls.s   9f
5:
        bsr     w2_row
        bra.s   1b
9:      rts

| ---- each frame: the picture ($9A38's frame, as main.s's show) ------------------------------------------
w2_show:
        move.w  V_CX(%a5),%d0
.if W2PX == 2
        and.w   #0xFFFE,%d0
.endif
        cmp.w   V_DX(%a5),%d0
        beq.s   5f
        move.w  %d0,V_DX(%a5)                   | two pixels on: the next buffer
        and.w   #15,%d0
.if W2PX == 2
        lsr.w   #1,%d0
.endif
        move.w  %d0,%d7
        bsr     w2_ready
        move.w  V_K(%a5),%d1                    | its sprites in the other save area than the one still
        lea     V_AREA(%a5),%a0                 | to be taken off
        move.b  0(%a0,%d1.w),%d1
        eor.b   #1,%d1
        move.b  %d1,0(%a0,%d7.w)
        move.w  %d7,V_K(%a5)
        bsr.s   w2_xoff
        bsr.s   w2_hud
.ifdef STE
        fcall   w2_fine
.endif
        move.w  V_K(%a5),%d1
        bsr     window
        bra     set_base                        | (the sprites at the next frame's start: stage_sprites)
5:      bsr.s   w2_xoff
.ifdef STE
        bsr.s   w2_hud
        fcall   w2_fine
        rts
.else
        bra.s   w2_hud
.endif
w2_xoff:
        move.w  V_CX(%a5),%d0
        sub.w   V_DX(%a5),%d0
        move.w  %d0,V_XOFF(%a5)
.ifdef STE
        move.w  #0x0400,V_HSC(%a5)              | the STE: the camera's odd pixel by its fine scroll
        tst.w   %d0                             | (the VBL takes it with the screen address)
        beq.s   1f
        move.w  #0x0001,V_HSC(%a5)
1:
.endif
        rts
| The status stays in every buffer's margin; a buffer whose own is out of date gets it again.
w2_hud: lea     V_WHUDB(%a5),%a1
        move.w  V_K(%a5),%d0
        lsl.w   #2,%d0
        add.w   %d0,%a1
        move.w  V_HEARTS(%a5),%d0
        swap    %d0
        move.w  V_HEALTH(%a5),%d0
        cmp.l   (%a1),%d0
        beq.s   9f
        move.l  %d0,(%a1)
        move.w  V_K(%a5),%d1
        bsr     window
        move.l  %a0,-(%sp)
        lea     HUD_TOP*LINE(%a0),%a0
        bsr     clear_hud
        move.l  (%sp)+,%a0
        bsr     draw_hud
.ifdef STE
        move.w  V_K(%a5),%d0                    | (drawn where the screen shows it without fine scroll)
        lea     V_HUDSH(%a5),%a0
        clr.b   0(%a0,%d0.w)
.endif
        lea     V_HUDA(%a5),%a0                 | (tidy_old leaves it there)
        move.w  V_K(%a5),%d0
        lsl.w   #2,%d0
        clr.l   0(%a0,%d0.w)
9:      rts

.ifdef STE
        .section .text.late,"ax"
| ---- the STE's fine scroll: the margins stay where they are ----------------------------------------------
| With the fine scroll at 1 the screen shows the buffer a pixel further on, the margins too. So the buffer
| shown that way gets its status a pixel to the right (V_HUDSH), its picture's first column (pixel 32)
| black, and the column after its last (pixel 288, in the right margin) from the
| next buffer, which holds it 2 pixels in (pixel 286) when it is at its column (else it stays black for
| that frame); and back before the buffer moves on to its next column (V_EDGE: w2_row), the first column
| from the second. The blitter does the columns: two blits of 192 lines each way. The columns are a
| check build's option (STEDGE=1): they cost the crowded scenes many frames (w2_frog 19 lost of 632
| instead of 6, w2_lava 13 instead of 5); without them the picture's two edges move a pixel with the
| fine scroll.
w2_fine:
        move.w  V_K(%a5),%d7
        move.w  V_XOFF(%a5),%d6
        lea     V_HUDSH(%a5),%a0
        cmp.b   0(%a0,%d7.w),%d6
        beq.s   1f
        move.b  %d6,0(%a0,%d7.w)
        bsr     fe_hud
1:
.ifdef STEDGE
        lea     V_EDGE(%a5),%a0
        cmp.b   0(%a0,%d7.w),%d6
        beq.s   9f
        move.b  %d6,0(%a0,%d7.w)
        tst.w   %d6
        beq     fe_back
        bra     fe_on
.endif
9:      rts
| the status (24 lines of the left margin) a pixel right (d6 1) or back left (d6 0)
fe_hud: move.w  %d7,%d1
        move.w  V_DISP(%a5),%d0
        fcall   window
        lea     HUD_TOP*LINE(%a0),%a0
        moveq   #23,%d0
        tst.w   %d6
        beq.s   3f
2:      .irp    p,0,2,4,6
        lsr.w   \p(%a0)
        roxr.w  8+\p(%a0)
        .endr
        lea     LINE(%a0),%a0
        dbra    %d0,2b
        rts
3:      .irp    p,0,2,4,6
        lsl.w   8+\p(%a0)
        roxl.w  \p(%a0)
        .endr
        lea     LINE(%a0),%a0
        dbra    %d0,3b
        rts
.ifdef STEDGE
| a1 = buffer d7's picture, first line, group 2
fe_where:
        move.w  %d7,%d1
        move.w  V_DISP(%a5),%d0
        fcall   window
        lea     (W2TOP*LINE+16)(%a0),%a1
        rts
| the blitter's settings for 4 words a line, 192 lines: source a0 steps d0 a line, destination a1
fe_blit:
        lea     0xffff8a20.w,%a3
        move.w  #2,(%a3)+                       | 8A20
        move.w  %d0,(%a3)+                      | 8A22
        move.l  %a0,(%a3)+                      | 8A24
        move.w  %d1,(%a3)+                      | 8A28 end masks
        move.w  %d1,(%a3)+
        move.w  %d1,(%a3)+
        move.w  #2,(%a3)+                       | 8A2E
        move.w  %d3,(%a3)+                      | 8A30
        move.l  %a1,(%a3)+                      | 8A32
        move.w  #4,(%a3)+                       | 8A36
        move.w  #192,(%a3)+                     | 8A38
        move.w  %d2,(%a3)+                      | 8A3A HOP, op
        move.w  %d4,(%a3)                       | 8A3C go, HOG; skew
        rts
fe_on:  bsr     fe_where                        | the first column black
        move.l  %a1,%a0
        move.w  #LINE-6,%d3
        move.w  #0x8000,%d1
        move.w  #0x0200,%d2                     | 0
        move.w  #0xC000,%d4
        bsr     fe_blit
        move.w  %d7,-(%sp)                      | the next buffer at its column?
        addq.w  #1,%d7
        and.w   #W2BUFS-1,%d7
        fcall   w2_target
        lea     V_WCOL(%a5),%a0
        move.w  %d7,%d1
        add.w   %d1,%d1
        cmp.w   0(%a0,%d1.w),%d0
        bne.s   8f
        lea     V_WROW(%a5),%a0
        tst.w   0(%a0,%d1.w)
        bne.s   8f
        bsr     fe_where                        | its pixel 286 (group 17, bit 1) into our pixel 288 (group
        lea     15*8(%a1),%a0                   | 18, bit 15): skew 2 with the extra first read
        move.w  (%sp)+,%d7
        bsr     fe_where
        lea     16*8(%a1),%a1
        move.w  #LINE-8,%d0
        move.w  #0x8000,%d1
        move.w  #LINE-6,%d3
        move.w  #0x0203,%d2
        move.w  #0xC082,%d4                     | FXSR, skew 2
        bra     fe_blit
8:      move.w  (%sp)+,%d7
        rts
fe_back:
        bsr     fe_where                        | the first column back: from the second (a step to the
        lea     8(%a1),%a0                      | next column, which comes next, changes every word that is
        move.w  #LINE-6,%d0                     | not the same as the next one, so the rest are right)
        move.w  #0x8000,%d1
        move.w  #LINE-6,%d3
        move.w  #0x0203,%d2
        move.w  #0xC000,%d4
        bsr     fe_blit
fe_clr288:
        bsr     fe_where                        | pixel 288 black
        lea     16*8(%a1),%a1
        move.l  %a1,%a0
        move.w  #0x8000,%d1
        move.w  #LINE-6,%d3
        move.w  #0x0200,%d2
        move.w  #0xC000,%d4
        bra     fe_blit
.endif
        .text
.endif

| ---- Pit's world ----------------------------------------------------------------------------------------
| $AAE1: d0 = the map number at screen (y d2.b, x d3.b): the block at the camera + x (keeps d2, d3)
w2_sample:
        moveq   #0,%d0
        move.b  %d3,%d0
        add.w   V_CX(%a5),%d0
        and.w   #0xFFF0,%d0
        moveq   #0,%d1
        move.b  %d2,%d1
        lsr.w   #4,%d1
        add.w   %d1,%d0
        move.l  V_WMAP(%a5),%a0
        moveq   #0,%d1
        move.b  0(%a0,%d0.w),%d1
        move.l  V_WMT(%a5),%a0
        moveq   #0,%d0
        move.b  0(%a0,%d1.w),%d0
        rts

| $AB3E: while Pit is at x 128 or more the camera goes right a pixel and he goes back one, until the
| stage's last screen. It never goes left.
w2_camera:
        tst.b   V_SKYMODE(%a5)
        bne     sky_camera
        move.w  V_CX(%a5),%d0
        cmp.w   V_CXMAX(%a5),%d0
        bcc.s   9f
        cmp.b   #0x80,V_PX+1(%a5)
        bcs.s   9f
        subq.b  #1,V_PX+1(%a5)
        addq.w  #1,V_CX(%a5)
        move.w  #1,V_SCROLLED(%a5)
9:      bra     crystals

        .section .text.ovls,"ax"
sky_setup:
        move.l  16(%a4),%d0
        add.l   %a3,%d0
        move.l  %d0,V_STYPE2(%a5)
        far     stage_table,%a0
        add.l   #sky_etab-stage_table,%a0
        move.l  %a0,V_ETAB(%a5)
        clr.b   V_SKYKILL(%a5)
        clr.b   V_SKYSTATE(%a5)
        clr.w   V_SKYHP(%a5)
        clr.b   V_SKYEND(%a5)
        clr.w   V_SKYSC(%a5)
        clr.l   V_SKYBOSS(%a5)
        clr.l   V_SKYBOSS+4(%a5)
        clr.b   V_SKYREADY(%a5)
        rts

sky_camera:
        tst.b   V_SKYSTATE(%a5)
        bne.s   1f
        btst    #0,V_FC+1(%a5)
        bne.s   1f
        addq.w  #1,V_CX(%a5)
        move.w  #1,V_SCROLLED(%a5)
        cmp.w   #0x0C00,V_CX(%a5)
        bne.s   1f
        bsr     sky_loop
1:      cmp.b   #0xF5,V_PX+1(%a5)
        bcs.s   2f
        move.b  #0xF5,V_PX+1(%a5)
        bra.s   9f
2:      cmp.b   #0x10,V_PX+1(%a5)
        bcc.s   3f
        move.b  #0x10,V_PX+1(%a5)
        bra.s   9f
3:      cmp.b   #0x30,V_PY+1(%a5)
        bcc.s   9f
        move.b  #0x30,V_PY+1(%a5)
9:      bra     crystals_far

| $B613: return to screen 0 until 50 enemies have been defeated; the NES still displays screen 12.
sky_loop:
        cmp.b   #0x32,V_SKYKILL(%a5)
        bcc.s   9f                              | after 50 defeats, continue on to the boss
        add.w   #12,V_SKYSC(%a5)
        clr.w   V_CX(%a5)
        sub.w   #0x0C00,V_DX(%a5)
        lea     V_WCOL(%a5),%a0
        moveq   #W2BUFS-1,%d0
1:      sub.w   #0xC0,(%a0)+
        dbra    %d0,1b
        move.l  V_WMAP(%a5),%a0
        lea     (12*16*16)(%a0),%a1
        moveq   #63,%d0
2:      move.l  (%a1)+,(%a0)+
        dbra    %d0,2b
        lea     V_WDIFF(%a5),%a0
        moveq   #W2ROWS-1,%d0
3:      move.w  24(%a0),(%a0)                  | screen 12's differences, then screen 1
        lea     64(%a0),%a0
        dbra    %d0,3b
9:
        rts
        .even
        .text
