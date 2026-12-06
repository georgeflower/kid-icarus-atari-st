| The ending (area 9, bank 4 $805A), after Medusa (V_SKYEND): the story, then the credits; it asks for no
| sound. Part of the sky world's overlay. tools/make_w1.py keeps what the NES shows:
| pack 24 (ENDING.DAT), the story as a stream of changes to the screen: a word, the tiles' place; per change
| its frame, the number of cells (bit 15: 16 ST colours follow), the colours, per cell its place on the
| screen and its tile's place (both may pass 32 KB); $FFFF; the tiles (8 lines of 4 plane bytes). It is
| unpacked into scroll buffer 2 and drawn into buffer 0, which is shown.
| pack 25 (CREDITS.DAT), the credits: 272 rows of 32 tiles and the tiles, unpacked into stage_buf and
| scrolled up as the title is, a line every second frame, to the last line. Then fire, Space or Return:
| a new round from 1-1 with what Pit has kept (the treasures and the stage's things gone, score and
| skill 0). Q leaves.

E_CREDITS = 2050                                | the story's frames (make_w1.py END_CREDITS_AT)
C_TILES = 272*32                                | in stage_buf: the credits' rows, then their tiles
C_END   = 1937                                  | the last scroll position (CRED_END)
C_LINES = 272*8

ending:
        bsr     snd_stop
        bsr     w2_off
        clr.l   V_BOFF(%a5)
        clr.l   V_BOFF+4(%a5)
        bsr     e_slots
        moveq   #24,%d0
        bsr     pack_get_far
        move.l  V_BUF(%a5),%a1
        add.l   #2*BUFSIZE,%a1
        bsr     lz_unpack
        bsr     all_black_far
        move.l  V_BUF(%a5),%a0                  | buffer 0 black and shown
        move.w  #BUFSIZE/16-1,%d0
        moveq   #0,%d1
1:      move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        dbra    %d0,1b
        move.l  V_BUF(%a5),%a0
        bsr     set_base_far
        move.l  V_BUF(%a5),%a3
        add.l   #2*BUFSIZE,%a3
        moveq   #0,%d0
        move.w  (%a3)+,%d0
        lea     -2(%a3,%d0.l),%a4               | the tiles
        move.w  V_VBL(%a5),%d6                  | frame 0
2:      bsr     wait_vbl_far
        lea     V_KEYS(%a5),%a0
        tst.b   0x10(%a0)                       | Q
        bne     leave_far
        move.w  V_VBL(%a5),%d7
        sub.w   %d6,%d7                         | this frame (the VBLs gone by: the story keeps its time)
3:      cmp.w   (%a3),%d7                       | every change up to it ($FFFF: none more)
        bcs.s   6f
        addq.w  #2,%a3
        move.w  (%a3)+,%d1
        bpl.s   4f
        lea     0xffff8240.w,%a0
        moveq   #7,%d0
41:     move.l  (%a3)+,(%a0)+
        dbra    %d0,41b
        and.w   #0x7FFF,%d1
4:      subq.w  #1,%d1
        bmi.s   3b
5:      moveq   #0,%d2
        move.w  (%a3)+,%d2
.ifdef STE
        divu    #160,%d2                        | (the pack's places are for lines of 160 bytes)
        move.l  %d2,%d0
        swap    %d0
        and.l   #0xFFFF,%d0
        mulu    #LINE,%d2
        add.l   %d0,%d2
.endif
        move.l  V_BUF(%a5),%a1
        add.l   %d2,%a1
        moveq   #0,%d2
        move.w  (%a3)+,%d2
        lea     0(%a4,%d2.l),%a2
        moveq   #7,%d0
51:     move.b  (%a2)+,(%a1)
        move.b  (%a2)+,2(%a1)
        move.b  (%a2)+,4(%a1)
        move.b  (%a2)+,6(%a1)
        lea     LINE(%a1),%a1
        dbra    %d0,51b
        dbra    %d1,5b
        bra.s   3b
6:      cmp.w   #E_CREDITS,%d7
        bcs.s   2b

| the credits
        moveq   #25,%d0
        bsr     pack_get_far
        lea     stage_table(%pc),%a1
        add.l   #stage_buf-stage_table,%a1
        bsr     lz_unpack
        move.w  #-1,V_PICN(%a5)                 | (over the world's pictures)
        bsr     all_black_far
        move.l  V_BUF(%a5),%a0
        move.w  #4*BUFSIZE/16-1,%d0
        moveq   #0,%d1
1:      move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        dbra    %d0,1b
        clr.w   V_TU(%a5)
        clr.w   V_TFC(%a5)
        st      V_TPREV(%a5)
        moveq   #3,%d6
2:      move.w  #199,%d7
3:      bsr     c_put
        dbra    %d7,3b
        dbra    %d6,2b
        bsr     c_show
        lea     stage_table(%pc),%a0
        add.l   #credits_pal-stage_table,%a0
        bsr     set_colours_far
