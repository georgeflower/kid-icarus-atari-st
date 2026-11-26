| The chambers' text, and the shops behind doors $25 (the shop) and $26 (the black market).
|
| Text (bank 6 $95D4): V_TXS ($04E2) = a script, 1-13; every 8th frame ($04E3) one step of it: a character
| one place to the right of the last ($0105, then $0107), $FE lo hi sets the place, $FD n lo hi copies n
| characters from RAM ($0120, "  PIT  "), $FC n waits n steps, $FF ends. V_TXS $F0 and up clears: $FF the
| two lines from row 6 and 8 column 8, else 22 places from the last place and two rows lower ($958D).
| The characters go into V_TXG (NES rows 6, 8 and 14, 32 columns, $FF nothing); r_show draws the places
| that differ from what each room buffer holds (V_TXD).
|
| The shops (bank 6 $8B3D, $8FF4): the keeper at (88, 120) and three items at (136, 88/120/156); Pit buys
| one by touching it ($D9BE: |dy| < 12, |dx| < 8) when he has the hearts, the black market on credit with
| the card. Then the others go, the keeper thanks him, and the shop fills again with a new kind of shop
| (the black market does not). Haggling (the second pad's A and B, here the H key) once per visit changes
| the prices: lower with some strength, higher without ($8C5E, $8F7E).

TX_ROWS = 3                                     | NES rows 6, 8 and 14
TXSIZE  = TX_ROWS*32

| at a chamber's start: no text
text_reset:
        clr.w   V_TXS(%a5)
        clr.w   V_TXC(%a5)
        clr.w   V_TXI(%a5)
        clr.w   V_TXN(%a5)
        clr.w   V_TXM(%a5)
        lea     V_TXG(%a5),%a0
        move.w  #3*TXSIZE/4-1,%d0               | the text and both buffers' copies
1:      move.l  #-1,(%a0)+
        dbra    %d0,1b
        rts

| after the room's code: words to clear go at once (the NMI that ends the frame, $9556)
text_flush:
        move.w  V_TXS(%a5),%d0
        cmp.w   #0xF0,%d0
        bcc     text_clear
        rts

| $95D4, once a frame before the room's own code
text_step:
        move.w  V_TXS(%a5),%d0
        beq.s   9f
        cmp.w   #0xF0,%d0
        bcc     text_clear                      | (the NMI does it, $9556)
        tst.b   %d0
        bmi.s   9f
        addq.b  #1,V_TXC+1(%a5)
        moveq   #7,%d1
        and.b   V_TXC+1(%a5),%d1
        bne.s   9f
1:      bsr     tx_byte
        cmp.b   #0xFC,%d0
        bcc.s   2f
        bsr     tx_put                          | a character
        addq.w  #1,V_TXI(%a5)
9:      rts
2:      bne.s   3f
        tst.w   V_TXN(%a5)                      | $FC n: wait n steps ($961A)
        bne.s   21f
        addq.w  #1,V_TXI(%a5)
        bsr     tx_byte
        move.w  %d0,V_TXM(%a5)
        subq.w  #1,V_TXI(%a5)
21:     addq.w  #1,V_TXN(%a5)
        move.w  V_TXN(%a5),%d0
        cmp.w   V_TXM(%a5),%d0
        bcs.s   9b
        clr.w   V_TXN(%a5)
        clr.w   V_TXM(%a5)
        addq.w  #1,V_TXI(%a5)
        rts
3:      cmp.b   #0xFD,%d0
        bne.s   4f
        tst.w   V_TXN(%a5)                      | $FD n lo hi: n characters from RAM ($9642): only
        bne.s   31f                             | $0120 is used, Pit's name
        addq.w  #1,V_TXI(%a5)
        bsr     tx_byte
        move.w  %d0,V_TXM(%a5)
        subq.w  #1,V_TXI(%a5)
31:     move.w  V_TXN(%a5),%d0
        lea     pit_name(%pc),%a0
        move.b  0(%a0,%d0.w),%d0
        bsr     tx_put
        addq.w  #1,V_TXN(%a5)
        subq.w  #1,V_TXM(%a5)
        bne.s   9b
        clr.w   V_TXN(%a5)
        addq.w  #4,V_TXI(%a5)
        rts
4:      cmp.b   #0xFE,%d0
        bne.s   5f
        addq.w  #1,V_TXI(%a5)                   | $FE lo hi: the place ($9665), and on at once
        bsr     tx_byte
        move.b  %d0,V_TXA+1(%a5)
        addq.w  #1,V_TXI(%a5)
        bsr     tx_byte
        move.b  %d0,V_TXA(%a5)
        addq.w  #1,V_TXI(%a5)
        bra     1b
5:      clr.w   V_TXS(%a5)                      | $FF: the end ($968A)
        clr.w   V_TXC(%a5)
        clr.w   V_TXI(%a5)
        clr.w   V_TXN(%a5)
        clr.w   V_TXM(%a5)
        rts

| d0 = the script's byte at V_TXI
tx_byte:
        move.w  V_TXS(%a5),%d0
        subq.w  #1,%d0
        add.w   %d0,%d0
        lea     stage_table(%pc),%a0
        add.l   #text_scripts-stage_table,%a0
        move.w  0(%a0,%d0.w),%d0
        add.w   V_TXI(%a5),%d0
        move.b  0(%a0,%d0.w),%d0
        and.w   #0xFF,%d0
        rts

| the next place gets character d0 ($96EC: the place counts up first)
tx_put:
        addq.w  #1,V_TXA(%a5)
        move.w  V_TXA(%a5),%d1
| character d0 at NES name table address d1 (rows 6, 8, 14 of the first table are kept)
tx_cell:
        move.w  %d1,%d2
        sub.w   #0x2000,%d2
        lsr.w   #5,%d2
        and.w   #31,%d1
        moveq   #0,%d3
        cmp.w   #6,%d2
        beq.s   1f
        moveq   #32,%d3
        cmp.w   #8,%d2
        beq.s   1f
        moveq   #64,%d3
        cmp.w   #14,%d2
        bne.s   9f
1:      add.w   %d1,%d3
        lea     V_TXG(%a5),%a0
        move.b  %d0,0(%a0,%d3.w)
9:      rts

| $958D: clear 22 places of two rows: $FF rows 6 and 8 from column 8, else the last place and two rows down
text_clear:
        move.w  #0x20C8,%d4
        cmp.w   #0xFF,%d0
        beq.s   1f
        move.w  V_TXA(%a5),%d4
1:      bsr.s   2f
        add.w   #0x40,%d4
        bsr.s   2f
        clr.w   V_TXS(%a5)
        rts
2:      moveq   #21,%d5
3:      move.w  %d4,%d1
        add.w   %d5,%d1
        moveq   #0x12,%d0
        bsr.s   tx_cell
        dbra    %d5,3b
        rts

pit_name:                                       | $0120 (as the game keeps it): "  PIT  "
        .byte   0x12,0x12,0x25,0x1E,0x29,0x12,0x12
        .even

| r_show: the places of the text that differ from what buffer V_K holds (after its sprites are put back)
draw_text_cells:
        lea     V_TXG(%a5),%a2
        lea     V_TXD(%a5),%a3
        tst.w   V_K(%a5)
        beq.s   1f
        lea     TXSIZE(%a3),%a3
1:      moveq   #0,%d7                          | the place: row * 32 + column
2:      move.b  (%a2)+,%d0
        cmp.b   (%a3)+,%d0
        beq.s   8f
        move.b  %d0,-1(%a3)
        cmp.b   #0xFF,%d0
        beq.s   8f
        movem.l %d7/%a2-%a3,-(%sp)
        bsr.s   draw_cell
        movem.l (%sp)+,%d7/%a2-%a3
8:      addq.w  #1,%d7
        cmp.w   #TXSIZE,%d7
        bne.s   2b
        rts

| character d0 at place d7 of V_TXG: cleared to colour 0, then the font's ink in FONT_COLOUR
draw_cell:
        move.w  %d7,%d1
        lsr.w   #5,%d1                          | 0, 1, 2: NES rows 6, 8, 14
        moveq   #6*8,%d3
        subq.w  #1,%d1
        bcs.s   1f
        moveq   #8*8,%d3
        subq.w  #1,%d1
        bcs.s   1f
        moveq   #14*8,%d3
1:      bsr     nes_row
        mulu    #LINE,%d3
        move.l  V_WIN(%a5),%a0
        add.l   %d3,%a0
        moveq   #31,%d1
        and.w   %d7,%d1
        move.w  %d1,%d2
        lsr.w   #1,%d2
        lsl.w   #3,%d2
        lea     PF(%a0,%d2.w),%a0
        and.w   #1,%d1
        add.w   %d1,%a0
        and.w   #0xFF,%d0
        lsl.w   #3,%d0
        lea     font_gfx(%pc),%a1
        add.w   %d0,%a1
        moveq   #7,%d4
2:      move.b  (%a1)+,%d0
        moveq   #FONT_COLOUR,%d6
        moveq   #3,%d5
        move.l  %a0,%a4
3:      moveq   #0,%d1
        lsr.w   #1,%d6
        bcc.s   4f
        move.b  %d0,%d1
4:      move.b  %d1,(%a4)
        addq.w  #2,%a4
        dbra    %d5,3b
        lea     LINE(%a0),%a0
        dbra    %d4,2b
        rts

| ---- the shops -------------------------------------------------------------------------------------
| V_LAIR's first four slots: the keeper ($0760), the items ($0770-$0790: y, flags $80 + item, target, x);
| V_SPIC: their pictures in shop_gfx (-1 none).

| $8B5A / $9011 ($3A = 6): the kind of shop, its items and prices
shop_setup:
        lea     V_SPIC(%a5),%a0
        move.l  #-1,(%a0)
        move.w  V_DOOR(%a5),%d0
        cmp.b   #0x25,%d0
        beq.s   1f
        cmp.b   #0x26,%d0
        bne.s   9f
1:      bsr.s   shop_stock
9:      rts

| $8B5D: kind ($8B6F: the black market 5, else the random byte & 3, 3 as 2), items ($8ED6), prices
shop_stock:
        moveq   #5,%d0
        cmp.b   #0x26,V_DOOR+1(%a5)
        beq.s   1f
        moveq   #3,%d0
        and.b   V_RNG+1(%a5),%d0
        cmp.b   #2,%d0
        bcs.s   1f
        moveq   #2,%d0
1:
.ifdef CHAMKIND
        moveq   #CHAMKIND,%d0                   | check build: the kind the NES's state has
.endif
        move.w  %d0,V_SHOPK(%a5)
        clr.b   V_H70(%a5)                      | $8ED6
        clr.b   V_H71(%a5)
        lea     V_SITEMS(%a5),%a1
        cmp.w   #5,%d0
        bcc.s   2f
        mulu    #3,%d0                          | $8EF4: three items of the kind
        lea     stage_table(%pc),%a0
        add.l   #shop_items-stage_table,%a0
        add.w   %d0,%a0
        move.b  (%a0)+,(%a1)+
        move.b  (%a0)+,(%a1)+
        move.b  (%a0)+,(%a1)+
        bra.s   4f
2:      lea     stage_table(%pc),%a0            | $8F07: per weapon, by whether it is owned
        add.l   #bm_items-stage_table,%a0
        lea     V_WEAP(%a5),%a2
        moveq   #2,%d1
3:      move.b  (%a0),%d0
        tst.b   (%a2)+
        bpl.s   31f
        move.b  3(%a0),%d0
31:     move.b  %d0,(%a1)+
        addq.w  #1,%a0
        dbra    %d1,3b
4:      clr.w   V_PIDX(%a5)
        bsr     haggle_index
        bra     shop_prices

| $8F7E: after haggling (both $70 and $71) the price row: haggle_table[world + strength (4 at most)] + 1
haggle_index:
        cmp.w   #5,V_SHOPK(%a5)
        bcc.s   9f
        tst.b   V_H71(%a5)
        beq.s   9f
        tst.b   V_H70(%a5)
        beq.s   9f
        move.w  V_STR(%a5),%d0                  | (World 1: world_kind 0)
        cmp.w   #5,%d0
        bcs.s   1f
        moveq   #4,%d0
1:      lea     stage_table(%pc),%a0
        add.l   #haggle_table-stage_table,%a0
        move.b  0(%a0,%d0.w),%d0
        addq.b  #1,%d0
        and.w   #0xFF,%d0
        move.w  %d0,V_PIDX(%a5)
9:      rts

| $8FAE: the three prices (tens as two digits, $21 = 210)
shop_prices:
        lea     V_SITEMS(%a5),%a1
        lea     V_SPRICE(%a5),%a2
        moveq   #2,%d1
        cmp.w   #5,V_SHOPK(%a5)
        bcc.s   3f
1:      moveq   #0,%d0
        move.b  (%a1)+,%d0
        subq.w  #5,%d0
        mulu    #3,%d0
        add.w   V_PIDX(%a5),%d0
        lea     stage_table(%pc),%a0
        add.l   #shop_prices_t-stage_table,%a0
        move.b  0(%a0,%d0.w),(%a2)+
        dbra    %d1,1b
        rts
3:      lea     stage_table(%pc),%a0
        add.l   #bm_prices-stage_table,%a0
        lea     V_WEAP(%a5),%a1
4:      move.b  (%a0),%d0
        tst.b   (%a1)+
        bpl.s   5f
        move.b  3(%a0),%d0
5:      move.b  %d0,(%a2)+
        addq.w  #1,%a0
        dbra    %d1,4b
        rts

| $8F4A (the NMI, each frame in rooms $25/$26): the prices on row 14, columns 9, 14, 19: tens, units, 0
shop_price_text:
        lea     V_SPRICE(%a5),%a2
        lea     V_TXG+64+9(%a5),%a0
        moveq   #2,%d1
1:      move.b  (%a2)+,%d0
        move.b  %d0,%d2
        lsr.b   #4,%d2
        move.b  %d2,(%a0)
        and.b   #15,%d0
        move.b  %d0,1(%a0)
        clr.b   2(%a0)
        addq.w  #5,%a0
        dbra    %d1,1b
        rts

| one frame of a shop (V_RSTATE as $3A: 8 the welcome, 9 the shop, 10 the end)
shop_frame:
        bsr     shop_price_text
        cmp.w   #9,V_RSTATE(%a5)
        beq     shop_9
| $8B92 / $9017: the welcome, Pit still
        move.w  V_RTIME(%a5),%d0
        bne.s   2f
        move.w  #1,V_RTIME(%a5)                 | $8B9D: first frame: the words, the items ($8CBF)
        moveq   #5,%d0
        cmp.b   #0x26,V_DOOR+1(%a5)
        bne.s   1f
        moveq   #9,%d0
1:      move.w  %d0,V_TXS(%a5)
        bsr     place_items                     | (not drawn this frame)
        bra     keeper
2:      tst.w   V_TXS(%a5)
        bne.s   3f
        move.w  #9,V_RSTATE(%a5)                | the words done: the shop
        clr.w   V_RTIME(%a5)
        bra     keeper
3:      bsr     items                           | $8CEB
        bra     keeper

shop_9:
        cmp.b   #0x26,V_DOOR+1(%a5)
        beq     bm_9
        tst.b   V_RTIME+1(%a5)                  | $8C26
        bmi     shop_thanks
        bsr     room_pit                        | $80B2: Pit, and the door ends it
        beq     room_leave
        bsr     arrows                          | $90F0
        bsr     haggle                          | $8C5E
        bsr     keeper
        bsr     items
        bsr     items_left
        bpl.s   1f
        bsr     haggle_index                    | $8F7E, $8FAE
        bra     shop_prices
1:      move.w  #0x80,V_RTIME(%a5)              | $8C53: bought: the words go
        move.w  #0xFF,V_TXS(%a5)
        rts

| $8C03: after a sale, every 4 frames: $90 "THANK-YOU VERY MUCH.", $D0 the words go, $F8 a new shop
shop_thanks:
        moveq   #3,%d0
        and.w   V_FC(%a5),%d0
        bne.s   2f
        addq.b  #1,V_RTIME+1(%a5)
        move.b  V_RTIME+1(%a5),%d0
        cmp.b   #0xF8,%d0
        bcc.s   1f
        cmp.b   #0xD0,%d0
        bne.s   11f
        move.w  #0xFF,V_TXS(%a5)
        bra.s   2f
11:     cmp.b   #0x90,%d0
        bne.s   2f
        move.w  #8,V_TXS(%a5)
        bra.s   2f
1:      clr.w   V_RTIME(%a5)                    | $8BE2: the shop again
        clr.w   V_R726(%a5)
        move.w  #8,V_RSTATE(%a5)
        bra     shop_stock
2:      bsr     room_pit                        | $8C1B
        beq     room_leave
        bsr     arrows
        bra     keeper

| $9067: the black market: one sale, then only the keeper
bm_9:
        tst.b   V_RTIME+1(%a5)
        bmi.s   bm_after
        bne.s   2f
        bsr     room_pit
        beq     room_leave
        bsr     arrows
        bsr     keeper
        bsr     items
        bsr     items_left
        bpl.s   1f
2:      bsr     haggle_index                    | $9087
        bra     shop_prices
1:      move.w  #0xFF,V_TXS(%a5)                | $9090
        move.w  #0x80,V_RTIME(%a5)
        rts
| $9041: every 4 frames up to $F8: $90 "HA,HA,HA, THANKS A LOT." (on credit "OK KID, I'LL LET YOU HAVE IT ON
| CREDIT.", and skill loses the points of 16), $F0 the words go
bm_after:
        cmp.b   #0xF8,V_RTIME+1(%a5)
        bcc.s   2f
        moveq   #3,%d0
        and.w   V_FC(%a5),%d0
        bne.s   2f
        addq.b  #1,V_RTIME+1(%a5)
        move.b  V_RTIME+1(%a5),%d0
        cmp.b   #0xF0,%d0
        bne.s   1f
        move.w  #0xFF,V_TXS(%a5)
        bra.s   2f
1:      cmp.b   #0x90,%d0
        bne.s   2f
        moveq   #11,%d0
        sub.w   V_CREDIT(%a5),%d0
        move.w  %d0,V_TXS(%a5)
        tst.w   V_CREDIT(%a5)
        beq.s   2f
        moveq   #0x10,%d0                       | $E36F
        bsr     points
        bsr     skill_sub
2:      bsr     room_pit                        | $905C
        beq     room_leave
        bsr     arrows
        bra     keeper

| $8C5E: haggling (the second pad's A and B: the H key), once a visit
haggle:
        move.b  V_RTIME+1(%a5),%d0
        bne.s   2f
        tst.b   V_H71(%a5)
        bne.s   9f
        tst.w   V_P2(%a5)
        beq.s   9f
        move.b  #1,V_H71(%a5)
        move.w  #1,V_RTIME(%a5)
9:      rts
2:      cmp.b   #0x10,%d0
        bcs.s   5f
        beq.s   3f
        tst.w   V_TXS(%a5)                      | the answer said: the new prices
        bne.s   9b
        clr.w   V_RTIME(%a5)
        move.b  #1,V_H70(%a5)
        rts
3:      move.b  #1,V_H70(%a5)                   | $8C8F: the answer by the new price row
        move.w  V_PIDX(%a5),-(%sp)
        bsr     haggle_index
        moveq   #6,%d0                          | lower: "I GUESS I CAN'T WIN!"
        cmp.w   #2,V_PIDX(%a5)
        bcs.s   4f
        moveq   #7,%d0                          | higher: "GO ON! WHO DO YOU THINK I AM?"
4:      move.w  %d0,V_TXS(%a5)
        move.w  (%sp)+,V_PIDX(%a5)
        clr.b   V_H70(%a5)
5:      addq.b  #1,V_RTIME+1(%a5)
        rts

| $8BD5: the keeper at (88, 120): the shop's (pose 2) or the black market's ($9C)
keeper:
        lea     V_LAIR(%a5),%a0
        move.b  #0x58,(%a0)
        move.b  #0x78,3(%a0)
        moveq   #0,%d0
        cmp.b   #0x26,V_DOOR+1(%a5)
        bne.s   1f
        moveq   #1,%d0
1:      move.b  %d0,V_SPIC(%a5)
        rts

| $8CBF: the three items at their places, flags $80 + item
place_items:
        lea     V_LAIR+16(%a5),%a1
        lea     stage_table(%pc),%a0
        add.l   #item_places-stage_table,%a0
        lea     V_SITEMS(%a5),%a2
        moveq   #2,%d1
1:      move.b  (%a0)+,(%a1)
        addq.w  #1,%a0
        move.b  (%a0)+,2(%a1)
        move.b  (%a0)+,3(%a1)
        move.b  (%a2)+,%d0
        or.b    #0x80,%d0
        move.b  %d0,1(%a1)
        lea     16(%a1),%a1
        dbra    %d1,1b
        rts

| N clear when any item is gone (the flags of all three ored, $8C3C)
items_left:
        move.b  V_LAIR+17(%a5),%d0
        or.b    V_LAIR+33(%a5),%d0
        or.b    V_LAIR+49(%a5),%d0
        rts

| $8CEB: each item: while all three are there, Pit touching it buys it ($8D2B), else it is drawn; once one
| is gone the others go too
items:
        moveq   #0,%d7
1:      move.w  %d7,%d0
        addq.w  #1,%d0
        lsl.w   #4,%d0
        lea     V_LAIR(%a5),%a2
        add.w   %d0,%a2
        move.b  V_LAIR+17(%a5),%d0              | $8CE1
        and.b   V_LAIR+33(%a5),%d0
        and.b   V_LAIR+49(%a5),%d0
        bpl.s   5f
        bsr     pit_touches
        bne.s   3f
        movem.l %d7/%a2,-(%sp)
        bsr     buy
        movem.l (%sp)+,%d7/%a2
        bne.s   5f
3:      moveq   #15,%d0                         | $8D03: drawn
        and.b   E_FL(%a2),%d0
        addq.b  #3,%d0
        lea     V_SPIC+1(%a5),%a0
        move.b  %d0,0(%a0,%d7.w)
        bra.s   6f
5:      clr.b   E_FL(%a2)                       | $8D18: gone ($DD55)
        clr.b   E_TG(%a2)
        clr.b   E_X(%a2)
        move.b  #0xF8,E_Y(%a2)
        lea     V_SPIC+1(%a5),%a0
        st      0(%a0,%d7.w)
6:      addq.w  #1,%d7
        cmp.w   #3,%d7
        bne.s   1b
        rts

| $D9BE with Pit: Z set when |Pit's y - y| < 12 and |Pit's x - x| < 8 (a2 the object)
pit_touches:
        move.b  PY(%a5),%d0
        sub.b   E_Y(%a2),%d0
        bcc.s   1f
        not.b   %d0
1:      cmp.b   #12,%d0
        bcc.s   8f
        move.b  PX(%a5),%d0
        sub.b   E_X(%a2),%d0
        bcc.s   2f
        not.b   %d0
2:      cmp.b   #8,%d0
        bcc.s   8f
        moveq   #0,%d0
        rts
8:      moveq   #1,%d0
        rts

| $8D2B: buy the item at a2 (Z clear when bought): its price from its place in the list, paid in hearts; at
| the black market with the card and no debt, on credit
buy:
        cmp.w   #5,V_SHOPK(%a5)
        bne.s   1f
        clr.w   V_CREDIT(%a5)
1:      moveq   #15,%d6                         | $0D: the item
        and.b   E_FL(%a2),%d6
        lea     V_SITEMS(%a5),%a0               | $8D78: its place (the third if not the first two)
        moveq   #0,%d1
2:      cmp.b   0(%a0,%d1.w),%d6
        beq.s   3f
        addq.w  #1,%d1
        cmp.w   #2,%d1
        bcs.s   2b
3:      lea     V_SPRICE(%a5),%a0
        move.b  0(%a0,%d1.w),%d0                | $8D8E, $8DA3: tens digit * 100 + units * 10
        moveq   #0,%d5
        move.b  %d0,%d5
        lsr.b   #4,%d5
        mulu    #100,%d5
        and.w   #15,%d0
        mulu    #10,%d0
        add.w   %d0,%d5
        move.w  V_HEARTS(%a5),%d4
        sub.w   %d5,%d4
        bcs.s   5f
        move.w  %d6,%d0                         | enough: $8E03
        bsr     give_item
        beq.s   9f
        move.w  %d4,V_HEARTS(%a5)               | $8DDB
        bra.s   8f
5:      cmp.w   #5,V_SHOPK(%a5)                 | $8D50: on credit?
        bne.s   9f
        tst.b   V_ITEMS+3(%a5)
        beq.s   9f
        tst.w   V_DEBT(%a5)
        bne.s   9f
        move.w  #1,V_CREDIT(%a5)
        move.w  %d6,%d0
        bsr     give_item
        beq.s   9f
        sub.w   V_HEARTS(%a5),%d5               | $8DE8: the debt is what was missing
        move.w  %d5,V_DEBT(%a5)
        clr.w   V_HEARTS(%a5)
8:      moveq   #1,%d0
        rts
9:      moveq   #0,%d0
        rts

| $8E03: give item d0 (Z clear when given): 0-2 a weapon (the points of 16 to skill), 3 nothing, 4 the barrel,
| 5 the chalice (health + 7), 6 a bottle (one, or eight with the barrel), 7 a hammer, 8 a feather (99 at
| most), 9 the torch, 10 the pencil; most give the points of 1 to skill
give_item:
        cmp.w   #3,%d0
        bcc.s   1f
        lea     V_WEAP(%a5),%a0                 | $8E1E: a weapon (kept as it is if already had)
        add.w   %d0,%a0
        moveq   #15,%d1
        and.b   (%a0),%d1
        bne.s   12f
        moveq   #1,%d1
12:     move.b  %d1,(%a0)
        moveq   #0x10,%d0
        bra     gi_points
1:      beq     gi_no
        cmp.w   #5,%d0
        bcc.s   2f
        move.b  V_ITEMS(%a5),%d1                | 4: the barrel
        and.b   #0xC0,%d1
        cmp.b   #0x40,%d1
        bcc     gi_no
        or.b    #0x40,V_ITEMS(%a5)
        bra     gi_one
2:      bne.s   3f
        add.b   #7,HEALTH(%a5)                  | 5: the chalice
        bra     gi_yes
3:      cmp.w   #7,%d0
        bcc.s   4f
        moveq   #1,%d2                          | 6: a bottle
        move.b  V_ITEMS(%a5),%d1
        and.b   #0xC0,%d1
        beq.s   31f
        moveq   #8,%d2
31:     moveq   #0x3F,%d1
        and.b   V_ITEMS(%a5),%d1
        cmp.b   %d2,%d1
        bcc.s   gi_no
        addq.b  #1,V_ITEMS(%a5)
        bra.s   gi_one
4:      bne.s   5f
        cmp.b   #99,V_ITEMS+2(%a5)              | 7: a hammer ($EAFE)
        bcc.s   gi_no
        addq.b  #1,V_ITEMS+2(%a5)
        bra.s   gi_one
5:      cmp.w   #9,%d0
        bcc.s   6f
        cmp.b   #0x63,V_ITEMS+1(%a5)            | 8: a feather
        bcc.s   gi_no
        addq.b  #1,V_ITEMS+1(%a5)
        bra.s   gi_one
6:      lea     V_TORCH(%a5),%a0                | 9: the torch, 10: the pencil
        cmp.w   #9,%d0
        beq.s   7f
        addq.w  #1,%a0
7:      tst.b   (%a0)
        bne.s   gi_no
        addq.b  #1,(%a0)
gi_one: moveq   #1,%d0
gi_points:
        bsr     points
        lea     V_SKILL(%a5),%a0
        bsr     add3
gi_yes: moveq   #1,%d0
        rts
gi_no:  moveq   #0,%d0
        rts

| the shop's pictures (save slots 4-7): the keeper, then the items
draw_shop:
        lea     V_SPIC(%a5),%a2
        lea     V_LAIR(%a5),%a4
        moveq   #0,%d7
1:      moveq   #0,%d0
        move.b  (%a2),%d0
        cmp.b   #0xFF,%d0
        beq.s   2f
        lea     stage_table(%pc),%a0
        add.l   #shop_dy-stage_table,%a0
        moveq   #0,%d3
        move.b  E_Y(%a4),%d3
        sub.b   0(%a0,%d0.w),%d3
        mulu    #160,%d0
        lea     stage_table(%pc),%a0
        add.l   #shop_gfx-stage_table,%a0
        add.l   %d0,%a0
        bsr     nes_row
        moveq   #0,%d0
        move.b  E_X(%a4),%d0
        subq.w  #4,%d0
        moveq   #16,%d6
        moveq   #4,%d1
        add.w   %d7,%d1
        movem.l %d7/%a2/%a4,-(%sp)
        bsr     draw_sprite
        movem.l (%sp)+,%d7/%a2/%a4
2:      addq.w  #1,%a2
        lea     16(%a4),%a4
        addq.w  #1,%d7
        cmp.w   #4,%d7
        bne.s   1b
        rts
