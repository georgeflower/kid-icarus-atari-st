| The chambers behind the doors $20-$27 (bank 6 $8075 takes Pit in, $8052 on runs the room). The camera and
| Pit's place are kept ($8191, $04DA-$04DF); after 48 frames (the NES fades out) the room is built from
| its screen in the stage data ($7BF6, the second of the pair $8208 gives) with the camera at $EE like the
| corridor; Pit stands at (153, 200) facing left; 57 frames later he moves. Touching the room's own door
| ($21, `$80DB`) ends it: 64 frames, then the stage again where he left it, the door he used shut ($8333:
| $51 over $52), no enemies. Not done yet: what is in the rooms (the pots, the shop, the god...).

chamber:
        move.l  V_SCOLL(%a5),-(%sp)             | the stage's map numbers and rows, for the way back
        move.w  V_SROWS(%a5),-(%sp)
        move.w  V_CAM(%a5),V_RCAM(%a5)          | $8191
        move.w  V_PY(%a5),V_RPY(%a5)
        move.w  V_PX(%a5),V_RPX(%a5)
        moveq   #3,%d0                          | $808B: the points of 3 to skill ($E328)
        bsr     points
        lea     V_SKILL(%a5),%a0
        bsr     add3
        moveq   #47,%d7                         | $3A = 1: 48 frames, Pit still
1:      bsr     wait_vbl
        dbra    %d7,1b
        bsr     all_black
        bsr     stage_objects                   | no enemies, arrows or saved sprites
        move.w  #14,V_CAM(%a5)                  | the room
        move.w  #14+VIEW_TOP,V_DISP(%a5)
        moveq   #3,%d1                          | (46 - 2 * 3 is a multiple of 8: a screen address)
        move.w  %d1,V_K(%a5)
        move.w  %d1,V_OLDK(%a5)
        move.w  V_DISP(%a5),%d0
        bsr     window
        move.l  %a0,V_WIN(%a5)
        bsr     set_base
        move.w  V_DOOR(%a5),%d0                 | which room
        and.w   #7,%d0
        lea     stage_table(%pc),%a0            | (far: from a table in reach)
        add.l   #door_rooms-stage_table,%a0
        move.b  0(%a0,%d0.w),%d0
        lsl.w   #4,%d0
        lea     stage_table(%pc),%a0
        add.l   #room_table-stage_table,%a0
        lea     0(%a0,%d0.w),%a1
        move.l  (%a1)+,%d0                      | palette, blocks, map, collision
        lea     0(%a0,%d0.l),%a2
        move.l  %a2,-(%sp)
        move.l  (%a1)+,%d0
        lea     0(%a0,%d0.l),%a3
        move.l  (%a1)+,%d0
        lea     0(%a0,%d0.l),%a4
        move.l  (%a1)+,%d0
        add.l   %a0,%d0
        move.l  %d0,V_SCOLL(%a5)
        move.w  #16,V_SROWS(%a5)
        bsr     room_draw
        move.l  V_WIN(%a5),%a0
        bsr     draw_hud
        move.w  #0x99,V_PY(%a5)                 | $81C2: Pit at (153, 200) facing left
        move.w  #0xC8,V_PX(%a5)
        move.b  #0xFF,XS(%a5)
        moveq   #8,%d7                          | $3A = 5, 6: 9 frames
2:      bsr     wait_vbl
        dbra    %d7,2b
.ifdef CHAMBERTEST
        move.w  #1,V_RNG(%a5)                   | check build: the pots as in build/w1_room20.pkl
        move.w  #50,V_HEARTS(%a5)
.endif
        bsr     pots_setup                      | $8362 (the treasure chamber)
        move.l  (%sp)+,%a0                      | the room's colours ($3A = 7: the NES fades in, 48 frames)
        bsr     set_colours
        bsr     draw_pots
        bsr     draw_sprites
        moveq   #47,%d7
3:      bsr     wait_vbl
        dbra    %d7,3b
        move.w  #8,V_RSTATE(%a5)
.ifdef CHAMBERTEST
        move.w  #87,V_FC(%a5)                   | as the NES's at its first frame in the room
.endif