4:      bsr     wait_vbl_far
        lea     V_KEYS(%a5),%a0
        tst.b   0x10(%a0)                       | Q
        bne     leave_far
        bsr     pw_key                          | fire, Space or Return pressed at the end: a new round
        sne     %d0
        move.b  V_TPREV(%a5),%d1
        move.b  %d0,V_TPREV(%a5)
        not.b   %d1
        and.b   %d1,%d0
        move.w  V_TU(%a5),%d1
        cmp.w   #C_END,%d1
        bcs.s   5f
        tst.b   %d0
        bne.s   7f
        bra.s   4b
5:      addq.w  #1,V_TFC(%a5)
        btst    #0,V_TFC+1(%a5)
        bne.s   4b
        addq.w  #1,%d1
        move.w  %d1,V_TU(%a5)
        btst    #0,%d1
        bne.s   4b
        moveq   #3,%d6
6:      move.w  #198,%d7
        bsr.s   c_put
        move.w  #199,%d7
        bsr.s   c_put
        dbra    %d6,6b
        bsr.s   c_show
        bra.s   4b

| a new round from 1-1: the treasures, the stage's things, score and skill gone; weapons, strength,
| hearts, totals and health kept (and saved as the record)
7:      bsr     all_black_far
        clr.l   V_ITEMS(%a5)
        clr.b   V_SNAP+21(%a5)
        clr.w   V_SNAP+22(%a5)
        clr.w   V_FNUM(%a5)
        clr.w   V_W3(%a5)
        clr.b   V_SKYEND(%a5)
        clr.b   V_SKYMODE(%a5)
        clr.w   V_STAGE(%a5)
        bsr     game_clear_far
        bsr     rec_take
        bsr     e_slots
        bra     restart_far

e_slots:                                        | the sprites' save slots emptied
        move.l  V_SAVEP(%a5),%a0
        move.w  #2*SLOTS-1,%d0
1:      clr.w   (%a0)
        lea     SLOT(%a0),%a0
        dbra    %d0,1b
        rts

| buffer (V_TU & 7) / 2 at its window
c_show:
        move.w  V_TU(%a5),%d1
        and.w   #7,%d1
        lsr.w   #1,%d1
        move.w  V_TU(%a5),%d0
        add.w   #T_LOOP,%d0
        bsr     window_far
        bra     set_base_far

| window line d7 of buffer d6 (as t_put): credits line V_TU + 32 + d7. Keeps d6, d7.
c_put:
        moveq   #0,%d0
        move.w  V_TU(%a5),%d0
        add.w   #T_LOOP,%d0
        sub.w   %d6,%d0
        sub.w   %d6,%d0
        add.w   %d7,%d0
        divu    #RING,%d0
        swap    %d0
        move.w  %d0,%d5
        move.w  V_TU(%a5),%d0
        add.w   #VIEW_TOP,%d0
        add.w   %d7,%d0
        move.w  %d6,%d1
        mulu    #BUFSIZE/2,%d1
        move.l  V_BUF(%a5),%a1
        add.l   %d1,%a1
        add.l   %d1,%a1
        move.w  %d5,%d1
        mulu    #LINE,%d1
        add.l   %d1,%a1
        move.l  %a1,-(%sp)
        move.w  %d0,-(%sp)
        bsr.s   c_line
        move.w  (%sp)+,%d0
        move.l  (%sp)+,%a1
        cmp.w   #192,%d5
        bcc.s   9f
        add.l   #RING*LINE,%a1
        bra.s   c_line
9:      rts

| credits line d0 into the ST line at a1 (black past the last row)
c_line:
        lea     PF(%a1),%a1
        cmp.w   #C_LINES,%d0
        bcs.s   2f
        moveq   #31,%d2
1:      clr.l   (%a1)+
        dbra    %d2,1b
        rts
2:      lea     stage_table(%pc),%a2
        add.l   #stage_buf-stage_table,%a2
        lea     C_TILES(%a2),%a3
        move.w  %d0,%d1
        lsr.w   #3,%d1
        lsl.w   #5,%d1
        add.w   %d1,%a2
        and.w   #7,%d0
        lsl.w   #2,%d0
        add.w   %d0,%a3
        moveq   #15,%d2
1:      moveq   #0,%d3
        move.b  (%a2)+,%d3
        lsl.w   #5,%d3
        lea     0(%a3,%d3.w),%a4
        move.b  (%a4)+,(%a1)
        move.b  (%a4)+,2(%a1)
        move.b  (%a4)+,4(%a1)
        move.b  (%a4),6(%a1)
        moveq   #0,%d3
        move.b  (%a2)+,%d3
        lsl.w   #5,%d3
        lea     0(%a3,%d3.w),%a4
        move.b  (%a4)+,1(%a1)
        move.b  (%a4)+,3(%a1)
        move.b  (%a4)+,5(%a1)
        move.b  (%a4),7(%a1)
        addq.w  #8,%a1
        dbra    %d2,1b
        rts
