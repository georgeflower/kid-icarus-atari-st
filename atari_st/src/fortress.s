| World 1's fortress (area 3, stage 1-4; bank 5). A maze of rooms, 8 a row ($46 = V_ROOM); each room one
| screen of 16 x 15 metatiles built from a layout and opened at its sides ($916F, tools/fortress.py). Pit
| goes through a side door ($2A, $9931) to the next room left or right, up through an opening in the top
| ($2E/$2F, up held, $990B) and down through one in the floor ($68/$69, down held, $9941). Going out: 47
| frames still ($3A & 15 = 2, the fade $E173), then the next room ($911A, $916F) and Pit where he comes in
| ($9807: by the way he left, $47).
| On the ST a room is a stage of 15 rows (the stage's drawing, Pit's own movement and samples): the camera at
| -2, as the fortress samples the map ($8B0B: row (y - 2) / 16) and shows it 2 lines down.
| Its enemies: fortobj.s, fortmore.s, fortboss.s. Not done yet: the fade, the shop, the map's screen.

F_ROOM0 = 0x1B                                  | the first room
F_CAM   = -2

| new_stage for the fortress
fort_start:
        moveq   #19,%d0                         | the fortress's code (an overlay in the play build)
        bsr     ovl_load
        moveq   #3,%d0                          | the fortress's pack: 65 entries of start and end (the
        move.w  V_FNUM(%a5),%d1                 | rooms', then the blocks'), its tables (FH_...), then those
        beq.s   0f                              | packs (World 2's fortress: pack 9, World 3's 17)
        moveq   #9,%d0
        subq.w  #1,%d1
        beq.s   0f
        moveq   #17,%d0