r_frame:
        bsr     wait_vbl
        move.w  V_RSTATE(%a5),%d0
        cmp.w   #9,%d0
        beq.s   r_god
        bcc.s   r_end
        bsr     read_pad                        | $3A = 8: the room ($80C9)
.ifdef CHAMBERTEST
        bsr     cham_pad
.endif
        bsr     random
        bsr     pit_update
        cmp.b   #0x21,S5(%a5)                   | $80DB: the room's door: the end ($87DB)
        beq.s   4f
        cmp.b   #0x21,S6(%a5)
        bne.s   5f
4:      move.w  #10,V_RSTATE(%a5)
        move.w  #0x80,V_RTIME(%a5)
        bra.s   r_draw
5:      bsr     arrows                          | $90F0
        bsr     pots                            | $83D7
        bra.s   r_draw
r_god:  subq.w  #1,V_RTIME(%a5)                 | $3A = 9 ($80E6): 255 frames, nothing moves
        bne.s   r_draw
        move.w  #10,V_RSTATE(%a5)
        move.w  #0x80,V_RTIME(%a5)
r_end:  bsr     pots_end                        | $3A = 10 ($8120): only the god stays, 64 frames
        subq.w  #1,V_RTIME(%a5)
        moveq   #0x3F,%d0
        and.w   V_RTIME(%a5),%d0
        beq.s   r_leave
r_draw: bsr     random                          | (keeps $EF going)
        bsr     wait_bottom                     | the sprites fill the room: off and on again only in the
        move.w  V_K(%a5),%d0                    | border, after the picture has been shown
        bsr     restore_sprites
        bsr     draw_pots
        bsr     draw_sprites
        addq.w  #1,V_FC(%a5)
.ifdef CHAMBERTEST
        bsr     cham_log
.endif
        bra     r_frame
r_leave:
        bsr     all_black

        move.w  (%sp)+,V_SROWS(%a5)             | back to the stage ($8212)
        move.l  (%sp)+,V_SCOLL(%a5)
        move.w  V_RCAM(%a5),V_CAM(%a5)
        move.w  V_RPY(%a5),V_PY(%a5)
        move.w  V_RPX(%a5),V_PX(%a5)
        bsr     shut_door
        bsr     stage_objects
        bsr     stage_view
        move.l  V_SPAL(%a5),%a0
        bra     set_colours

wait_bottom:                                    | until the shifter has passed the window's last line (or a VBL)
        move.w  V_K(%a5),%d1
        move.w  V_DISP(%a5),%d0
        bsr     window
        lea     200*LINE-LINE(%a0),%a0
        move.l  %a0,%d2
        move.w  V_VBL(%a5),%d3
1:      cmp.w   V_VBL(%a5),%d3
        bne.s   9f
        moveq   #0,%d0
        move.b  0xffff8205.w,%d0
        swap    %d0
        move.b  0xffff8207.w,%d0
        lsl.w   #8,%d0
        move.b  0xffff8209.w,%d0
        cmp.l   %d2,%d0
        bcs.s   1b
9:      rts

all_black:
        bsr     wait_vbl
        lea     0xffff8240.w,%a0
        moveq   #7,%d0
1:      clr.l   (%a0)+
        dbra    %d0,1b
        rts
set_colours:                                    | a0: 16 colours
        bsr     wait_vbl
        lea     0xffff8240.w,%a1
        moveq   #15,%d0
1:      move.w  (%a0)+,(%a1)+
        dbra    %d0,1b
        rts

| the room: a3 blocks (16 lines of 4 plane words), a4 15 rows of 16 block numbers. Row r of the NES map shows
| at screen line 16 r + 2 (the camera at $EE), so in the window (NES line 32 at the top) at 16 r - 30.
room_draw:
        move.l  V_WIN(%a5),%a0                  | the window black first
        move.w  #200*LINE/4-1,%d0
1:      clr.l   (%a0)+
        dbra    %d0,1b
        moveq   #0,%d6                          | row
2:      moveq   #0,%d5                          | column
3:      moveq   #0,%d0
        move.b  (%a4)+,%d0
        lsl.w   #7,%d0                          | 128 bytes a block
        lea     0(%a3,%d0.w),%a0
        move.w  %d6,%d1
        lsl.w   #4,%d1
        sub.w   #30,%d1                         | first window line
        move.l  V_WIN(%a5),%a1
        move.w  %d5,%d0
        lsl.w   #3,%d0
        lea     PF(%a1,%d0.w),%a1
        moveq   #15,%d2
