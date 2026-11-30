| The pop-up (type $18, bank 2 $9051): walker slots 0 and 2. It rises out of the ground beside Pit, is
| open to arrows and touch only while its timer ($0706) is $40-$5F, spits one shot sideways meanwhile, and
| sinks again; the shot ($07F0, type $70, $9175) flies on and hurts Pit as it passes. Run after the snakes.

popups:
        lea     V_EN(%a5),%a2
        lea     V_ESPR(%a5),%a3
        moveq   #0,%d7
        bsr.s   popup
        lea     V_EN+16(%a5),%a2
        lea     V_ESPR+8(%a5),%a3
        moveq   #1,%d7

| $9062: a2 = the slot, a3 = its pictures, d7 = 0 for slot 0, 1 for slot 2
popup:
        move.b  E_FL(%a2),%d0
        move.b  %d0,%d1
        and.b   #0xF8,%d1
        cmp.b   #0x18,%d1
        bne     9f
        move.w  #0xFFFF,(%a3)                   | nothing to draw unless set below
        move.w  V_SCROLLED(%a5),%d1
        add.b   %d1,E_Y(%a2)
        and.w   #7,%d0
        beq     p_wait
        cmp.b   #0xF8,E_X(%a2)                  | $DD40
        bcc     j_gone
        cmp.b   #0xF8,E_Y(%a2)
        bcc     j_gone
        cmp.w   #1,%d0
        bne     dying_noscroll                  | $905C: hit: the end ($DD9D)
        move.b  6(%a2),%d0                      | $90D5: open while its timer is $40-$5F
        cmp.b   #0x40,%d0
        bcs.s   2f
        cmp.b   #0x60,%d0
        bcc.s   2f
        bsr     touch_pit                       | $DA41
        bsr     hit_all         | $D9C8, $DA1F
        bne.s   2f
1:      move.b  #0xF8,(%a0)                     | one arrow ends it: state 2, timer $FF
        and.b   #0xF8,E_FL(%a2)
        or.b    #2,E_FL(%a2)
        move.b  #0xFF,E_TG(%a2)
        snd     1,0x08
        bra     score_kill                      | $9115
2:      addq.b  #1,6(%a2)                       | $90F0, $911B
        bsr     hammer_form                     | $90F3: $DF9A
        move.b  6(%a2),%d0
        cmp.b   #0x7F,%d0
        beq     j_gone                          | down again: gone ($DD55)
        moveq   #10,%d1                         | pose 9: coming up
        cmp.b   #0x20,%d0
        bcs.s   4f
        cmp.b   #0x40,%d0
        bcs.s   3f
        cmp.b   #0x60,%d0
        bcc.s   3f
        bsr.s   p_shoot                         | $9140: open, poses $0C/$0D
        moveq   #13,%d1
        bra.s   5f
3:      moveq   #11,%d1                         | poses $0A/$0B
5:      btst    #2,FC(%a5)
        bne.s   4f
        addq.b  #1,%d1
4:      move.b  #0xFE,(%a3)
        move.b  %d1,1(%a3)
        move.b  E_X(%a2),%d0
        subq.b  #4,%d0
        move.b  %d0,2(%a3)
9:      rts

| $9147: the shot leaves from 12 lines up when its slot is free, the way of Pit
p_shoot:
        lea     V_SHOT(%a5),%a0
        move.b  1(%a0),%d0
        and.b   #0xF8,%d0
        bne.s   9f
        move.b  #0x70,1(%a0)
        move.b  E_Y(%a2),%d0
        sub.b   #0x0C,%d0
        move.b  %d0,(%a0)
        move.b  E_X(%a2),%d0
        move.b  %d0,3(%a0)
        move.b  #0x04,2(%a0)
        cmp.b   PX(%a5),%d0
        bcs.s   9f
        move.b  #0x0D,2(%a0)
9:      rts

| $907C: in its frame of every 128 (slot 0: 0, slot 2: 32), it takes Pit's line and his x plus -$20, 0, $10
| or $20 (from the random byte) and its own offset (0 or $10); it comes up there when Pit is on the ground
| and the ground under it is solid with nothing in front
p_wait:
        move.w  %d7,%d1
        lsl.b   #4,%d1                          | $01: 0 or $10
        move.b  %d1,%d0
        add.b   %d0,%d0
        add.b   FC(%a5),%d0
        and.b   #0x7F,%d0
        bne.s   9f
        move.b  V_RNG+1(%a5),%d0
        lsr.b   #3,%d0
        and.w   #3,%d0
        lea     p_offset(%pc),%a0
        add.b   0(%a0,%d0.w),%d1
        move.b  PY(%a5),E_Y(%a2)
        move.b  PX(%a5),%d0
        add.b   %d1,%d0
        move.b  %d0,E_X(%a2)
        tst.b   V_ST+1(%a5)                     | $1E & $C0: Pit in the air or dropping
        bne.s   9f
        bsr     esamples
        cmp.b   #0x40,ES3(%a5)
        bcs.s   9f
        cmp.b   #0x40,ES4(%a5)
        bcs.s   9f
        tst.b   ES5(%a5)
        bne.s   9f
        addq.b  #1,E_FL(%a2)
        clr.b   6(%a2)
