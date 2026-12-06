| The pause screen ($E1EA: START in a stage; Esc or Tab on the ST). $E3A9 draws it from the script at $E6AA and
| $E41F puts the items' sprites; tools/make_w1.py keeps its name table rows 2-26 as pause_map (with nothing
| had), and this puts in the numbers, the bars and the pictures. Esc or Tab goes back, Q leaves the game.
| d0 = 1 when the player chose to leave.

PZ_TOTAL        = 0                             | rows of pause_digits
PZ_SCORE        = 11
PZ_HEART        = 22
PZ_COUNT        = 33
PZ_STAGE        = 44

pause:
        st      V_SPAUSE(%a5)                   | ($DF: the sound engine's pause)
        bsr     all_black
        moveq   #23,%d0
        bsr     pack_get_far
        move.l  V_WIN(%a5),%d0                  | the screen's tiles, map and pictures are kept packed: they
        sub.l   V_BUF(%a5),%d0                  | are unpacked into a buffer that is not the one shown (the
.ifdef STE
        moveq   #-1,%d1                         | stage is drawn again in all four afterwards)
11:     addq.w  #1,%d1                          | (an STE's buffer is more than 64 KB: no divu)
        sub.l   #BUFSIZE,%d0
        bcc.s   11b
        move.w  %d1,%d0
.else
        divu    #BUFSIZE,%d0                    | stage is drawn again in all four afterwards)
.endif
        addq.w  #2,%d0
        and.w   #3,%d0
        bne.s   0f
        moveq   #1,%d0                          | buffer 0 holds the packed file
0:
.ifdef STE
        mulu    #BUFSIZE/2,%d0
        add.l   %d0,%d0
.else
        mulu    #BUFSIZE,%d0
.endif
        add.l   V_BUF(%a5),%d0
        move.l  %d0,V_UNP(%a5)
        move.l  %d0,%a1
        bsr     lz_unpack
        move.l  V_WIN(%a5),%a0                  | the margins black (the status is drawn again after)
        move.w  #199,%d0
1:      clr.l   (%a0)
        clr.l   4(%a0)
        clr.l   8(%a0)
        clr.l   12(%a0)
        clr.l   144(%a0)
        clr.l   148(%a0)
        clr.l   152(%a0)
        clr.l   156(%a0)
        lea     LINE(%a0),%a0
        dbra    %d0,1b
        move.l  V_UNP(%a5),%a2
        add.w   #o_pause_map,%a2                | the 25 rows of tiles
        moveq   #0,%d1
2:      moveq   #0,%d2
3:      moveq   #0,%d0
        move.b  (%a2)+,%d0
        bsr     p_tile
        addq.w  #1,%d2
        cmp.w   #32,%d2
        bne.s   3b
        addq.w  #1,%d1
        cmp.w   #25,%d1
        bne.s   2b

        lea     V_TSCORE(%a5),%a0               | TOTAL (row 4) and SCORE (6): 7 places to column 18
        bsr     get3
        moveq   #4,%d1
        moveq   #18,%d2
        moveq   #7,%d4
        moveq   #PZ_TOTAL,%d6
        bsr     p_num
        lea     V_SCORE(%a5),%a0
        bsr     get3
        moveq   #6,%d1
        moveq   #18,%d2
        moveq   #7,%d4
        moveq   #PZ_SCORE,%d6
        bsr     p_num
        moveq   #0,%d0                          | HEART (8): 3 places to column 15
        move.w  V_HEARTS(%a5),%d0
        moveq   #8,%d1
        moveq   #15,%d2
        moveq   #3,%d4
        moveq   #PZ_HEART,%d6
        bsr     p_num
        moveq   #0,%d0                          | the counts on row 24: bottles ($013C: 1 at most, 8 with the
        move.b  V_ITEMS(%a5),%d0                | barrel), hammers, feathers; tens only from 10
        and.b   #0x1F,%d0
        moveq   #1,%d1
        btst    #6,V_ITEMS(%a5)
        beq.s   4f
        moveq   #8,%d1
4:      cmp.w   %d1,%d0
        bls.s   5f
        move.w  %d1,%d0
5:      moveq   #6,%d2
        bsr     p_count
        moveq   #0,%d0
        move.b  V_ITEMS+2(%a5),%d0
        moveq   #11,%d2
        bsr     p_count
        moveq   #0,%d0
        move.b  V_ITEMS+1(%a5),%d0
        moveq   #16,%d2
        bsr     p_count
        tst.b   V_SKYMODE(%a5)
        beq.s   12f
        moveq   #4,%d0                          | the sky world follows the three regular worlds
        bra.s   13f
12:     move.w  V_STAGE(%a5),%d0                | STAGE w-s on row 13, columns 25 and 27 (the ST's stages:
        lsr.w   #2,%d0                          | four a world, the fourth its fortress; stage 3 is both
        addq.w  #1,%d0                          | fortresses so far: V_FNUM; World 3: V_W3)
        add.w   V_FNUM(%a5),%d0
        add.w   V_W3(%a5),%d0
        add.w   V_W3(%a5),%d0
13:
        moveq   #13,%d1
        moveq   #25,%d2
        moveq   #1,%d4
        moveq   #PZ_STAGE,%d6
        bsr     p_num
        moveq   #3,%d0
        and.w   V_STAGE(%a5),%d0
        addq.w  #1,%d0
        tst.b   V_SKYMODE(%a5)
        beq.s   14f
        moveq   #1,%d0
14:
        moveq   #13,%d1
        moveq   #27,%d2
        moveq   #1,%d4
        moveq   #PZ_STAGE,%d6
        bsr     p_num
        bsr     p_sprites
        bsr     p_map
        moveq   #0,%d7                          | (the torch's mark: its frames)

        move.l  V_WIN(%a5),%a0
        bsr     set_base_far
        lea     stage_table(%pc),%a0            | (far)
        add.l   #pause_pal-stage_table,%a0
        bsr     set_colours
6:      bsr     wait_vbl_far                        | wait for Esc/Tab let go and pressed again, or Q
        bsr     p_torch
        lea     V_KEYS(%a5),%a0
        tst.b   0x10(%a0)
        bne.s   8f
        moveq   #0,%d0
        move.b  0x01(%a0),%d0
        or.b    0x0F(%a0),%d0
        move.w  V_MENUPREV(%a5),%d1
        move.w  %d0,V_MENUPREV(%a5)
        tst.b   %d0
        beq.s   6b
        tst.w   %d1
        bne.s   6b
        bsr     all_black                       | back: the stage drawn again
        cmp.w   #3,V_STAGE(%a5)
        bne.s   7f
        bsr     fort_draw                       | (a fortress room and its words)
        bra.s   71f
7:      bsr     stage_view_far
71:
        move.l  V_SPAL(%a5),%a0
        bsr     set_colours
        clr.b   V_SPAUSE(%a5)
        moveq   #0,%d0
        rts
8:      clr.b   V_SPAUSE(%a5)
        moveq   #1,%d0
        rts

| A fortress's map (name table rows 4-11, columns 20-27; $9274 fills it with tile $7A when the fortress
| begins): shown once the map is had ($E240: black until then); the rooms come in while Pit has the pencil
| are marked ($9239: tile $13).
p_map:  cmp.w   #3,V_STAGE(%a5)
        bne.s   9f
        tst.b   V_HAVEMAP(%a5)
        beq.s   9f
        moveq   #0,%d5
1:      bsr.s   p_room
        addq.w  #1,%d5
        cmp.w   #64,%d5
        bne.s   1b
9:      rts
| room d5's place on the map drawn (keeps d5, d7)
p_room: move.l  V_UNP(%a5),%a0
        add.w   #o_pause_mapt,%a0
        move.w  %d5,%d1
        lsr.w   #3,%d1
        moveq   #7,%d2
        and.w   %d5,%d2
        lea     V_VISIT(%a5),%a1
        btst    %d2,0(%a1,%d1.w)
        beq.s   1f
        addq.w  #1,%a0
1:      moveq   #0,%d0
        move.b  (%a0),%d0
        addq.w  #2,%d1                          | (NES row 4 is the window's row 2)
        add.w   #20,%d2
        bra     p_tile
| $E29E: with the torch, a mark on Pit's room, 8 frames in every 16 (d7 counts the frames)
p_torch:
        cmp.w   #3,V_STAGE(%a5)
        bne.s   9f
        tst.b   V_TORCH(%a5)
        beq.s   9f
        moveq   #7,%d0
        and.w   %d7,%d0
        bne.s   8f
        moveq   #0x3F,%d5
        and.w   V_ROOM(%a5),%d5
        btst    #3,%d7
        bne.s   2f
        moveq   #7,%d0                          | shown: sprite tile $0A at x $A0 + 8 * column, y $1F + 8 * row
        and.w   %d5,%d0
        lsl.w   #3,%d0
        add.w   #0xA0,%d0
        move.w  %d5,%d3
        and.w   #0x38,%d3
        add.w   #0x1F,%d3
        moveq   #22,%d1
        moveq   #8,%d6
        move.w  %d7,-(%sp)
        bsr     p_pic
        move.w  (%sp)+,%d7
        bra.s   8f
2:      tst.b   V_HAVEMAP(%a5)                  | away: the room's place again, or black
        beq.s   3f
        bsr.s   p_room
        bra.s   8f
3:      move.w  %d5,%d1
        lsr.w   #3,%d1
        addq.w  #4,%d1
        moveq   #7,%d2
        and.w   %d5,%d2
        add.w   #20,%d2
        moveq   #10,%d0
        moveq   #PZ_TOTAL,%d6
        move.w  %d7,-(%sp)
        bsr     p_digit
        move.w  (%sp)+,%d7
8:      addq.w  #1,%d7
9:      rts

p_count:
        moveq   #24,%d1
        moveq   #2,%d4
        moveq   #PZ_COUNT,%d6
| d0.l a number, d4 places ending at row d1, column d2 (in NES rows), leading zeros blank but the last place;
| d6 the row of pause_digits
p_num:
1:      bsr.s   div10
        move.w  %d3,%d0
        bsr.s   p_digit
        move.l  %d5,%d0
        subq.w  #1,%d2
        subq.w  #1,%d4
        beq.s   9f
        tst.l   %d0
        bne.s   1b
2:      moveq   #10,%d0                         | blank
        bsr.s   p_digit
        subq.w  #1,%d2
        subq.w  #1,%d4
        bne.s   2b
9:      rts
p_digit:
        move.l  V_UNP(%a5),%a0
        add.w   #o_pause_digits,%a0
        add.w   %d6,%a0
        move.b  0(%a0,%d0.w),%d0
        bra.s   p_tile_row

| d0.l / 10: the quotient into d5, the remainder into d3
div10:
        move.l  %d0,%d5
        clr.w   %d5
        swap    %d5
        divu    #10,%d5                         | remainder : high quotient
        move.w  %d5,%d3
        move.w  %d0,%d5
        divu    #10,%d5                         | remainder : low quotient
        swap    %d3
        move.w  %d5,%d3
        swap    %d5
        exg     %d3,%d5                         | d5 = the quotient, d3.w = the remainder
        rts

| Tile d0 (of pause_tiles) at NES row d1 + 2 (window row d1), column d2. Keeps d1, d2.
p_tile_row:
        subq.w  #2,%d1
        bsr.s   p_tile
        addq.w  #2,%d1
        rts
p_tile:
        lsl.w   #5,%d0
        move.l  V_UNP(%a5),%a0
        add.w   #o_pause_tiles,%a0
        add.w   %d0,%a0
        move.w  %d1,%d0
        mulu    #8*LINE,%d0
        move.l  V_WIN(%a5),%a1
        add.l   %d0,%a1
        move.w  %d2,%d0
        lsr.w   #1,%d0
        lsl.w   #3,%d0
        add.w   %d0,%a1
        move.w  %d2,%d0
        and.w   #1,%d0
        lea     PF(%a1,%d0.w),%a1
        moveq   #7,%d0
1:      move.b  (%a0)+,(%a1)
        move.b  (%a0)+,2(%a1)
        move.b  (%a0)+,4(%a1)
        move.b  (%a0)+,6(%a1)
        lea     LINE(%a1),%a1
        dbra    %d0,1b
        rts

| $E41F: the items' sprites. Screen line = OAM y + 1, the window starts at NES line 16.
p_sprites:
        lea     V_SNAP+21(%a5),%a2              | $E5A0: the treasures ($0153-$0155) at x 124 + 20 i, y 135:
        moveq   #124,%d0                        | 1 the ball (23); 2, which only the sky world sets ($9E2E),
        moveq   #2,%d7                          | the treasure itself (24 + i). The ST's record keeps 1.
        moveq   #24,%d2
1:      move.w  %d2,%d1
        tst.b   V_SKYMODE(%a5)
        bne.s   2f
        moveq   #23,%d1
        tst.b   (%a2)
        beq.s   3f
2:      move.w  #135,%d3
        moveq   #16,%d6
        bsr     p_pic
3:      addq.w  #1,%a2
        add.w   #20,%d0
        addq.w  #1,%d2
        dbra    %d7,1b
        move.w  V_HEALTH(%a5),%d4               | the health cells at y 79, x 104 + 8 i
        move.w  V_BARS(%a5),%d7
        move.w  #104,%d0
1:      moveq   #13,%d1                         | full: $80
        subq.w  #8,%d4
        bcc.s   2f
        addq.w  #8,%d4                          | the last: $80 + 7 - health (0: $87, empty)
        moveq   #20,%d1
        sub.w   %d4,%d1
        moveq   #0,%d4
2:      moveq   #79,%d3
        moveq   #8,%d6
        bsr     p_pic
        addq.w  #8,%d0
        dbra    %d7,1b
        move.w  #104,%d0                        | strength: strength + 1 arrows at y 95 (5 at most)
        move.w  V_STR(%a5),%d7
        cmp.w   #4,%d7
        bls.s   3f
        moveq   #4,%d7
3:      moveq   #21,%d1
        moveq   #95,%d3
        moveq   #8,%d6
        bsr     p_pic
        addq.w  #8,%d0
        dbra    %d7,3b
        lea     V_WKIND(%a5),%a2                | the weapons in the list's order at x 44, 64, 84, y 135
        moveq   #44,%d0
        moveq   #2,%d7
4:      moveq   #0,%d1
        move.b  (%a2)+,%d1
        beq.s   7f                              | the list ends
        bmi.s   6f                              | lost ($90-$B0 + state): not shown
        subq.w  #1,%d1
        lea     V_WEAP(%a5),%a0
        move.b  0(%a0,%d1.w),%d3                | state 1: the pictures of $E647, else the next three
        and.b   #3,%d3
        cmp.b   #1,%d3
        bne.s   5f
        addq.w  #3,%d1
5:      move.w  #135,%d3
        moveq   #16,%d6
        bsr.s   p_pic
6:      add.w   #20,%d0
        dbra    %d7,4b
7:      move.b  V_ITEMS(%a5),%d2                | the bottle at (175, 44), or the barrel at (175, 40)
        beq.s   8f
        moveq   #40,%d0
        moveq   #7,%d1
        and.b   #0xC0,%d2
        bne.s   7f
        moveq   #44,%d0
        moveq   #6,%d1
7:      bsr.s   p_pic175
8:      moveq   #84,%d0                         | the hammer, the feather
        moveq   #8,%d1
        tst.b   V_ITEMS+2(%a5)
        beq.s   1f
        bsr.s   p_pic175
1:      move.w  #124,%d0
        moveq   #9,%d1
        tst.b   V_ITEMS+1(%a5)
        beq.s   2f
        bsr.s   p_pic175
2:      move.w  #164,%d0                        | the torch, the pencil
        moveq   #10,%d1
        tst.b   V_TORCH(%a5)
        beq.s   3f
        bsr.s   p_pic175
3:      move.w  #204,%d0
        moveq   #11,%d1
        tst.b   V_PENCIL(%a5)
        beq.s   4f
        bsr.s   p_pic175
4:      tst.b   V_ITEMS+3(%a5)                  | the card at (135, 204)
        beq.s   9f
        move.w  #204,%d0
        moveq   #12,%d1
        move.w  #135,%d3
        moveq   #16,%d6
        bra.s   p_pic
9:      rts
p_pic175:
        move.w  #175,%d3
        moveq   #16,%d6
| picture d1 of pause_gfx at x d0, OAM y d3, d6 lines; keeps d0, d2, d4, d7, a2
p_pic:
        movem.l %d0/%d2/%d4/%d7/%a2,-(%sp)
        move.l  V_UNP(%a5),%a0
        add.w   #o_pause_gfx,%a0
        mulu    #16*10,%d1
        add.l   %d1,%a0
        sub.w   #15,%d3                         | the window's line
        move.w  %d0,%d5
        and.w   #15,%d5
        lsr.w   #4,%d0
        lsl.w   #3,%d0
        mulu    #LINE,%d3
        move.l  V_WIN(%a5),%a1
        add.l   %d3,%a1
        lea     PF(%a1,%d0.w),%a1
        subq.w  #1,%d6
1:      moveq   #0,%d0                          | the mask (1 = the picture), then 1 = keep
        move.w  (%a0)+,%d0
        swap    %d0
        lsr.l   %d5,%d0
        not.l   %d0
        move.l  %a1,%a2
        moveq   #3,%d7
2:      moveq   #0,%d1
        move.w  (%a0)+,%d1
        swap    %d1
        lsr.l   %d5,%d1
        swap    %d0
        swap    %d1
        and.w   %d0,(%a2)
        or.w    %d1,(%a2)
        swap    %d0
        swap    %d1
        and.w   %d0,8(%a2)
        or.w    %d1,8(%a2)
        addq.w  #2,%a2
        dbra    %d7,2b
        lea     LINE(%a1),%a1
        dbra    %d6,1b
        movem.l (%sp)+,%d0/%d2/%d4/%d7/%a2
        rts