4:      cmp.w   #200,%d1
        bcc.s   5f                              | (above the window: negative, unsigned large)
        move.w  %d1,%d0
        mulu    #LINE,%d0
        move.l  (%a0),0(%a1,%d0.l)
        move.l  4(%a0),4(%a1,%d0.l)
5:      addq.w  #8,%a0
        addq.w  #1,%d1
        dbra    %d2,4b
        addq.w  #1,%d5
        cmp.w   #16,%d5
        bne.s   3b
        addq.w  #1,%d6
        cmp.w   #15,%d6
        bne.s   2b
        rts

| the stage's chamber doors (stage_doors: 8 bytes each, map offset of the door, its number, blocks of $50,
| the door, $51, $52), a0 = the list
doors_list:
        lea     stage_doors(%pc),%a1
        move.w  V_STAGE(%a5),%d0
        lsl.w   #2,%d0
        move.l  0(%a1,%d0.w),%d0
        lea     0(%a1,%d0.l),%a0
        rts
| all open (the stage starts)
open_doors:
        bsr.s   doors_list
        move.l  V_SCOLL(%a5),%a1
        move.l  V_SGFX(%a5),%a2
1:      move.w  (%a0)+,%d0
        bmi.s   9f
        move.b  (%a0)+,0(%a1,%d0.w)             | the door
        move.b  #0x50,-16(%a1,%d0.w)
        move.b  (%a0)+,-16(%a2,%d0.w)
        move.b  (%a0)+,0(%a2,%d0.w)
        addq.w  #3,%a0
        bra.s   1b
9:      rts
| the one Pit used shut ($8333): the one with his door number within two rows of him
shut_door:
        bsr.s   doors_list
        move.l  V_SCOLL(%a5),%a1
        move.l  V_SGFX(%a5),%a2
        move.w  V_RPY(%a5),%d1                  | Pit's row in the map
        add.w   V_RCAM(%a5),%d1
        lsr.w   #4,%d1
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
        move.b  #0x52,0(%a1,%d0.w)
        move.b  #0x51,-16(%a1,%d0.w)
        move.b  3(%a0),-16(%a2,%d0.w)
        move.b  4(%a0),0(%a2,%d0.w)
        rts
2:      addq.w  #6,%a0
        bra.s   1b
9:      rts

| ---- the treasure chamber (doors $20, $21; bank 6 $8362-$8607) ---------------------------------------
| Eight pots in V_POTS, 8 bytes each: y, flags (bit 7 whole, the content in the low four bits: 0-3 a heart,
| 4 the god, 5-7 a hammer, 8 bottle, 9 feather, 10 barrel, 11 card), timer, x, picture (-1 none).
POT_N   = 8
pots_setup:
        lea     pot_bg(%pc),%a0
        moveq   #POT_N-1,%d0
3:      clr.w   (%a0)
        lea     POT_BG(%a0),%a0
        dbra    %d0,3b
        lea     V_POTS(%a5),%a2
        moveq   #-1,%d0
        moveq   #POT_N*2-1,%d1
1:      move.l  %d0,(%a2)+                      | (no pots: pictures -1, flags and timers 0 below)
        dbra    %d1,1b
        move.w  V_DOOR(%a5),%d0
        cmp.b   #0x22,%d0
        bcc.s   9f
        lea     V_POTS(%a5),%a2
        lea     stage_table(%pc),%a0
        add.l   #pot_places-stage_table,%a0
        moveq   #0,%d7
2:      move.b  (%a0)+,%d0
        move.b  %d0,%d1
        and.b   #0xF0,%d0
        add.b   #9,%d0
        move.b  %d0,(%a2)                       | y
        lsl.b   #4,%d1
        addq.b  #5,%d1
        move.b  %d1,3(%a2)                      | x
        move.b  %d7,%d0                         | flags: (slot + $26) & 7, whole
        add.b   V_RNG+1(%a5),%d0
        and.b   #7,%d0
        or.b    #0x80,%d0
        move.b  %d0,1(%a2)
        move.b  #0xC0,2(%a2)
        clr.b   4(%a2)                          | the pot
        st      5(%a2)                          | (none shown yet)
        addq.w  #8,%a2
        addq.w  #1,%d7
        cmp.w   #POT_N,%d7
        bne.s   2b
