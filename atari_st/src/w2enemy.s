| World 2's enemies (bank 2 $9B17 on: the walkers' slots $A597, the second group $9F30, the shot $A327, the
| stage's item $AA07). They are World 1's kinds in new clothes: the same slots, samples, hits and ends
| (enemies.s), but the camera moves sideways, so each loses the camera's step from its x ($9F17) where
| World 1's gain it on their y.
| Done: the snakes (type $10). Not yet: the pop-up ($18), $48, the second group, the item.

w2_enemies:
        bsr.s   w2_walkers                      | $A597
        rts

| $A597: with all four slots free they get the type of the camera's screen ($BCF9 by $04D1), at most four
| times running ($DCD1); else each slot runs.
w2_walkers:
        lea     V_EN(%a5),%a2
        move.b  E_FL(%a2),%d0
        or.b    8+E_FL(%a2),%d0
        or.b    16+E_FL(%a2),%d0
        or.b    24+E_FL(%a2),%d0
        bne.s   5f
        move.w  V_CX(%a5),%d0                   | $04D1 = $1B: the camera's screen and one
        lsr.w   #8,%d0
        addq.w  #1,%d0
        move.l  V_WTYPES(%a5),%a0
        move.b  0(%a0,%d0.w),%d0
        lsl.b   #3,%d0
        move.b  %d0,%d1                         | $DCD1
        and.b   #0xF8,%d1
        move.b  V_TYPECNT+1(%a5),%d2
        and.b   #0xF8,%d2
        cmp.b   %d1,%d2
        bne.s   3f
        move.b  V_TYPECNT+1(%a5),%d2
        and.b   #7,%d2
        cmp.b   #3,%d2
        bcc.s   9f                              | four times already
        addq.b  #1,V_TYPECNT+1(%a5)
        bra.s   4f
3:      move.b  %d1,V_TYPECNT+1(%a5)
4:      move.b  %d0,E_FL(%a2)
        move.b  %d0,8+E_FL(%a2)
        move.b  %d0,16+E_FL(%a2)
        move.b  %d0,24+E_FL(%a2)
9:      rts
5:      moveq   #0,%d7                          | $A5E7: each slot
6:      move.w  %d7,%d0
        lsl.w   #3,%d0
        lea     V_EN(%a5),%a2
        add.w   %d0,%a2
        lea     V_ESPR(%a5),%a3
        move.w  %d7,%d0
        lsl.w   #2,%d0
        add.w   %d0,%a3
        move.w  #0xFFFF,(%a3)                   | nothing to draw unless set below
        bsr.s   w2_snake
        addq.w  #1,%d7
        cmp.w   #4,%d7
        bne.s   6b
        rts

| $A5F8: a snake (type $10). a2 = slot, a3 = its pictures, d7 = slot number (kept)
w2_snake:
        move.b  E_FL(%a2),%d0
        move.b  %d0,%d1
        and.b   #0xF8,%d1
        cmp.b   #0x10,%d1
        bne.s   9f
        move.w  V_SCROLLED(%a5),%d1             | $9F17
        sub.b   %d1,E_X(%a2)
        and.b   #7,%d0
        beq.s   1f
        cmp.b   #1,%d0
        bne     dying_noscroll                  | $DEEA
        bsr     esamples                        | alive: $E08B; gone at the edges ($DF67)
        cmp.b   #0xF8,E_Y(%a2)
        bcc     remove
        cmp.b   #0xFC,E_X(%a2)
        bcc     remove
        bra     walker_live                     | hits, touching Pit, walking, the picture: as World 1's
| $A65B: waiting: it looks at a place that goes down the screen with the frame counter, a column a slot,
| and comes out where a jar ($6F) is under it
1:      move.w  %d7,%d0
        lsl.b   #6,%d0
        add.b   FC(%a5),%d0
        move.b  %d0,%d1
        and.b   #0xF0,%d1
        move.b  %d1,E_Y(%a2)
        lsl.b   #4,%d0
        move.b  %d0,E_X(%a2)
        bsr     esamples
        cmp.b   #0x6F,ES3(%a5)
        bne.s   9f
        move.b  #0x0D,E_TG(%a2)                 | $A5D6
        clr.b   E_VX(%a2)
        clr.b   E_VY(%a2)
        addq.b  #4,E_X(%a2)
        addq.b  #1,E_FL(%a2)
9:      rts