0:      bsr     pack_get_far
.ifdef DISKDATA
        move.l  %a0,%a2                         | (read from the disk it is in the scroll buffers' memory:
        move.l  V_PACKB(%a5),%a1                | the table, tables and rooms' packs, all that comes before the
        move.l  %a1,V_FPACK(%a5)                | blocks', go into the pack buffer, where they stay)
        move.w  #-1,V_PACKN(%a5)
        move.l  64*8(%a0),%d0
1:      move.b  (%a2)+,(%a1)+
        subq.l  #1,%d0
        bne.s   1b
.else
        move.l  %a0,V_FPACK(%a5)
.endif
        move.l  %a0,%a2                         | the blocks into stage_buf
        add.l   64*8+4(%a0),%a2
        add.l   64*8(%a0),%a0
        lea     stage_table(%pc),%a1
        add.l   #stage_buf-stage_table,%a1
        bsr     lz_unpack
        move.l  V_FPACK(%a5),%a2
        lea     FH_ETAB(%a2),%a0
        move.l  %a0,V_ETAB(%a5)
        lea     stage_table(%pc),%a0
        add.l   #stage_buf-stage_table,%a0
        move.l  %a0,V_SMT(%a5)
        move.l  %a0,%a1
        add.l   FH_SPR(%a2),%a1
        move.l  %a1,V_FPIC(%a5)
        add.l   FH_BLOCKS(%a2),%a0
        move.l  %a0,V_SGFX(%a5)
        lea     240(%a0),%a0
        move.l  %a0,V_SCOLL(%a5)
        move.w  #15,V_SROWS(%a5)
        move.w  #240,V_SLINES(%a5)
        lea     FH_PAL(%a2),%a0
        move.l  %a0,V_SPAL(%a5)
        move.l  #FORT_FB+160,V_FTR(%a5)         | the treasure's picture, the burst's, the boss's room, his
        move.l  #FORT_FB,V_FBD(%a5)             | health ($9142: $9117[world_kind], 100 and 200)
        move.w  #0x37,V_FBOSSRM(%a5)
        move.w  #100,V_BOSSHP(%a5)
        move.w  V_FNUM(%a5),%d0
        beq.s   0f
        move.w  #200,V_BOSSHP(%a5)
        subq.w  #1,%d0
        bne.s   1f
        move.l  #FORT2_TR,V_FTR(%a5)
        move.l  #FORT2_BOSS+640,V_FBD(%a5)
        move.w  #0x2E,V_FBOSSRM(%a5)
        bra.s   0f
1:      move.l  #FORT3_TR,V_FTR(%a5)            | (World 3's: Pandora in room $07)
        move.l  #FORT3_BOSS+1440,V_FBD(%a5)
        move.w  #0x07,V_FBOSSRM(%a5)
0:
        move.w  #F_ROOM0,V_ROOM(%a5)
.ifdef TEST_ROOM
        move.w  #TEST_ROOM,V_ROOM(%a5)          | test build: the room of the NES state
.endif
        clr.w   V_FDIR(%a5)
        clr.w   V_EGG(%a5)                      | ($92DD)
        clr.w   V_HAM(%a5)
        clr.w   V_CENT(%a5)
.ifdef BOSSHP
        move.w  #BOSSHP,V_BOSSHP(%a5)           | check build: his health, and three centurions
        move.w  #3,V_CENT(%a5)
.endif
        clr.w   V_FRD(%a5)
        clr.b   V_MAPT(%a5)                     | (the room's tables are fresh)
        clr.l   V_VISIT(%a5)                    | ($9274: the map's rooms unmarked)
        clr.l   V_VISIT+4(%a5)
        clr.w   V_TXS(%a5)
        clr.w   V_FLY(%a5)
        clr.w   V_SCROLLED(%a5)                 | (no camera)
        bsr     stage_objects_far
        bsr     fort_enter
        move.w  #5,V_FSTATE(%a5)
        bsr     fort_room
        bsr     shop_stock
        bsr     fort_place
        move.l  V_SPAL(%a5),%a0
        bra     set_colours

| $916F: the room's map, then Pit where he comes in ($9807), then the picture
fort_room:
        tst.w   V_FPRE(%a5)                     | (its blocks unpacked while Pit went out: fort_pre)
        bmi.s   0f
        bsr     fort_unpack
0:      move.l  V_SGFX(%a5),%a0                 | the map numbers from the blocks; two empty rows below
        move.l  V_SCOLL(%a5),%a1
        move.l  V_FPACK(%a5),%a2
        lea     FH_MT(%a2),%a2
        move.w  #239,%d0
        moveq   #0,%d1
1:      move.b  (%a0)+,%d1
        move.b  0(%a2,%d1.w),(%a1)+
        dbra    %d0,1b
        moveq   #7,%d0
2:      clr.l   (%a1)+
        dbra    %d0,2b
        move.w  #F_CAM,V_CAM(%a5)
        move.w  V_ROOM(%a5),%d0                 | the layout byte: the hospital, a shop
        and.w   #0x3F,%d0
        move.l  V_FPACK(%a5),%a0
        lea     FH_LAY(%a0),%a0
        moveq   #0,%d1
        move.b  0(%a0,%d0.w),%d1
        move.w  %d1,V_FLAY(%a5)
        clr.w   V_FRD(%a5)
        tst.b   V_PENCIL(%a5)                   | $9239: with the pencil the room is marked on the map
        beq.s   3f
        move.w  V_ROOM(%a5),%d0
        moveq   #7,%d1
        and.w   %d0,%d1
        lsr.w   #3,%d0
        and.w   #7,%d0
        lea     V_VISIT(%a5),%a0
        bset    %d1,0(%a0,%d0.w)
3:      bsr     text_reset
        clr.l   V_ARR(%a5)                      | no arrows
        clr.l   V_ARR+4(%a5)
        move.b  #0xF8,V_ARR(%a5)
        move.b  #0xF8,V_ARR+4(%a5)
        bsr     fort_clear                      | $EF02
        tst.w   V_FPRE(%a5)                     | (its picture made while Pit went out)
        bpl     fort_draw
        clr.w   V_FPRE(%a5)
        bra     fort_pdone
| The room made while Pit went out (fort_pre): buffers 1 and the two not shown hold it, with its status;
| now into the one shown too, and the variables as fort_draw leaves them.
fort_pdone:
        bsr     fort_vars
        moveq   #1,%d1
        move.w  V_DISP(%a5),%d0
        bsr     window_far
        move.l  %a0,-(%sp)
        move.w  V_FPX(%a5),%d1
        move.w  V_DISP(%a5),%d0
        bsr     window_far
        move.l  (%sp)+,%a1
        bsr     room_copy
        lea     V_HUDA(%a5),%a0                 | (the status is drawn: fort_view)
        clr.l   (%a0)+
        clr.l   (%a0)+
        clr.l   (%a0)+
        clr.l   (%a0)+
        moveq   #-2,%d0                         | the row's numbers: to be drawn (fort_draw)
        move.l  %d0,V_FST(%a5)
        move.l  %d0,V_FST+4(%a5)
        move.l  %d0,V_FST+8(%a5)
        move.l  %d0,V_FST+12(%a5)
        lea     V_TXD3(%a5),%a0                 | (room_copies: the third buffer's text, none; buffer 1
        moveq   #TXSIZE/4-1,%d0                 | the clean copy)
0:      move.l  #-1,(%a0)+
        dbra    %d0,0b
        move.l  V_SAVEP(%a5),%a0                | (and its save records: none)
        moveq   #SLOTS-1,%d0
0:      clr.w   8(%a0)
        lea     SLOT(%a0),%a0
        dbra    %d0,0b
        moveq   #1,%d1
        move.w  V_DISP(%a5),%d0
        bsr     window_far
        move.l  %a0,V_PWIN(%a5)
        move.w  #1,V_PRIS(%a5)
        move.w  V_K(%a5),%d1
        move.w  V_DISP(%a5),%d0
        bsr     window_far
        move.l  %a0,V_WIN(%a5)
        bra     set_base_far
| the room's blocks into V_SGFX
fort_unpack:
        move.w  V_ROOM(%a5),%d0
        lsl.w   #3,%d0
        move.l  V_FPACK(%a5),%a0
        move.l  4(%a0,%d0.w),%d1
        lea     0(%a0,%d1.l),%a2
        move.l  0(%a0,%d0.w),%d1
        add.l   %d1,%a0
        move.l  V_SGFX(%a5),%a1
        bra     lz_unpack
| the room's picture: buffer 3, its words, and the same into buffer 2 (the second: V_BOFF -2)
fort_draw:
        bsr     fort_view
        bsr     fort_status
        moveq   #14,%d0                         | the status's centurion (sprites at (46, 192)): for good
        moveq   #39,%d1
        moveq   #46,%d2
        move.w  #199,%d3
        bsr     f_pic16
        move.l  V_SAVEP(%a5),%a0
        add.l   #39*SLOT,%a0
        clr.w   (%a0)
        moveq   #-2,%d0                         | the row's numbers: to be drawn
        move.l  %d0,V_FST(%a5)
        move.l  %d0,V_FST+4(%a5)
        move.l  %d0,V_FST+8(%a5)
        move.l  %d0,V_FST+12(%a5)
| The room in buffer 3 (window V_DISP) into buffers 2, 0 and 1; buffer 1 is the clean copy from here on
| (V_PRIS). The chambers use it too (chamber.s).
room_copies:
        lea     V_TXD3(%a5),%a0                 | (the third buffer's text: none)
        moveq   #TXSIZE/4-1,%d0
0:      move.l  #-1,(%a0)+
        dbra    %d0,0b
        move.l  V_SAVEP(%a5),%a0                | (and its save records: none)
        moveq   #SLOTS-1,%d0
0:      clr.w   8(%a0)
        lea     SLOT(%a0),%a0
        dbra    %d0,0b
        moveq   #3,%d1
        move.w  V_DISP(%a5),%d0
        bsr     window_far
        move.l  %a0,%a1
        moveq   #2,%d1
        move.w  V_DISP(%a5),%d0
        bsr     window_far
        bsr.s   1f
        moveq   #3,%d1
        move.w  V_DISP(%a5),%d0
        bsr     window_far
        move.l  %a0,%a1
        moveq   #0,%d1
        move.w  V_DISP(%a5),%d0
        bsr     window_far
        bsr.s   1f
        moveq   #3,%d1                          | and into buffer 1, which stays clean: what the sprites
        move.w  V_DISP(%a5),%d0                 | cover is put back from it (fort_restore), so nothing is
        bsr     window_far                          | saved under them. Anything drawn into the room later (the
        move.l  %a0,%a1                         | status) has to go into all three.
        moveq   #1,%d1
        move.w  V_DISP(%a5),%d0
        bsr     window_far
        move.l  %a0,V_PWIN(%a5)
        move.w  #1,V_PRIS(%a5)
| window a1 into window a0 (200 lines)
room_copy:
1:      move.w  #200*LINE/16-1,%d0
2:      move.l  (%a1)+,(%a0)+
        move.l  (%a1)+,(%a0)+
        move.l  (%a1)+,(%a0)+
        move.l  (%a1)+,(%a0)+
        dbra    %d0,2b
        rts

| restore_sprites in the fortress: what buffer d0's sprites covered, from the clean copy
fort_restore:
        move.w  %d0,-(%sp)
        move.w  %d0,%d1
        move.w  V_DISP(%a5),%d0
        bsr     window_far
        move.l  V_PWIN(%a5),%d4
        sub.l   %a0,%d4                         | from this buffer's window to the copy's
        move.w  (%sp)+,%d0
        move.l  V_SAVEP(%a5),%a2
        lea     SLOTS*SLOT(%a2),%a2
        tst.w   %d0
        bne.s   0f
        addq.w  #8,%a2                          | (buffer 0's records)
0:      lea     V_AREA(%a5),%a3
        move.b  0(%a3,%d0.w),%d0
        and.w   #1,%d0
        mulu    #SLOTS*SLOT,%d0
        add.l   %d0,%a2
        moveq   #SLOTS-1,%d3
1:      lea     -SLOT(%a2),%a2
        move.w  (%a2),%d2
        beq.s   3f
        and.w   #0x3FFF,%d2                     | (a slot left from an upright stage: its flags, main.s)
        clr.w   (%a2)
        move.l  2(%a2),%a1
        move.l  %a1,%a0
        add.l   %d4,%a0
        subq.w  #1,%d2
2:      move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        lea     LINE-16(%a0),%a0
        lea     LINE-16(%a1),%a1
        dbra    %d2,2b
3:      dbra    %d3,1b
        rts

| The fortress's picture each frame. The camera never moves there, so the room is kept in three buffers (3,
| and 2 and 0 with their lines lower in the ring, V_BOFF, so that all start on a screen address) shown in
| turn: the sprites are taken off and drawn in one that is neither on screen nor about to be (a frame that
| ends late leaves its buffer waiting for the next VBL while the next frame is drawn in the third), with no
| waiting for the beam.
fort_show:
        cmp.w   #3,V_FSTATE(%a5)                | going out the picture stands still (the next room is made
        beq.s   9f                              | in the buffers not shown: fort_pre), from the frame after
        cmp.w   #2,V_FSTATE(%a5)                | Pit's last
        bne.s   0f
        tst.w   V_FT(%a5)
        beq.s   0f
9:      rts
0:      bsr.s   room_turn
        pmark 5
        tst.w   V_FRD(%a5)                      | a statue gone: its map row again, here and (the first
        beq.s   3f                              | time) in the clean copy
        move.w  V_FRDROW(%a5),%d6
        lsl.w   #4,%d6
        moveq   #15,%d5
2:      move.w  %d6,%d0
        move.w  V_K(%a5),%d1
        bsr     render_line_far
        cmp.w   #3,V_FRD(%a5)
        bne.s   21f
        move.w  %d6,%d0
        moveq   #1,%d1
        bsr     render_line_far
21:     addq.w  #1,%d6
        dbra    %d5,2b
        subq.w  #1,V_FRD(%a5)
3:      cmp.w   #0x15,V_FLAY(%a5)
        bcs.s   4f
        bsr     fort_text
4:      bsr     f_status
        pmark 6
        bsr     draw_sprites_far
        pmark 7
        move.l  V_WIN(%a5),%a0
        bra     set_base_far
| The next of the three buffers: its sprites taken off, its window in V_WIN, its status brought up to date
| (and the clean copy's). The chambers use it too.
room_turn:
        move.w  V_K(%a5),%d0                    | 3, 2, 0 in turn
        subq.w  #1,%d0
        bpl.s   0f
        moveq   #3,%d0
0:      cmp.w   #1,%d0
        bne.s   0f
        moveq   #0,%d0
0:      move.w  %d0,V_K(%a5)
        move.w  %d0,V_OLDK(%a5)
        seq     %d1                             | (buffer 0's save records: 8 bytes into the slots)
        and.w   #8,%d1
        move.w  %d1,V_SLOFF(%a5)
        bsr     restore_sprites_far
        move.w  V_K(%a5),%d1
        move.w  V_DISP(%a5),%d0
        bsr     window_far
        move.l  %a0,V_WIN(%a5)
        bsr     fort_bi
        add.w   %d0,%d0
        lea     V_FHUD(%a5),%a1                 | the status, if this buffer's is out of date
        add.w   %d0,%a1
        move.w  V_HEARTS(%a5),%d0
        lsl.w   #8,%d0
        move.b  V_HEALTH+1(%a5),%d0
        cmp.w   (%a1),%d0
        beq.s   1f
        move.w  %d0,(%a1)
        move.l  V_PWIN(%a5),%a0                 | (and the clean copy's)
        lea     HUD_TOP*LINE(%a0),%a0
        bsr     clear_hud_far
        move.l  V_PWIN(%a5),%a0
        bsr     draw_hud_far
        move.l  V_WIN(%a5),%a0
        lea     HUD_TOP*LINE(%a0),%a0
        bsr     clear_hud_far
        move.l  V_WIN(%a5),%a0
        bsr     draw_hud_far
        lea     V_HUDA(%a5),%a1
        clr.l   (%a1)+
        clr.l   (%a1)+
        clr.l   (%a1)+
        clr.l   (%a1)+
1:      rts
| the buffer's number among the three: 0 for buffer 0, 1 for 2, 2 for 3
fort_bi:
        move.w  V_K(%a5),%d0
        beq.s   1f
        subq.w  #1,%d0
1:      rts
| stage_view for a room: the camera does not move, so one buffer is drawn (a quarter of the time); no sprites
fort_view:
        bsr.s   fort_vars
        move.w  V_K(%a5),%d0
        bra.s   fort_black
| the room's variables: its window, the buffers' places, no sprites to put back, the status's records
fort_vars:
        move.w  V_CAM(%a5),%d0
        add.w   #VIEW_TOP,%d0
        and.w   #0xFFFE,%d0
        move.w  %d0,V_DISP(%a5)
        and.w   #7,%d0
        lsr.w   #1,%d0
        move.w  %d0,V_K(%a5)
        move.w  %d0,V_OLDK(%a5)
        clr.w   V_PRIS(%a5)
        clr.w   V_SLOFF(%a5)
        move.l  #0xFFFA0000,V_BOFF(%a5)         | buffer 0 holds the same lines 6 lower in its ring, buffer 2
        move.l  #0xFFFE0000,V_BOFF+4(%a5)       | 2 lower, so that all three windows start on a screen address
        clr.b   V_AREA(%a5)
        move.b  #1,V_AREA+2(%a5)                | its sprites in the second save area
        clr.b   V_AREA+3(%a5)
        move.l  V_SAVEP(%a5),%a0                | nothing to put back
        moveq   #2*SLOTS-1,%d1
0:      clr.w   (%a0)
        lea     SLOT(%a0),%a0
        dbra    %d1,0b
        move.w  V_HEARTS(%a5),%d1               | (the status drawn here goes into both)
        lsl.w   #8,%d1
        move.b  V_HEALTH+1(%a5),%d1
        move.w  %d1,V_FHUD(%a5)
        move.w  %d1,V_FHUD+2(%a5)
        move.w  %d1,V_FHUD+4(%a5)
        rts
fort_black:
        move.l  V_BUF(%a5),%a0                  | that buffer black (margins too)
        mulu    #BUFSIZE/2,%d0
        add.l   %d0,%a0
        add.l   %d0,%a0
        move.w  #BUFSIZE/16-1,%d0
        moveq   #0,%d1
1:      move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        dbra    %d0,1b
        move.w  V_K(%a5),%d7
        move.w  V_DISP(%a5),%d6
        move.w  #RING-1,%d5
2:      move.w  %d6,%d0
        move.w  %d7,%d1
        bsr     render_line_far
        addq.w  #1,%d6
        dbra    %d5,2b
        lea     V_HUDA(%a5),%a0                 | (the status: drawn again)
        clr.l   (%a0)+
        clr.l   (%a0)+
        clr.l   (%a0)+
        clr.l   (%a0)+
        move.w  V_K(%a5),%d1
        move.w  V_DISP(%a5),%d0
        bsr     window_far
        move.l  %a0,V_WIN(%a5)
        move.l  %a0,-(%sp)
        bsr     draw_hud_far
        move.l  (%sp)+,%a0
        lea     V_HUDA(%a5),%a1                 | (it stays: nothing clears it)
        clr.l   (%a1)+
        clr.l   (%a1)+
        clr.l   (%a1)+
        clr.l   (%a1)+
        bra     set_base_far
fort_enter:
        clr.w   V_INV(%a5)
        move.w  V_FDIR(%a5),%d0                 | $9807: y, x, state, x speed by the way in
        lsl.w   #2,%d0
        lea     fort_entry(%pc),%a0
        add.w   %d0,%a0
        moveq   #0,%d0
        move.b  (%a0)+,%d0
        move.w  %d0,V_PY(%a5)
        move.b  (%a0)+,%d0
        move.w  %d0,V_PX(%a5)
        move.b  (%a0)+,%d0
        and.w   #15,%d0
        move.w  %d0,V_FPST(%a5)
        clr.w   V_FPT(%a5)
        move.b  (%a0),%d0
        ext.w   %d0
        move.w  %d0,V_XS(%a5)
        clr.w   V_YS(%a5)
        clr.w   V_ST(%a5)
        rts
fort_entry:                                     | $9827: y, x, $0721, $1C
        .byte   0x78,0x14,0x81,0x00, 0x04,0x7C,0x85,0x00, 0x7A,0xE0,0x81,0xFF
        .byte   0xD0,0x7C,0x86,0x00, 0x7A,0x18,0x81,0x00

| the status's words ($91C0: name table 2, rows 25 and 26 from column 22): STAGE1-4, BOSS
fort_status:
        moveq   #25,%d0
        moveq   #22,%d1
        lea     fstage_text(%pc),%a2
        move.w  V_FNUM(%a5),%d2
        mulu    #9,%d2
        add.w   %d2,%a2
        bsr.s   f_text
        moveq   #26,%d0
        moveq   #22,%d1
        lea     fboss_text(%pc),%a2
f_text:                                         | name table row d0 shows 2 lines lower (pw_text: d0 * 8)
        move.l  V_WIN(%a5),-(%sp)
        moveq   #3,%d7
1:      movem.l %d0-%d1/%d7/%a2,-(%sp)
        move.w  %d7,%d1
        move.w  V_DISP(%a5),%d0
        bsr     window_far
        lea     2*LINE(%a0),%a0
        move.l  %a0,V_WIN(%a5)
        movem.l (%sp),%d0-%d1/%d7/%a2
        bsr     pw_text
        movem.l (%sp)+,%d0-%d1/%d7/%a2
        dbra    %d7,1b
        move.l  (%sp)+,V_WIN(%a5)
        rts
| the same into V_WIN only (fort_pre, fortmore.s)
fort_status1:
        add.l   #2*LINE,V_WIN(%a5)
        moveq   #25,%d0
        moveq   #22,%d1
        lea     fstage_text(%pc),%a2
        move.w  V_FNUM(%a5),%d2
        mulu    #9,%d2
        add.w   %d2,%a2
        bsr     pw_text
        moveq   #26,%d0
        moveq   #22,%d1
        lea     fboss_text(%pc),%a2
        bsr     pw_text
        sub.l   #2*LINE,V_WIN(%a5)
        rts
fstage_text:
        .byte   0x28,0x29,0x16,0x1C,0x1A,0x01,0x0F,0x04,0xFF    | STAGE1-4
fstage2_text:
        .byte   0x28,0x29,0x16,0x1C,0x1A,0x02,0x0F,0x04,0xFF    | STAGE2-4
        .byte   0x28,0x29,0x16,0x1C,0x1A,0x03,0x0F,0x04,0xFF    | STAGE3-4
fboss_text:
        .byte   0x17,0x24,0x28,0x28,0x12,0x01,0x00,0x00,0xFF    | BOSS 100
        .even

| one frame of the fortress (bank 5's main loop: $98B5 for Pit, then the room's state)
fort_frame:
        bsr     wait_frame_far
        pmark 0
.ifdef PROF4
        moveq   #0,%d1
        bsr     prof_mark
.endif
        bsr     read_pad_far
.ifdef TEST
        bsr     test_pad
.endif
        bsr     random_far                          | $EB59
        bsr     text_step                       | ($92C3: the chambers' text, $95D4)
        move.w  V_FSTATE(%a5),%d0
        cmp.w   #5,%d0
        beq.s   1f
        cmp.w   #2,%d0
        beq.s   2f
        cmp.w   #3,%d0                          | 3: the next room ($911A), Pit out of sight while it is
        bne.s   3f                              | built (the NES's screen is off for 5 frames)
        bsr     fort_room
        move.w  #248,V_PY(%a5)
        clr.w   V_PX(%a5)
        move.w  #0xF8,V_INV(%a5)                | (as $0728 reads then)
        move.w  #4,V_FSTATE(%a5)
        bra     frame_end_far
3:      bsr     fort_enter                      | 4: Pit where he comes in ($9807), the enemies ($82C4), then 5
        bsr     shop_stock                      | ($92EF: a shop's kind, items and prices, $8B5D)
        bsr     fort_place
        bsr     stage_music                     | $9152
        move.w  #5,V_FSTATE(%a5)
        bra     frame_end_far
2:      addq.w  #1,V_FT(%a5)                    | going out: 47 frames ($E173), then the next room
        bsr     fort_pre                        | (whose picture is made meanwhile: fortmore.s)
        cmp.w   #0x2E,V_FT(%a5)
        bcs     frame_end_far
        clr.w   V_FT(%a5)
        addq.w  #1,V_FSTATE(%a5)
        bra     frame_end_far
1:      bsr     fort_pit                        | $98B5
        bsr     crystals_far                        | ($D8EF)
        pmark 1
        tst.w   V_EGG(%a5)                      | $9305: an eggplant's arrows go
        beq.s   6f
        move.b  #0xF8,V_ARR(%a5)                | ($D6D5)
        clr.b   V_ARR+1(%a5)
        move.b  #0xF8,V_ARR+4(%a5)
        clr.b   V_ARR+5(%a5)
        bra.s   7f
6:      tst.w   V_HAM(%a5)                      | $D698: the arrows, or the hammer in hand
        bne.s   61f
        bsr     arrows_far
        bra.s   62f
61:     bsr     f_hammer
62:     bsr     f_statue                        | $93EF
        bsr     f_hamsel                        | $909D
7:
        pmark 2
        cmp.w   #5,V_FSTATE(%a5)                | $931F: not once Pit is going out
        bne.s   5f
        bsr     fort_things                     | $931C, $82EC (fortmore.s, fortobj.s)
        tst.w   V_NEXT(%a5)                     | the boss is gone and the treasure taken away ($A8B8): the
        beq.s   5f                              | score corridor and the next stage, as from a stage's exit
        clr.w   V_PRIS(%a5)
        clr.l   V_BOFF(%a5)
        clr.l   V_BOFF+4(%a5)
        clr.w   V_SLOFF(%a5)
        move.l  V_SAVEP(%a5),%a0                | (no saved sprites)
        move.w  #2*SLOTS-1,%d0
51:     clr.w   (%a0)
        lea     SLOT(%a0),%a0
        dbra    %d0,51b
        bra     stage_done_far
5:
        pmark 3
        bsr     weapons_frame                   | $E195, $C453
        pmark 4
        bra     frame_end_far

| $98B5: Pit's frame in the fortress
fort_pit:
        move.w  V_FPST(%a5),%d0
        cmp.w   #3,%d0
        bcc     f_climb
        bsr     pit_update_far                      | ($DFF0, $CFE1 and the rest, as in a stage)
        tst.b   V_INV+1(%a5)                    | $98D7: then the hurt counter ($C3D9: after a harming
        beq.s   0f                              | block has set it in the same frame; not while climbing)
        subq.b  #1,V_INV+1(%a5)
0:        cmp.b   #0x2F,V_SAMP+2(%a5)             | $98E0: the opening in the top, up held at line $20-$27
        beq.s   1f
        cmp.b   #0x2E,V_SAMP+3(%a5)
        bne.s   2f
1:      btst    #3,V_HELD+1(%a5)
        beq.s   9f
        move.b  PY(%a5),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x20,%d0
        bne.s   9f
        move.w  #3,V_FPST(%a5)
        move.w  #3,V_FDIR(%a5)
        clr.w   V_FPT(%a5)
9:      rts
2:      cmp.b   #0x2A,V_SAMP+2(%a5)             | a side door ($992E): right of the middle the next room
        beq.s   3f
        cmp.b   #0x2A,V_SAMP+3(%a5)
        bne.s   5f
3:      tst.b   PX(%a5)
        bpl.s   4f
        move.w  #4,V_FDIR(%a5)
        moveq   #1,%d0
        bra.s   f_out
4:      move.w  #2,V_FDIR(%a5)
        moveq   #-1,%d0
        bra.s   f_out
5:      cmp.b   #0x69,V_SAMP(%a5)               | the opening in the floor, down held ($9941)
        beq.s   6f
        cmp.b   #0x68,V_SAMP+1(%a5)
        bne.s   9b
6:      btst    #2,V_HELD+1(%a5)
        beq.s   9b
        move.w  #4,V_FPST(%a5)
        move.w  #1,V_FDIR(%a5)
        clr.w   V_FPT(%a5)
        addq.b  #8,PY(%a5)                      | (8 lower at once)
        rts
| $9531: to room V_ROOM + d0, going out
f_out:
        addq.w  #1,V_FC(%a5)                    | (the NES's frame counter goes on two that frame)
        add.w   %d0,V_ROOM(%a5)
        move.w  #2,V_FSTATE(%a5)
        clr.w   V_FT(%a5)
        rts

| $985B: climbing (poses $70/$71 by frame counter bit 3, after 8 frames still)
f_climb:
        cmp.w   #4,%d0
        beq.s   4f
        cmp.w   #5,%d0
        beq.s   5f
        cmp.w   #6,%d0
        beq.s   6f
        cmp.b   #4,PY(%a5)                      | 3, up ($986C): at the top, the room above
        bcc.s   1f
        clr.w   V_FPT(%a5)
        moveq   #-8,%d0
        bra.s   f_out
1:      cmp.w   #8,V_FPT(%a5)
        bcc.s   2f
        addq.w  #1,V_FPT(%a5)
        bra.s   f_pose70
2:      subq.w  #1,V_PY(%a5)
        bra.s   f_pose
4:      cmp.w   #8,V_FPT(%a5)                   | 4, down ($9899): at line $D0, the room below
        bcc.s   41f
        addq.w  #1,V_FPT(%a5)
        bra.s   f_pose70
41:     cmp.b   #0xD0,PY(%a5)
        bcs.s   42f
        clr.w   V_FPT(%a5)
        moveq   #8,%d0
        bra.s   f_out
42:     addq.w  #1,V_PY(%a5)
        bra.s   f_pose
5:      cmp.b   #0x28,PY(%a5)                   | 5, in from the top ($983B): down to line $28
        bcc.s   f_done
        addq.w  #1,V_PY(%a5)
        bra.s   f_pose
6:      cmp.b   #0xAA,PY(%a5)                   | 6, in from the bottom ($984E): up to line $AA
        bcs.s   f_done
        subq.w  #1,V_PY(%a5)
f_pose:
        moveq   #0x22,%d0                       | $988C: $70 or $71 (pit_frames $21, $22) by frame bit 3
        btst    #3,V_FC+1(%a5)
        beq.s   1f
f_pose70:
        moveq   #0x21,%d0
1:      move.w  %d0,V_POSE(%a5)
        rts
f_done: move.w  #1,V_FPST(%a5)                  | ($9848: state 1)
        rts