9:      rts

pots:
        move.w  V_DOOR(%a5),%d0
        cmp.b   #0x22,%d0
        bcc.s   9f
        lea     V_POTS(%a5),%a2
        moveq   #POT_N-1,%d7
1:      movem.l %d7/%a2,-(%sp)
        bsr.s   pot
        movem.l (%sp)+,%d7/%a2
        addq.w  #8,%a2
        dbra    %d7,1b
        lea     V_POTS+2(%a5),%a2                 | all timers out: the end, 64 frames
        moveq   #POT_N-1,%d7
2:      tst.b   (%a2)
        bne.s   9f
        addq.w  #8,%a2
        dbra    %d7,2b
        move.w  #10,V_RSTATE(%a5)
        move.w  #0x80,V_RTIME(%a5)
9:      rts

| $8423: one pot (a2)
pot:
        tst.b   1(%a2)
        bpl     p_broken
        lea     V_ARR(%a5),%a0                  | whole: an arrow breaks it ($D9BE)
        bsr     arrow_hit
        beq.s   1f
        addq.w  #4,%a0
        bsr     arrow_hit
        bne.s   9f
1:      move.b  #0xF8,(%a0)                     | the arrow goes
        cmp.w   #5,V_HEARTS(%a5)                | five hearts needed
        bcs.s   9f
        bsr     last_pot                        | $846D
        subq.w  #5,V_HEARTS(%a5)                | $DE8A: they are paid, and 500 skill
        moveq   #5,%d0
        bsr     points
        bsr     skill_sub
        and.b   #0x7F,1(%a2)
        move.b  #0xC0,2(%a2)
9:      rts
p_broken:
        move.b  2(%a2),%d0
        bne.s   1f
        st      4(%a2)                          | gone
        rts
1:      cmp.b   #1,%d0
        beq.s   p_shown
        subq.b  #1,2(%a2)                       | $84E0: the puff
        moveq   #1,%d1
        cmp.b   #0xB8,%d0
        bcc.s   2f
        moveq   #2,%d1
        cmp.b   #0xB0,%d0
        bcc.s   2f
        moveq   #3,%d1
        cmp.b   #0xA8,%d0
        bcc.s   2f
        move.b  #1,2(%a2)                       | $8515: what was in it
        bsr.s   content_pic
        moveq   #15,%d0
        and.b   1(%a2),%d0
        cmp.b   #4,%d0
        bne.s   9f
        move.w  #9,V_RSTATE(%a5)                | the god: $856B
        move.w  #0xFF,V_RTIME(%a5)
9:      rts
2:      move.b  %d1,4(%a2)
        rts
content_pic:
        moveq   #15,%d0
        and.b   1(%a2),%d0
        lea     stage_table(%pc),%a0
        add.l   #pot_content-stage_table,%a0
        move.b  0(%a0,%d0.w),4(%a2)
        rts
p_shown:                                        | $857B: Pit takes it
        bsr.s   content_pic
        bsr     heart_taken
        bne.s   9b
        lea     V_POTS(%a5),%a0                   | $8607: the whole pots go
        moveq   #POT_N-1,%d0
1:      tst.b   1(%a0)
        bpl.s   2f
        clr.b   1(%a0)
        clr.b   2(%a0)
        st      4(%a0)
2:      addq.w  #8,%a0
        dbra    %d0,1b
        and.b   #0x0F,(%a2)                     | $85A5: this one goes
        clr.b   2(%a2)
        st      4(%a2)
        moveq   #15,%d0
        and.b   1(%a2),%d0
        cmp.b   #8,%d0
        bcc.s   t_item
        cmp.b   #4,%d0
        bcs.s   t_heart
        cmp.b   #99,V_ITEMS+2(%a5)              | $EAFE: a hammer, and the points of 1 to skill
        bcc.s   9f
        addq.b  #1,V_ITEMS+2(%a5)
        moveq   #1,%d0
        bra.s   t_skill
