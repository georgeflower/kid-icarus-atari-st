| The chambers behind the doors $20-$27 (bank 6 $8075 takes Pit in, $8052 on runs the room). The camera and
| Pit's place are kept ($8191, $04DA-$04DF); after 48 frames (the NES fades out) the room is built from
| its screen in the stage data ($7BF6, the second of the pair $8208 gives) with the camera at $EE like the
| corridor; Pit stands at (153, 200) facing left; 57 frames later he moves. Touching the room's own door
| ($21, `$80DB`) ends it: 64 frames, then the stage again where he left it, the door he used shut ($8333:
| $51 over $52), no enemies. Not done yet: what is in the rooms (the pots, the shop, the god...).

chamber:
        bsr     text_reset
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
1:      bsr     wait_vbl_far
        dbra    %d7,1b
        bsr     all_black
        move.w  V_W2(%a5),V_RW2(%a5)            | (a sideways stage: the room has the upright stages'
        bsr     w2_off                          | buffers and cut)
        bsr     stage_music                     | $8266: the room's tune, or none
        move.w  V_ST(%a5),-(%sp)                | (Pit's state and fall speed stay: $81C2 sets only y, x, x
        move.w  V_YS(%a5),-(%sp)                | speed)
        move.w  #-1,V_ITEMPIC(%a5)              | (the stage's item is not in the room; the harp's timer runs on)
        bsr     stage_objects_far               | no enemies, arrows or saved sprites
        move.w  (%sp)+,V_YS(%a5)
        move.w  (%sp)+,V_ST(%a5)
.ifdef CHAMST
        move.w  #CHAMST,V_ST(%a5)               | check build: as the NES's at the room's start
        clr.w   V_YS(%a5)
.endif
        move.w  #14,V_CAM(%a5)                  | the room
        move.w  V_DOOR(%a5),%d0                 | which room
        and.w   #7,%d0
        lea     stage_table(%pc),%a0            | (far: from a table in reach)
        tst.w   V_RW2(%a5)
        bne.s   21f
        tst.w   V_W3(%a5)
        bne.s   23f
        add.l   #door_rooms-stage_table,%a0
        move.b  0(%a0,%d0.w),%d0
        lsl.w   #4,%d0
        lea     stage_table(%pc),%a0
        add.l   #room_table-stage_table,%a0
        bra.s   22f
