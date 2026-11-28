| The title (bank 1 $A05A, area 0): name tables 0 and 2 one above the other, 480 lines ("PUSH START BUTTON",
| then the logo with its sparkle and the clouds), scrolled up a line every second frame, held for 128 frames
| whenever one of them reaches the top ($A209); START goes to the menu. tools/make_w1.py keeps the picture
| as 60 rows of tiles, packed; it is unpacked into stage_buf.
| On the ST the four scroll buffers hold it as they hold a stage (buffer k: picture line w at slot
| (w - 2k) mod 200, the window moving two lines every second step), the ST's window starting 32 lines below
| the NES's screen. Fire, Space or Return goes on (d0 = 0), Q leaves (d0 = -1).

T_TILES = 60*32                                 | in stage_buf: the rows of tiles, then the tiles
T_LOOP  = 2400                                  | V_TU's round: 480 and 200 both divide it

title:
        lea     stage_table(%pc),%a0
        add.l   #title_pack-stage_table,%a0
        lea     stage_table(%pc),%a2
        add.l   #title_pack_end-stage_table,%a2
        lea     stage_table(%pc),%a1
        add.l   #stage_buf-stage_table,%a1
        bsr     lz_unpack
        bsr     all_black
        move.l  V_BUF(%a5),%a0                  | the buffers black
        move.w  #4*BUFSIZE/16-1,%d0
        moveq   #0,%d1
1:      move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        dbra    %d0,1b
        clr.w   V_TU(%a5)
        clr.w   V_TS(%a5)
        clr.w   V_TFC(%a5)
        st      V_TPREV(%a5)                    | (fire must be let go first)
        moveq   #3,%d6                          | every buffer: the 200 lines of the window
2:      move.w  #199,%d7
3:      bsr     t_put
        dbra    %d7,3b
        dbra    %d6,2b
        bsr     t_show
        lea     stage_table(%pc),%a0
        add.l   #title_pal-stage_table,%a0
        bsr     set_colours
        bsr     snd_stop                        | $A0A5: the title's tune
        snd     4,0x10
4:      bsr     wait_vbl
        lea     V_KEYS(%a5),%a0
        tst.b   0x10(%a0)                       | Q
        bne     8f
        bsr     pw_key                          | fire, Space or Return pressed: on
        sne     %d0
        move.b  V_TPREV(%a5),%d1
        move.b  %d0,V_TPREV(%a5)
        not.b   %d1
        and.b   %d1,%d0
        bne     7f
        addq.w  #1,V_TFC(%a5)                   | $A209: on even frames, after 128 still, a line on
        btst    #0,V_TFC+1(%a5)
        bne     4b
        cmp.w   #0x80,V_TFC(%a5)
        bcs     4b
        move.w  V_TS(%a5),%d0
        addq.w  #1,%d0
        cmp.w   #480,%d0
        bcs.s   5f
        moveq   #0,%d0
5:      move.w  %d0,V_TS(%a5)
        ext.l   %d0
        divu    #240,%d0
        swap    %d0
        tst.w   %d0                             | a name table at the top: held again
        bne.s   6f
        clr.w   V_TFC(%a5)
6:      move.w  V_TU(%a5),%d0                   | the ST's lines
        addq.w  #1,%d0
        cmp.w   #T_LOOP,%d0
        bcs.s   61f
        moveq   #0,%d0
61:     move.w  %d0,V_TU(%a5)
        btst    #0,%d0
        bne     4b
        moveq   #3,%d6                          | two lines more at the bottom of every buffer
62:     move.w  #198,%d7
        bsr.s   t_put
        move.w  #199,%d7
        bsr.s   t_put
        dbra    %d6,62b
        bsr.s   t_show
        bra     4b
7:      bsr     snd_stop                        | $A0BA
        moveq   #0,%d0
        rts
8:      moveq   #-1,%d0
        rts

| buffer (V_TU & 7) / 2 at its window
t_show:
        move.w  V_TU(%a5),%d1
        and.w   #7,%d1
        lsr.w   #1,%d1
        move.w  V_TU(%a5),%d0
        add.w   #T_LOOP,%d0
        bsr     window
        bra     set_base

| window line d7 of buffer d6: picture line (V_TU + 32 + d7) mod 480 at slot (V_TU - 2 d6 + d7) mod 200, and
| again 200 lines lower when the slot is under 192. Keeps d6, d7.
t_put:
        moveq   #0,%d0
        move.w  V_TU(%a5),%d0
        add.w   #T_LOOP,%d0
        sub.w   %d6,%d0
        sub.w   %d6,%d0
        add.w   %d7,%d0
        divu    #RING,%d0
        swap    %d0
        move.w  %d0,%d5                         | the slot
        moveq   #0,%d0
        move.w  V_TU(%a5),%d0
        add.w   #VIEW_TOP,%d0
        add.w   %d7,%d0
        divu    #480,%d0
        swap    %d0                             | the picture line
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
        bsr.s   t_line
        move.w  (%sp)+,%d0
        move.l  (%sp)+,%a1
        cmp.w   #192,%d5
        bcc.s   9f
        add.l   #RING*LINE,%a1
        bra.s   t_line
9:      rts

| picture line d0 into the ST line at a1 (its playfield)
t_line:
        lea     stage_table(%pc),%a2
        add.l   #stage_buf-stage_table,%a2
        lea     T_TILES(%a2),%a3
        move.w  %d0,%d1
        lsr.w   #3,%d1
        lsl.w   #5,%d1
        add.w   %d1,%a2                         | the row of tiles
        and.w   #7,%d0
        lsl.w   #2,%d0
        add.w   %d0,%a3                         | the line in a tile
        lea     PF(%a1),%a1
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