t_heart:
        move.w  V_HEARTS(%a5),%d0               | $DE04 worth 5: 10 hearts and 500 skill (999 at most)
        add.w   #10,%d0
        cmp.w   #999,%d0
        bcs.s   1f
        move.w  #999,V_HEARTS(%a5)
        rts
1:      move.w  %d0,V_HEARTS(%a5)
        moveq   #5,%d0
t_skill:
        bsr     points
        lea     V_SKILL(%a5),%a0
        bra     add3
t_item:
        sub.b   #8,%d0
        beq.s   t_bottle
        subq.b  #1,%d0
        beq.s   t_feather
        subq.b  #1,%d0
        beq.s   t_barrel
        st      V_ITEMS+3(%a5)                  | the card
        rts
t_feather:
        cmp.b   #99,V_ITEMS+1(%a5)
        bcc.s   9f
        addq.b  #1,V_ITEMS+1(%a5)
9:      rts
t_barrel:
        move.b  V_ITEMS(%a5),%d0
        and.b   #0xC0,%d0
        bne.s   9b
        add.b   #0x40,V_ITEMS(%a5)
        rts
t_bottle:                                       | one bottle, eight with the barrel
        moveq   #1,%d1
        move.b  V_ITEMS(%a5),%d0
        and.b   #0xC0,%d0
        beq.s   1f
        moveq   #8,%d1
1:      move.b  V_ITEMS(%a5),%d0
        and.b   #0x3F,%d0
        cmp.b   %d1,%d0
        bcc.s   9b
        addq.b  #1,V_ITEMS(%a5)
        rts

| $846D: the last whole pot holds an item instead (by $EF): bottle, feather, barrel or card, but no second
| barrel or card
last_pot:
        moveq   #0,%d1
        lea     V_POTS+1(%a5),%a0
        moveq   #POT_N-1,%d0
1:      tst.b   (%a0)
        bmi.s   2f
        addq.w  #1,%d1
2:      addq.w  #8,%a0
        dbra    %d0,1b
        cmp.w   #7,%d1
        bcs.s   9f
        moveq   #3,%d0
        and.b   V_EF(%a5),%d0
        move.b  V_ITEMS(%a5),%d1
        and.b   #0xC0,%d1
        tst.b   V_ITEMS+3(%a5)
        bne.s   3f
        tst.b   %d1                             | no card: with the barrel, 2 -> 1
        beq.s   5f
        cmp.b   #2,%d0
        bne.s   5f
        moveq   #1,%d0
        bra.s   5f
3:      tst.b   %d1                             | the card: with the barrel 0-1, else 3 -> 0
        beq.s   4f
        and.b   #1,%d0
        bra.s   5f
4:      cmp.b   #3,%d0
        bcs.s   5f
        moveq   #0,%d0
5:      move.b  1(%a2),%d1
        and.b   #0xF0,%d1
        or.b    #8,%d0
        or.b    %d1,%d0
        move.b  %d0,1(%a2)
9:      rts

| $80F2: at the end only a god stays (whole or not)
pots_end:
        lea     V_POTS(%a5),%a2
        moveq   #POT_N-1,%d7
1:      st      4(%a2)
        moveq   #15,%d0
        and.b   1(%a2),%d0
        cmp.b   #4,%d0
        bne.s   2f
        bsr     content_pic
2:      addq.w  #8,%a2
        dbra    %d7,1b
        rts

| the pots' pictures (16 x 16 from y - 7, x - 4). They stay on the screen: only a pot whose picture has
| changed is taken off (from its own copy of what was under it, pot_bg) and drawn again, with Pit and the
| arrows off the screen (there is no time to redraw eight pots every frame). Byte 5: the picture shown.
POT_BG  = 6+16*16
draw_pots:
        lea     V_POTS(%a5),%a2
        lea     pot_bg(%pc),%a4
        moveq   #0,%d7
1:      move.b  4(%a2),%d0
        cmp.b   5(%a2),%d0
        beq     4f
        move.b  %d0,5(%a2)
        move.w  (%a4),%d2                       | the old one off
        beq.s   3f
        clr.w   (%a4)
        move.l  2(%a4),%a1
        lea     6(%a4),%a0
        subq.w  #1,%d2
2:      move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        lea     LINE-16(%a1),%a1
        dbra    %d2,2b
