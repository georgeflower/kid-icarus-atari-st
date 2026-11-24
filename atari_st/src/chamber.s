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
        move.l  (%sp)+,%a0                      | the room's colours ($3A = 7: the NES fades in, 48 frames)
        bsr     set_colours
        bsr     draw_sprites
        moveq   #47,%d7
3:      bsr     wait_vbl
        dbra    %d7,3b

r_frame:                                        | $3A = 8 ($80C9)
        bsr     wait_vbl
        move.w  V_K(%a5),%d0
        bsr     restore_sprites
        bsr     read_pad
.ifdef CHAMBERTEST
        addq.w  #1,V_CTEST(%a5)                 | check build: walk right after 3 seconds
        cmp.w   #180,V_CTEST(%a5)
        bcs.s   6f
        move.w  #1,V_HELD(%a5)
6:
.endif
        bsr     random
        bsr     pit_update
        bsr     arrows
        bsr     draw_sprites
        addq.w  #1,V_FC(%a5)
        cmp.b   #0x21,S5(%a5)                   | $80DB: the room's door
        beq.s   4f
        cmp.b   #0x21,S6(%a5)
        bne.s   r_frame
4:      moveq   #63,%d7                         | $3A = 10: 64 frames, Pit still
5:      bsr     wait_vbl
        dbra    %d7,5b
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