9:      rts
p_offset:
        .byte   0xE0,0x00,0x10,0x20

| $9175: the shot (V_SHOT as $07F0: y, flags, direction, x): gone off the edge; passes through Pit,
| hurting him and pushing him right (the `cpx #$F0` sets carry for this slot); 1 pixel a frame right
| (direction 4), 1.5 left; direction 7 would be 1.5 right
shot:
        lea     V_SHOT(%a5),%a2
        move.w  #0xFFFF,V_SHOTPIC(%a5)
        move.b  1(%a2),%d0
        and.b   #0xF8,%d0
        cmp.b   #0x70,%d0
        bne     9f
        cmp.b   #0xF8,(%a2)
        bcc     8f
        cmp.b   #0xF8,3(%a2)
        bcc     8f
        move.w  V_SCROLLED(%a5),%d0
        add.b   %d0,(%a2)
        move.b  INV(%a5),-(%sp)
        bsr     shot_touch
        move.b  (%sp)+,%d0
        tst.w   V_PITDEAD(%a5)
        bne     8f
        tst.w   V_W3(%a5)                       | World 3 ($9423): a shot that touches Pit is gone, and it
        beq.s   0f                              | moves a pixel a frame either way ($945E)
        tst.b   %d0
        bne.s   5f
        tst.b   INV(%a5)
        bne.s   8f
5:      move.b  2(%a2),%d0
        and.b   #0x0F,%d0
        cmp.b   #8,%d0
        bcs.s   6f
        subq.b  #1,3(%a2)
        bra.s   3f
6:      addq.b  #1,3(%a2)
        bra.s   3f
0:      move.b  2(%a2),%d0                      | $91B0
        and.b   #0x0F,%d0
        cmp.b   #7,%d0
        beq.s   2f
        cmp.b   #8,%d0
        bcc.s   1f
        addq.b  #1,3(%a2)
        bra.s   3f
1:      subq.b  #1,3(%a2)
        btst    #0,FC(%a5)
        beq.s   3f
        subq.b  #1,3(%a2)
        bra.s   3f
2:      addq.b  #1,3(%a2)
        btst    #0,FC(%a5)
        beq.s   3f
        addq.b  #1,3(%a2)
3:      move.w  #9,V_SHOTPIC(%a5)               | $91D9: $A9 at y - 4
9:      rts
8:      clr.b   1(%a2)
        move.b  #0xF8,(%a2)
        rts

| $DA41 for the shot: as touch_pit, but Pit is pushed 4 right and the shot 4 left
shot_touch:
        tst.b   INV(%a5)
        bne     9f
        moveq   #0x0F,%d1
        btst    #2,V_HELD+1(%a5)
        beq.s   1f
        moveq   #7,%d1
1:      move.b  PY(%a5),%d0
        subq.b  #4,%d0
        sub.b   (%a2),%d0
        bcc.s   2f
        not.b   %d0
2:      cmp.b   %d1,%d0
        bcc.s   9f
        move.b  PX(%a5),%d0
        sub.b   3(%a2),%d0
        bcc.s   3f
        not.b   %d0
3:      cmp.b   #8,%d0
        bcc.s   9f
        addq.b  #4,PX(%a5)
        subq.b  #4,3(%a2)
        move.b  #0x7F,INV(%a5)
        snd     1,0x80                          | ($DA92: Pit hurt)
        bsr     skill_hurt
        move.l  V_ETAB(%a5),%a0                 | (the world's own damage table)
        move.b  16+14(%a0),%d0                  | type $70
        sub.b   %d0,HEALTH(%a5)
        bcc.s   4f
        clr.b   HEALTH(%a5)
4:      bra     health_out
9:      rts

| Draw the shot (save slot 37): 8 x 8 from y - 3
draw_shot:
        moveq   #0,%d0
        move.b  V_SHOTPIC+1(%a5),%d0
        tst.b   V_SHOTPIC(%a5)
        bmi.s   9f
        moveq   #0,%d3
        move.b  V_SHOT(%a5),%d3
        addq.w  #1,%d3                          | (World 2's, $A37B: at its y)
        tst.w   V_W2(%a5)
        bne.s   1f
        subq.w  #4,%d3
1:
        moveq   #0,%d1
        move.b  V_SHOT+3(%a5),%d1
        moveq   #37,%d2
        cmp.w   #15,%d0                         | (15 on: World 2's own)
        bcs     walker_pic2
        sub.w   #15,%d0
        mulu    #80,%d0
        far     w2_spr8,%a0
        add.w   %d0,%a0
        bra     walker_pic3
9:      rts