3:      moveq   #0,%d0                          | the new one, if any
        move.b  4(%a2),%d0
        bmi.s   4f
        mulu    #160,%d0
        lea     stage_table(%pc),%a0
        add.l   #pot_gfx-stage_table,%a0
        add.l   %d0,%a0
        moveq   #0,%d3
        move.b  (%a2),%d3
        subq.w  #7,%d3
        bsr     nes_row
        moveq   #0,%d0
        move.b  3(%a2),%d0
        subq.w  #4,%d0
        moveq   #16,%d6
        moveq   #15,%d1                         | (a free save slot, its contents kept in pot_bg)
        movem.l %d7/%a2/%a4,-(%sp)
        bsr     draw_sprite
        movem.l (%sp)+,%d7/%a2/%a4
        move.w  V_K(%a5),%d1
        lea     V_AREA(%a5),%a0
        move.b  0(%a0,%d1.w),%d1
        and.w   #1,%d1
        mulu    #SLOTS,%d1
        add.w   #15,%d1
        mulu    #SLOT,%d1
        move.l  V_SAVEP(%a5),%a0
        add.l   %d1,%a0
        move.l  %a4,%a1
        move.w  #POT_BG/2-1,%d0
5:      move.w  (%a0)+,(%a1)+
        dbra    %d0,5b
        move.l  V_SAVEP(%a5),%a0
        add.l   %d1,%a0
        clr.w   (%a0)
4:      addq.w  #8,%a2
        lea     POT_BG(%a4),%a4
        addq.w  #1,%d7
        cmp.w   #POT_N,%d7
        bne     1b
        rts

        .data
pot_bg: .space  POT_N*POT_BG
        .text

.ifdef CHAMBERTEST
| check build: idle 274 frames (as build/w1_room20.pkl), then the pad of /tmp/potscript.py a frame late (the
| NES uses its pad a frame after reading it): left to 40, right 70-89, fire every 24 from 100 to 399, right
| 400-519, left 520-699
cham_pad:
        addq.w  #1,V_CTEST(%a5)
        cmp.w   #1300,V_CTEST(%a5)              | (ends there in any case)
        bcs.s   1f
        move.w  #10,V_RSTATE(%a5)
        move.w  #1,V_RTIME(%a5)
1:      move.w  V_CTEST(%a5),%d0
        sub.w   #274+1,%d0
        bcs.s   9f
        moveq   #2,%d1
        cmp.w   #40,%d0
        bcs.s   8f
        moveq   #0,%d1
        cmp.w   #70,%d0
        bcs.s   8f
        moveq   #1,%d1
        cmp.w   #90,%d0
        bcs.s   8f
        moveq   #0,%d1
        cmp.w   #100,%d0
        bcs.s   8f
        cmp.w   #400,%d0
        bcc.s   2f
        sub.w   #100,%d0
        ext.l   %d0
        divu    #24,%d0
        swap    %d0
        tst.w   %d0
        bne.s   8f
        moveq   #0x40,%d1
        bra.s   8f
2:      moveq   #1,%d1
        cmp.w   #520,%d0
        bcs.s   8f
        moveq   #2,%d1
        cmp.w   #700,%d0
        bcs.s   8f
        moveq   #0,%d1
8:      move.w  V_HELD(%a5),%d0                 | pressed: what was not held before
        not.w   %d0
        and.w   %d1,%d0
        move.w  %d1,V_HELD(%a5)
        move.w  %d0,V_NEW(%a5)
9:      rts
cham_log:                                       | Pit's y, x, the hearts' low byte, the pots' flags and timers
        cmp.w   #274,V_CTEST(%a5)
        bcs.s   9f
        move.l  V_TESTP(%a5),%a0
        move.b  V_PY+1(%a5),(%a0)+
        move.b  V_PX+1(%a5),(%a0)+
        move.b  V_HEARTS+1(%a5),(%a0)+
        lea     V_POTS+1(%a5),%a1
        moveq   #POT_N-1,%d0
1:      move.b  (%a1),(%a0)+
        move.b  1(%a1),(%a0)+
        addq.w  #8,%a1
        dbra    %d0,1b
        move.l  %a0,V_TESTP(%a5)
9:      rts
.endif