23:     add.l   #w3_door_rooms-w2_door_rooms,%a0 | World 3's rooms ($7731), as World 2's
21:     add.l   #w2_door_rooms-stage_table,%a0  | World 2's rooms ($BB0A)
        move.b  0(%a0,%d0.w),%d0
        lsl.w   #4,%d0
        move.w  %d0,-(%sp)                      | (their pack unpacked behind buffer 3's window, where it
        move.l  #3*BUFSIZE+260*LINE,%d1         | stays while Pit is in the room: the map numbers)
        bsr     w2_rooms
        move.w  (%sp)+,%d0
22:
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
        move.w  #46,V_DISP(%a5)                 | The room as the fortress's rooms (fortress.s): drawn in
        move.l  #0xFFFA0000,V_BOFF(%a5)         | buffer 3 and copied to 2 and 0, whose rings are moved so
        move.l  #0xFFFE0000,V_BOFF+4(%a5)       | that all three windows are screen addresses, and to 1,
        clr.w   V_PRIS(%a5)                     | the clean copy the sprites are put back from. The three
        clr.w   V_SLOFF(%a5)                    | are shown in turn, the sprites drawn in one that is not
        clr.b   V_AREA(%a5)                     | on screen: a frame that ends late costs only its own
        move.b  #1,V_AREA+2(%a5)                | lateness. (With two buffers a late frame waited a whole
        clr.b   V_AREA+3(%a5)                   | VBL: the enemies' chamber ran at half speed.)
        moveq   #3,%d1
        move.w  %d1,V_K(%a5)
        move.w  V_DISP(%a5),%d0
        bsr     window_far
        move.l  %a0,V_WIN(%a5)
        moveq   #0,%d0
        bsr     room_draw
        move.l  V_WIN(%a5),%a0
        bsr     draw_hud
        lea     V_HUDA(%a5),%a0
        clr.l   (%a0)+
        clr.l   (%a0)+
        clr.l   (%a0)+
        clr.l   (%a0)+
        move.w  V_HEARTS(%a5),%d0
        lsl.w   #8,%d0
        move.b  V_HEALTH+1(%a5),%d0
        move.w  %d0,V_FHUD(%a5)
        move.w  %d0,V_FHUD+2(%a5)
        move.w  %d0,V_FHUD+4(%a5)
        bsr     room_copies
        clr.w   V_RBHON(%a5)                    | Pit behind the room's picture: Worlds 1 and 3 ($0722 bit 7;
        tst.w   V_RW2(%a5)                      | World 2's rooms leave it clear)
        seq     V_RBHON+1(%a5)
        bsr     bh_forget_far
        move.l  V_WIN(%a5),%a0                  | buffer 3 shown
        bsr     set_base_far
        move.w  #0x99,V_PY(%a5)                 | $81C2: Pit at (153, 200) facing left
        move.w  #0xC8,V_PX(%a5)
        move.b  #0xFF,XS(%a5)
        moveq   #8,%d7                          | $3A = 5, 6: 9 frames
2:      bsr     wait_vbl_far
        dbra    %d7,2b
.ifdef CHAMBERTEST
        move.w  #CHAMRNG,V_RNG(%a5)             | check build: the room as in build/w1_roomNN.pkl
.ifndef CHAMHEARTS
CHAMHEARTS = 50
.endif
        move.w  #CHAMHEARTS,V_HEARTS(%a5)
.ifdef CHAMCARD
        st      V_ITEMS+3(%a5)
.endif
.ifdef CHAMHEALTH
        move.w  #CHAMHEALTH,V_HEALTH(%a5)
        move.w  #4,V_BARS(%a5)
.endif
.ifdef CHAMSKILL
        move.l  #CHAMSKILL,%d0
        lea     V_SKILL(%a5),%a0
        bsr     put3
.endif
.endif
        bsr     pots_setup                      | $8362 (the treasure chamber)
        bsr     lair_setup                      | $86DA (the enemies' chamber)
        bsr     shop_setup                      | $8B5A, $9011 (the shops)
        bsr     train_setup                     | $87DF (the training room)
        move.l  (%sp)+,%a0                      | the room's colours ($3A = 7: the NES fades in, 48 frames)
        bsr     set_colours
        bsr     r_show
        moveq   #47,%d7
3:      bsr     wait_vbl_far
        dbra    %d7,3b
        move.w  #8,V_RSTATE(%a5)
.ifdef CHAMBERTEST
        move.w  #CHAMFC,V_FC(%a5)               | as the NES's at its first frame in the room
.endif

r_frame:
        bsr     wait_frame_far
        bsr     random_far
        bsr     text_step                       | $95D4
        move.w  V_RSTATE(%a5),%d0
        cmp.w   #10,%d0
        bcs.s   1f
        cmp.w   #20,%d0                         | (20, 21: the training room's own)
        bcs.s   r_end
1:      move.w  V_DOOR(%a5),%d1
        sub.b   #0x23,%d1                       | $23-$26: the special rooms
        cmp.b   #4,%d1
        bcs     r_shop
        cmp.w   #9,%d0
        beq.s   r_god
        bcc.s   r_end
        bsr     read_pad_far                    | $3A = 8: the room ($80C9)
.ifdef CHAMBERTEST
        bsr     cham_pad
        bsr     cham_rng
.endif
        bsr     pit_update
        bsr     crystals                        | ($D8EF)
        tst.b   V_INV+1(%a5)                    | the hurt counter ($DD16; in the stages `camera` does it)
        beq.s   6f
        subq.b  #1,V_INV+1(%a5)
6:      cmp.b   #0x21,S5(%a5)                   | $80DB: the room's door: the end ($87DB)
        beq.s   4f
        cmp.b   #0x21,S6(%a5)
        bne.s   5f
4:      move.w  #10,V_RSTATE(%a5)
        move.w  #0x80,V_RTIME(%a5)
        bra.s   r_draw
5:      bsr     arrows                          | $90F0
        bsr     pots                            | $83D7
        bsr     lair                            | $86E3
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
        bra.s   r_draw
r_shop: bsr     read_pad_far
.ifdef CHAMBERTEST
        bsr     cham_pad
        bsr     cham_rng
        move.w  V_RSTATE(%a5),%d0               | (10-19: the end)
        sub.w   #10,%d0
        cmp.w   #10,%d0
        bcs     r_end
.endif
        bsr     room_frame
        bsr     weapons_frame                   | $E195, $C453
        bsr     text_flush                      | (the NMI clears the words at once, $9556)
r_draw: tst.w   V_PITDEAD(%a5)                  | Pit's end has run its course (pit_update)
.ifdef CHAMBERTEST
        bmi     r_leave
.else
        bmi     r_dead
.endif
        bsr     r_show
        addq.w  #1,V_FC(%a5)
.ifdef CHAMBERTEST
        bsr     cham_log
.endif
        bra     r_frame
.ifndef CHAMBERTEST
| Pit's end in a room is in the room, as on the NES ($DA4C: nothing touches him any more): 32 frames
| still, the fall out of the picture (pit_update), the tune of his end ($C0AE) and 96 frames; then the frame
| loop goes on to "SACRED WORDS" (main.s) without showing the stage.
r_dead: bsr     r_show
        snd     4,0x80
        moveq   #95,%d7
2:      bsr     wait_vbl_far
        dbra    %d7,2b
        clr.l   V_BOFF(%a5)
        clr.l   V_BOFF+4(%a5)
        clr.w   V_PRIS(%a5)
        clr.w   V_RBHON(%a5)
        bsr     bh_forget_far
        clr.w   V_SLOFF(%a5)
        move.w  (%sp)+,V_SROWS(%a5)
        move.l  (%sp)+,V_SCOLL(%a5)
        move.w  V_RCAM(%a5),V_CAM(%a5)
        rts
.endif
r_leave:
        bsr     all_black
        clr.l   V_BOFF(%a5)                     | (the stage's buffers: no rings moved, sprites saved)
        clr.l   V_BOFF+4(%a5)
        clr.w   V_PRIS(%a5)
        clr.w   V_RBHON(%a5)
        bsr     bh_forget_far
        clr.w   V_SLOFF(%a5)

        move.w  (%sp)+,V_SROWS(%a5)             | back to the stage ($8212)
        move.l  (%sp)+,V_SCOLL(%a5)
        move.w  V_RCAM(%a5),V_CAM(%a5)
        move.w  V_RPY(%a5),V_PY(%a5)
        move.w  V_RPX(%a5),V_PX(%a5)
        tst.w   V_RW2(%a5)
        beq.s   1f
        move.w  #1,V_W2(%a5)
        bsr     w2_shut
        bra.s   2f
1:      bsr     shut_door
2:      bsr     stage_objects_far
        bsr     item_reset                      | ($8163, $9AF7: the item is looked for again, the harp's timer ends)
        bsr     stage_view_far
        move.l  V_SPAL(%a5),%a0
        bra     set_colours_far

| the sprites into the buffer not shown, which is then shown from the next VBL
r_show:
        bsr     room_turn                       | (fortress.s)
        bsr     room_text                       | the words (background: after the sprites are put back)
        bsr     draw_sprites_far
        bsr     draw_pots
        bsr     draw_lair
        bsr     draw_shop
        move.l  V_WIN(%a5),%a0
        bra     set_base_far

| the special rooms by door: $23 training, $24 the god, $25/$26 the shops
room_frame:
        move.w  V_DOOR(%a5),%d1
        cmp.b   #0x23,%d1
        beq     train_frame
        cmp.b   #0x24,%d1
        beq     gift_frame
        bra     shop_frame

| $80B2: Pit's frame in a room ($CD3C), his hurt counter; Z set when he is at the room's door ($80DB)
room_pit:
        bsr     pit_update
        bsr     crystals                        | ($D8EF)
        tst.b   V_INV+1(%a5)
        beq.s   1f
        subq.b  #1,V_INV+1(%a5)
1:      cmp.b   #0x21,S5(%a5)
        beq.s   9f
        cmp.b   #0x21,S6(%a5)
9:      rts

| $87C9 by the door: the end, 64 frames
room_leave:
        move.w  #10,V_RSTATE(%a5)
        move.w  #0x80,V_RTIME(%a5)
        rts

all_black:
        bsr     wait_vbl_far
        lea     0xffff8240.w,%a0
        moveq   #7,%d0
1:      clr.l   (%a0)+
        dbra    %d0,1b
        rts
set_colours:                                    | a0: 16 colours
        bsr     wait_vbl_far
        lea     0xffff8240.w,%a1
        moveq   #15,%d0
1:      move.w  (%a0)+,(%a1)+
        dbra    %d0,1b
        rts

| the room: a3 blocks (16 lines of 4 plane words), a4 15 rows of 16 block numbers. Row r of the NES map shows
| at screen line 16 r + 2 (the camera at $EE), so in the window (NES line 32 at the top) at 16 r - 30.
room_draw:                                      | d0: lines more up (the window's display line - 46)
        move.w  %d0,-(%sp)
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
        sub.w   (%sp),%d1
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
        addq.w  #2,%sp
        rts

| the stage's chamber doors (stage_doors: 8 bytes each, map offset of the door, its number, blocks of $50,
| the door, $51, $52), a0 = the list
doors_list:
        lea     stage_doors(%pc),%a1
        bsr     stage_no_far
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
        snd     0,0x80                          | $8467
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
        snd     5,0x80                          | (his tune)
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
        snd     1,0x10                          | $858A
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
        snd     3,0x80                          | $84A5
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

| the pots' pictures (16 x 16 from y - 7, x - 4), save slots 4-11
draw_pots:
        lea     V_POTS(%a5),%a2
        moveq   #0,%d7
1:      moveq   #0,%d0
        move.b  4(%a2),%d0
        bmi.s   2f
        mulu    #160,%d0
        lea     stage_table(%pc),%a0
        add.l   #pot_gfx-stage_table,%a0
        add.l   %d0,%a0
        moveq   #0,%d3
        move.b  (%a2),%d3
        subq.w  #7,%d3
        bsr     nes_row_far
        moveq   #0,%d0
        move.b  3(%a2),%d0
        subq.w  #4,%d0
        moveq   #16,%d6
        moveq   #4,%d1
        add.w   %d7,%d1
        movem.l %d7/%a2,-(%sp)
        bsr     draw_sprite_far
        movem.l (%sp)+,%d7/%a2
2:      addq.w  #8,%a2
        addq.w  #1,%d7
        cmp.w   #POT_N,%d7
        bne.s   1b
        rts

| ---- the enemies' chamber (door $22; bank 6 $86DA-$88A7) ---------------------------------------------
| Eight enemies of type $68 in V_LAIR, 16 bytes each as the second group's (y, flags, target, x, speeds,
| byte 6 a timer); their pictures in V_LPIC, 4 bytes each as big_end writes them ($FE, a 16 x 16 picture,
| x - 4). Each comes once: it waits for its frame ($8800: the frame counter & $7F = its slot * 16), puffs
| in for 24 frames ($88A7: poses $30, $31, $32), flies between x $30 and $D0, lines $30 and $C0 ($8762),
| hurts Pit by touch, and one arrow ends it ($8734, then $DD9D: a puff and a heart). No points for it.
LAIR_N  = 8
lair_setup:
        lea     V_LAIR(%a5),%a0
        moveq   #LAIR_N*4-1,%d0
1:      clr.l   (%a0)+
        dbra    %d0,1b
        lea     V_LPIC(%a5),%a0
        moveq   #LAIR_N-1,%d0
2:      move.l  #0xFFFF0000,(%a0)+
        dbra    %d0,2b
        move.w  V_DOOR(%a5),%d0
        cmp.b   #0x22,%d0
        bne.s   9f
        clr.b   INV(%a5)                        | ($869F: Pit not flashing)
        lea     V_LAIR+1(%a5),%a0
        moveq   #LAIR_N-1,%d0
3:      move.b  #0x68,(%a0)
        move.b  #0xF8,-1(%a0)                   | ($7F3E: y $F8 until it comes)
        lea     16(%a0),%a0
        dbra    %d0,3b
9:      rts

lair:
        moveq   #0,%d7
1:      move.w  %d7,%d0
        lsl.w   #4,%d0
        lea     V_LAIR(%a5),%a2
        add.w   %d0,%a2
        move.w  %d7,%d0
        lsl.w   #2,%d0
        lea     V_LPIC(%a5),%a3
        add.w   %d0,%a3
        tst.b   E_FL(%a2)
        beq.s   2f
        movem.l %d7/%a2-%a3,-(%sp)
        bsr.s   lair_one
        movem.l (%sp)+,%d7/%a2-%a3
2:      addq.w  #1,%d7
        cmp.w   #LAIR_N,%d7
        bne.s   1b
        rts

lair_one:
        moveq   #7,%d0
        and.b   E_FL(%a2),%d0
        beq.s   l_wait
        subq.b  #1,%d0
        beq     l_puff
        subq.b  #1,%d0
        beq     l_alive
        bra     dying_noscroll                  | $8787: $DD9D
l_wait:                                         | $8800
        moveq   #0x7F,%d0
        and.w   V_FC(%a5),%d0
        move.w  %d7,%d1
        lsl.w   #4,%d1
        cmp.w   %d1,%d0
        bne.s   9f
        clr.b   6(%a2)
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        addq.b  #1,E_FL(%a2)
        lea     stage_table(%pc),%a0
        add.l   #lair_places-stage_table,%a0
        add.w   %d7,%a0
        add.w   %d7,%a0
        move.b  V_RNG+1(%a5),%d0                | y: (random & $3C) / 4 + the table's
        and.b   #0x3C,%d0
        lsr.b   #2,%d0
        add.b   (%a0)+,%d0
        move.b  %d0,E_Y(%a2)
        move.b  V_RNG+1(%a5),%d0                | x: random / 16 + the table's
        lsr.b   #4,%d0
        add.b   (%a0),%d0
        move.b  %d0,E_X(%a2)
        moveq   #7,%d0
        and.b   V_RNG+1(%a5),%d0
        lea     stage_table(%pc),%a0
        add.l   #lair_targets-stage_table,%a0
        move.b  0(%a0,%d0.w),E_TG(%a2)
9:      rts
l_puff:                                         | $88A7
        addq.b  #1,6(%a2)
        move.b  6(%a2),%d0
        moveq   #17,%d1                         | pose $30
        cmp.b   #8,%d0
        bcs.s   1f
        moveq   #16,%d1                         | $31
        cmp.b   #16,%d0
        bcs.s   1f
        moveq   #15,%d1                         | $32
        cmp.b   #24,%d0
        bcs.s   1f
        addq.b  #1,E_FL(%a2)
        rts
1:      move.b  #0xFE,(%a3)
        move.b  %d1,1(%a3)
        move.b  E_X(%a2),%d1
        subq.b  #4,%d1
        move.b  %d1,2(%a3)
        rts
l_alive:                                        | $871D
        bsr     hit_arrows      | $D9C8: an arrow ends it
        bne.s   2f
1:      move.b  #0xF8,(%a0)
        addq.b  #1,E_FL(%a2)
        st      E_TG(%a2)
        snd     1,0x08                          | $8741
        rts
2:      bsr     touch_pit                       | $DA41
        move.b  #0x30,%d4                       | $8762: across x $30-$D0, lines $30-$C0
        move.b  #0xC0,%d5
        move.b  E_TG(%a2),%d0
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcc.s   3f
        move.b  #0xD0,%d3
        bsr     steer_right
        bra.s   4f
3:      move.b  #0x30,%d3
        bsr     steer_left
4:      bsr     move_obj                        | $DBF8
        moveq   #21,%d1                         | $8755: pose $40, $41 by frame counter bit 3
        btst    #3,V_FC+1(%a5)
        beq.s   5f
        moveq   #22,%d1
5:      move.b  #0xFE,(%a3)
        move.b  %d1,1(%a3)
        move.b  E_X(%a2),%d1
        subq.b  #4,%d1
        move.b  %d1,2(%a3)
        rts

| the enemies' pictures (save slots 26-33): ($FE, picture, x) from y - 7
draw_lair:
        lea     V_LPIC(%a5),%a2
        lea     V_LAIR(%a5),%a4
        moveq   #0,%d7
1:      tst.b   E_FL(%a4)
        beq.s   2f
        cmp.b   #0xFE,(%a2)
        bne.s   2f
        moveq   #0,%d0
        move.b  1(%a2),%d0
        cmp.b   #0xFF,%d0
        beq.s   2f
        mulu    #160,%d0
        lea     stage_table(%pc),%a0
        add.l   #spr16_gfx-stage_table,%a0
        add.l   %d0,%a0
        moveq   #0,%d3
        move.b  E_Y(%a4),%d3
        subq.w  #7,%d3
        bsr     nes_row_far
        moveq   #0,%d0
        move.b  2(%a2),%d0
        moveq   #16,%d6
        moveq   #26,%d1
        add.w   %d7,%d1
        movem.l %d7/%a2/%a4,-(%sp)
        bsr     draw_sprite_far
        movem.l (%sp)+,%d7/%a2/%a4
2:      addq.w  #4,%a2
        lea     16(%a4),%a4
        addq.w  #1,%d7
        cmp.w   #LAIR_N,%d7
        bne.s   1b
        rts
.ifdef CHAMBERTEST
.ifndef CHAMIDLE
CHAMIDLE = 274
.endif
.ifndef CHAMRNG
CHAMRNG = 1
.endif
.ifndef CHAMFC
CHAMFC = 87
.endif
cham_rng:                                       | the NES's random byte, frame by frame (if a table is given)
.ifdef CHAMRNGTAB
        move.w  V_CTEST(%a5),%d0
        sub.w   #CHAMIDLE,%d0
        bcs.s   9f
        cmp.w   #cham_tab_end-cham_tab,%d0
        bcc.s   9f
        lea     stage_table(%pc),%a0            | (the tables are with the data: far)
        add.l   #cham_tab-stage_table,%a0
        move.b  0(%a0,%d0.w),V_RNG+1(%a5)
9:
.endif
        rts
.ifdef CHAMRNGTAB
        .section .rodata
cham_tab:
        .include "chamrng.s"
cham_tab_end:
        .even
        .text
        .even
.endif
| check build: idle 274 frames (as build/w1_room20.pkl), then the pad of /tmp/potscript.py a frame late (the
| NES uses its pad a frame after reading it): left to 40, right 70-89, fire every 24 from 100 to 399, right
| 400-519, left 520-699
cham_pad:                                       | the script's pad (champad.s), a frame late as the NES
        addq.w  #1,V_CTEST(%a5)
        cmp.w   #CHAMEND,V_CTEST(%a5)           | (ends there in any case: the test's frames)
        bcs.s   1f
        move.w  #10,V_RSTATE(%a5)
        move.w  #1,V_RTIME(%a5)
1:      move.w  V_CTEST(%a5),%d0
        sub.w   #CHAMIDLE+1,%d0
        bcs.s   9f
        moveq   #0,%d1
        cmp.w   #cham_pad_end-cham_pad_tab,%d0
        bcc.s   8f
        lea     stage_table(%pc),%a0
        add.l   #cham_pad_tab-stage_table,%a0
        move.b  0(%a0,%d0.w),%d1
8:      move.w  V_HELD(%a5),%d0                 | pressed: what was not held before
        not.w   %d0
        and.w   %d1,%d0
        move.w  %d1,V_HELD(%a5)
        move.w  %d0,V_NEW(%a5)
9:      rts
        .section .rodata
cham_pad_tab:
        .include "champad.s"
cham_pad_end:
        .even
        .text
        .even
cham_log:                                       | Pit's y, x, the hearts' low byte, the pots' flags and timers
        cmp.w   #CHAMIDLE,V_CTEST(%a5)
        bcs     8f
        move.l  V_TESTP(%a5),%a0
        move.b  V_PY+1(%a5),(%a0)+
        move.b  V_PX+1(%a5),(%a0)+
        move.b  V_HEARTS+1(%a5),(%a0)+
        move.w  V_DOOR(%a5),%d0
        cmp.b   #0x25,%d0
        beq     3f
        cmp.b   #0x26,%d0
        beq     3f
        cmp.b   #0x23,%d0
        beq     5f
        cmp.b   #0x24,%d0
        beq     5f
        cmp.b   #0x27,%d0
        bne.s   0f
        move.b  HEALTH(%a5),(%a0)+              | the hot spring: Pit's health, and no pots
        moveq   #POT_N*2-2,%d0
1:      clr.b   (%a0)+
        dbra    %d0,1b
        bra     4f
0:      lea     V_POTS+1(%a5),%a1
        moveq   #POT_N-1,%d0
1:      move.b  (%a1),(%a0)+
        move.b  1(%a1),(%a0)+
        addq.w  #8,%a1
        dbra    %d0,1b
        bra     4f
3:      move.b  V_RSTATE+1(%a5),(%a0)+          | the shops: as tools/room_test.py logs them
        move.b  V_RTIME+1(%a5),(%a0)+
        move.b  V_TXS+1(%a5),(%a0)+
        move.b  V_TXI+1(%a5),(%a0)+
        move.b  V_LAIR+17(%a5),(%a0)+
        move.b  V_LAIR+33(%a5),(%a0)+
        move.b  V_LAIR+49(%a5),(%a0)+
        move.b  V_SPRICE(%a5),(%a0)+
        move.b  V_SPRICE+1(%a5),(%a0)+
        move.b  V_SPRICE+2(%a5),(%a0)+
        move.b  V_ITEMS+1(%a5),(%a0)+
        move.b  V_ITEMS(%a5),(%a0)+
        move.b  V_HEARTS(%a5),(%a0)+
        move.b  V_PIDX+1(%a5),(%a0)+
        move.b  V_H70(%a5),(%a0)+
        move.b  V_H71(%a5),(%a0)+
        bra.s   4f
5:      move.w  V_RSTATE(%a5),%d0               | the training room and the god: NES states
        cmp.w   #20,%d0
        bcs.s   51f
        sub.w   #10,%d0
        bra.s   52f
51:     cmp.w   #10,%d0
        bne.s   52f
        cmp.b   #0x23,V_DOOR+1(%a5)
        bne.s   52f
        moveq   #12,%d0
52:     move.b  %d0,(%a0)+
        move.b  V_RTIME+1(%a5),(%a0)+
        move.b  V_TXS+1(%a5),(%a0)+
        move.b  V_TXI+1(%a5),(%a0)+
        move.b  V_LAIR+17(%a5),(%a0)+
        move.b  V_LAIR+33(%a5),(%a0)+
        move.b  V_LAIR+49(%a5),(%a0)+
        move.b  V_R726+1(%a5),(%a0)+
        move.b  V_WEAP(%a5),(%a0)+
        move.b  V_WEAP+1(%a5),(%a0)+
        move.b  V_WEAP+2(%a5),(%a0)+
        move.b  V_STR+1(%a5),(%a0)+
        move.b  V_HEARTS(%a5),(%a0)+
        move.b  V_GIFT+1(%a5),(%a0)+
        move.b  V_GOT(%a5),(%a0)+
        move.b  V_LAIR+39(%a5),(%a0)+
4:
        lea     V_LAIR(%a5),%a1                 | and the enemies' y, flags, x
        moveq   #LAIR_N-1,%d0
2:      move.b  (%a1),(%a0)+
        move.b  1(%a1),(%a0)+
        move.b  3(%a1),(%a0)+
        lea     16(%a1),%a1
        dbra    %d0,2b
        lea     V_SREQ(%a5),%a1                 | and what the frame asked of the sound engine (byte by
        moveq   #5,%d0                          | byte: the log's place may be odd)
7:      move.b  (%a1)+,(%a0)+
        dbra    %d0,7b
        move.l  %a0,V_TESTP(%a5)
8:      clr.l   V_SREQ(%a5)
        clr.w   V_SREQ+4(%a5)
9:      rts
.endif
