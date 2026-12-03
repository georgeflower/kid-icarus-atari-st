| Pit's death: the "SACRED WORDS" screen with the password (fixed bank $C8A1), then the stage again.
| The password is the CONTINUE record ($600D-$602A: the 27 bytes kept at each stage's start, area,
| stage) packed into 18 bytes ($C9A0), summed ($C975) and spread into 24 characters of 6 bits ($C8C6),
| shown through $CA88. The record is V_SNAP (see rec_take below).

PW_REC  = 0                             | 30 bytes: the record, as $600D-$602A
PW_P    = 30                            | 18 bytes: packed, as $6061-$6072
PW_A    = 48                            | 24 characters, as $6031-$6048

| Build the password into pw_buf
make_password:
        lea     pw_buf(%pc),%a0
        moveq   #PW_A+24-1,%d0                  | $C8B1: all clear
1:      clr.b   (%a0)+
        dbra    %d0,1b
        lea     pw_buf(%pc),%a0
        lea     V_SNAP(%a5),%a1                 | the record ($0157-$0171), area 2, the stage
        moveq   #26,%d0
5:      move.b  (%a1)+,(%a0)+
        dbra    %d0,5b
        lea     pw_buf(%pc),%a0
        tst.b   V_SKYMODE(%a5)
        beq.s   5f
        moveq   #8,%d0                          | the sky world is area 8, stage 0
        moveq   #0,%d1
        bra.s   61f
5:      move.w  V_STAGE(%a5),%d0                | the NES's area (2 World 1, 3 its fortress, 4 World 2)
        moveq   #3,%d1                          | and stage (0-2; a fortress: 0) from the ST's stage
        and.w   %d0,%d1
        lsr.w   #2,%d0
        add.w   %d0,%d0
        addq.w  #2,%d0
        cmp.w   #3,%d1
        bne.s   6f
        addq.w  #1,%d0
        add.w   V_FNUM(%a5),%d0                 | (World 2's fortress: area 5, World 3's 7)
        add.w   V_FNUM(%a5),%d0
        moveq   #0,%d1
        bra.s   61f
6:      tst.w   V_W3(%a5)                       | (World 3: area 6)
        beq.s   61f
        addq.w  #4,%d0
61:      move.b  %d0,PW_REC+27(%a0)
        move.b  %d1,PW_REC+28(%a0)
        lea     PW_REC(%a0),%a1                 | $C9A0: pack
        lea     PW_P(%a0),%a2
        moveq   #2,%d2
2:      move.b  0(%a1,%d2.w),%d0                | $600D + y
        move.b  %d0,%d1
        and.b   #3,%d1
        lsr.b   #5,%d0
        and.b   #4,%d0
        or.b    %d0,%d1
        move.b  3(%a1,%d2.w),%d0                | $6010 + y
        move.b  %d0,%d3
        lsl.b   #3,%d3
        and.b   #0x18,%d3
        or.b    %d3,%d1
        move.b  %d0,%d3
        add.b   %d3,%d3
        and.b   #0x60,%d3
        or.b    %d3,%d1
        and.b   #0x80,%d0
        or.b    %d0,%d1
        move.b  %d1,0(%a2,%d2.w)
        dbra    %d2,2b
        move.b  6(%a1),3(%a2)                   | $6013
        move.b  7(%a1),4(%a2)                   | $6014
        move.b  8(%a1),5(%a2)                   | $6015
        move.b  12(%a1),6(%a2)                  | $6019
        move.b  15(%a1),%d0                     | $601C << 4 | $601A & 15
        lsl.b   #4,%d0
        move.b  13(%a1),%d1
        and.b   #0x0F,%d1
        or.b    %d1,%d0
        move.b  %d0,7(%a2)
        move.b  14(%a1),8(%a2)                  | $601B
        move.b  V_RNG+1(%a5),%d0                | ($26 + $14) & $0E | $601D & 1
        add.b   FC(%a5),%d0
        and.b   #0x0E,%d0
        move.b  16(%a1),%d1
        and.b   #1,%d1
        or.b    %d1,%d0
        move.b  %d0,9(%a2)
        move.b  17(%a1),10(%a2)                 | $601E
        move.b  18(%a1),11(%a2)                 | $601F
        move.b  19(%a1),12(%a2)                 | $6020
        move.b  20(%a1),%d0                     | $6021 << 4 | $6026 & 15
        lsl.b   #4,%d0
        move.b  25(%a1),%d1
        and.b   #0x0F,%d1
        or.b    %d1,%d0
        move.b  %d0,13(%a2)
        move.b  21(%a1),%d0                     | $6022, $6023, $6024: two bits each
        and.b   #3,%d0
        move.b  22(%a1),%d1
        and.b   #3,%d1
        lsl.b   #2,%d1
        or.b    %d1,%d0
        move.b  23(%a1),%d1
        and.b   #3,%d1
        lsl.b   #4,%d1
        or.b    %d1,%d0
        move.b  %d0,14(%a2)
        move.b  24(%a1),15(%a2)                 | $6025
        move.b  27(%a1),%d0                     | $6028 << 4 | $6029 & 7 | ($602A << 3) & 8
        lsl.b   #4,%d0
        move.b  28(%a1),%d1
        and.b   #7,%d1
        or.b    %d1,%d0
        move.b  29(%a1),%d1
        lsl.b   #3,%d1
        and.b   #8,%d1
        or.b    %d1,%d0
        move.b  %d0,16(%a2)
        moveq   #0,%d0                          | $C975: the sum of 17 bytes
        moveq   #16,%d2
        moveq   #0,%d1
3:      move.b  (%a2)+,%d1
        add.w   %d1,%d0
        dbra    %d2,3b
        move.b  %d0,(%a2)                       | its low byte last
        lsr.w   #8,%d0
        lsl.b   #4,%d0
        or.b    %d0,PW_P+9(%a0)                 | its high byte's low nibble into $606A's top
        lea     PW_P(%a0),%a2                   | $C8C6: 18 bytes into 24 characters
        moveq   #0,%d7                          | byte number
4:      move.b  0(%a2,%d7.w),%d0
        moveq   #6,%d1                          | byte 0 of 3: 6 bits, 2 zeros, 2 bits
        bsr.s   pw_bits
        bsr.s   pw_zeros
        moveq   #2,%d1
        bsr.s   pw_bits
        addq.w  #1,%d7
        cmp.w   #18,%d7
        bcc.s   9f
        move.b  0(%a2,%d7.w),%d0
        moveq   #4,%d1                          | byte 1: 4 bits, 2 zeros, 4 bits
        bsr.s   pw_bits
        bsr.s   pw_zeros
        moveq   #4,%d1
        bsr.s   pw_bits
        addq.w  #1,%d7
        cmp.w   #18,%d7
        bcc.s   9f
        move.b  0(%a2,%d7.w),%d0
        moveq   #2,%d1                          | byte 2: 2 bits, 2 zeros, 6 bits, 2 zeros
        bsr.s   pw_bits
        bsr.s   pw_zeros
        moveq   #6,%d1
        bsr.s   pw_bits
        bsr.s   pw_zeros
        addq.w  #1,%d7
        cmp.w   #18,%d7
        bcs.s   4b
9:      rts

| d1 bits off the bottom of d0, each rotated into the top of the 24 characters ($C900)
pw_bits:
        subq.w  #1,%d1
1:      lsr.b   #1,%d0                          | the bit to X
        bsr.s   pw_ror
        dbra    %d1,1b
        rts
pw_zeros:
        moveq   #1,%d1
1:      andi    #0xEF,%ccr                      | X clear
        bsr.s   pw_ror
        dbra    %d1,1b
        rts
pw_ror:                                         | $C900: ror $6031+23 down to $6031, X in at the top
        lea     pw_buf+PW_A+24(%pc),%a3
        moveq   #23,%d2
1:      move.b  -(%a3),%d4                     | (move and dbra leave X alone)
        roxr.b  #1,%d4
        move.b  %d4,(%a3)
        dbra    %d2,1b
        rts

| The screen: black, "SACRED WORDS" on NES row 13 from column 10, the password on rows 20 and 22 from
| columns 9 and 17, in the game's font. Fire (or Return) goes on.
password_screen:
        bsr     make_password
        bsr     wait_vbl
        move.l  V_WIN(%a5),%a0                  | clear the 200 lines shown
        move.w  #200*LINE/4-1,%d0
1:      clr.l   (%a0)+
        dbra    %d0,1b
        lea     sacred_text(%pc),%a2
        moveq   #13,%d0
        moveq   #10,%d1
        bsr.s   pw_text
        lea     pw_buf+PW_A(%pc),%a4
        moveq   #20,%d0
        moveq   #9,%d1
        bsr.s   pw_group
        moveq   #20,%d0
        moveq   #17,%d1
        bsr.s   pw_group
        moveq   #22,%d0
        moveq   #9,%d1
        bsr.s   pw_group
        moveq   #22,%d0
        moveq   #17,%d1
        bsr.s   pw_group
2:      bsr     wait_vbl                        | wait for fire or Return let go, then pressed
        bsr     pw_key
        bne.s   2b
3:      bsr     wait_vbl
        bsr     pw_key
        beq.s   3b
        rts

| Z clear while fire (stick, Space, Alt) or Return is held
pw_key:
        lea     V_KEYS(%a5),%a0
        move.b  0x39(%a0),%d0                   | Space
        or.b    0x38(%a0),%d0                   | Alt
        or.b    0x1C(%a0),%d0                   | Return
        btst    #7,V_JOY+1(%a5)
        beq.s   1f
        st      %d0
1:      tst.b   %d0
        rts

| six characters of the password from a4 at NES row d0, column d1
pw_group:
        lea     V_CLINE(%a5),%a2
        far     pw_chars,%a3
        moveq   #5,%d2
1:      moveq   #0,%d3
        move.b  (%a4)+,%d3
        move.b  0(%a3,%d3.w),(%a2)+
        dbra    %d2,1b
        st      (%a2)
        lea     V_CLINE(%a5),%a2
        move.l  %a4,-(%sp)                      | (the text routine uses a4: the second group on was read
        bsr.s   pw_text                         | from the screen, and shown as zeros)
        move.l  (%sp)+,%a4
        rts
| text at a2 (ending in $FF) at NES row d0, column d1
pw_text:
        lsl.w   #3,%d0                          | NES line -> ST line in the window
        sub.w   #VIEW_TOP,%d0
        mulu    #LINE,%d0
        move.l  V_WIN(%a5),%a0
        add.l   %d0,%a0
        move.w  %d1,%d0
        lsr.w   #1,%d0
        lsl.w   #3,%d0
        lea     PF(%a0,%d0.w),%a0
        moveq   #0,%d3                          | an odd column starts in the group's right half
        btst    #0,%d1
        beq.s   1f
        moveq   #1,%d3
1:      bra     draw_text_d3

sacred_text:
        .byte   0x28,0x16,0x18,0x27,0x1A,0x19,0x12,0x2C,0x24,0x27,0x19,0x28,0xFF   | (as on the NES screen)
        .even

        .data
pw_buf:         .space  PW_A+24
        .text

| The menu (area 1): START on NES row 12 and CONTINUE on row 14 from column 13, the cursor (sprite tile 9)
| at x 80 beside the one chosen. The NES moves it with SELECT; here up and down do. Fire, Space or Return
| picks: START is a new game from 1-1, CONTINUE goes back to the last stage begun. Q leaves the program.
| Gives d0: 0 START, 1 CONTINUE, -1 leave.
menu:
        bsr     wait_vbl
        move.l  V_WIN(%a5),%a0
        move.w  #200*LINE/4-1,%d0
1:      clr.l   (%a0)+
        dbra    %d0,1b
        move.l  V_SAVEP(%a5),%a0                | (no saved sprites: what the stage's sprites covered
        move.w  #2*SLOTS-1,%d0                  | is not this screen's to put back)
11:     clr.w   (%a0)
        lea     SLOT(%a0),%a0
        dbra    %d0,11b
        lea     start_text(%pc),%a2
        moveq   #12,%d0
        moveq   #13,%d1
        bsr     pw_text
        lea     continue_text(%pc),%a2
        moveq   #14,%d0
        moveq   #13,%d1
        bsr     pw_text
        clr.w   V_MSEL(%a5)
        bsr.s   m_cursor
2:      bsr     wait_vbl                        | let go of everything first
        bsr     pw_key
        bne.s   2b
3:      bsr     wait_vbl
        lea     V_KEYS(%a5),%a0
        tst.b   0x10(%a0)                       | Q
        bne.s   8f
        move.b  0x48(%a0),%d0                   | up or down: the other line
        or.b    0x50(%a0),%d0
        move.w  V_JOY(%a5),%d1
        and.b   #3,%d1
        beq.s   4f
        st      %d0
4:      move.w  V_MPREV(%a5),%d1
        move.b  %d0,V_MPREV+1(%a5)
        tst.b   %d0
        beq.s   5f
        tst.b   %d1
        bne.s   5f
        move.w  V_K(%a5),%d0                    | rub out the cursor, move it
        bsr     restore_sprites
        eor.w   #1,V_MSEL(%a5)
        bsr.s   m_cursor
        snd     1,0x01                          | ($A589: any button pressed)
5:      bsr     pw_key
        beq.s   3b
        snd     1,0x01
        move.w  V_K(%a5),%d0
        bsr     restore_sprites
        move.w  V_MSEL(%a5),%d0
        rts
8:      moveq   #-1,%d0
        rts
m_cursor:
        move.w  V_MSEL(%a5),%d3                 | NES line 96 or 112 (+1 as sprites are drawn)
        lsl.w   #4,%d3
        add.w   #97,%d3
        moveq   #10,%d0
        moveq   #80,%d1
        moveq   #2,%d2
        bra     walker_pic2
start_text:
        .byte   0x28,0x29,0x16,0x27,0x29,0xFF                   | START
continue_text:
        .byte   0x18,0x24,0x23,0x29,0x1E,0x23,0x2A,0x1A,0xFF    | CONTINUE
        .even

| ---- the record ---------------------------------------------------------------------------------
| The NES keeps $013E-$0155 and the containers and health in $0157-$0171 when a stage ends ($EAC1), puts them
| back when Pit dies ($EADA, then health $0F: $C44B) and makes the password from them. Both first clear
| score, skill and $0137-$013D ($EAF3: the god's gift, the torch and the pencil last a stage). V_SNAP is that
| record on the ST: rec_vars says where each byte lives (-1: the treasures and centurions, kept in V_SNAP only).
rec_vars:
        .word   V_WEAP, V_WEAP+1, V_WEAP+2, V_WKIND, V_WKIND+1, V_WKIND+2
        .word   V_TSCORE, V_TSCORE+1, V_TSCORE+2, V_TSKILL, V_TSKILL+1, V_TSKILL+2
        .word   V_HEARTS+1, V_HEARTS, V_DEBT+1, V_DEBT, V_ITEMS+3, V_ITEMS+2, V_ITEMS+1, V_ITEMS
        .word   V_STR+1, -1, -1, -1, -1, V_BARS+1, V_HEALTH+1
rec_clear:                                      | $EAF3
        clr.w   V_SCORE(%a5)
        clr.l   V_SCORE+2(%a5)                  | (score, skill)
        clr.b   V_GOT(%a5)
        clr.w   V_TORCH(%a5)                    | (and the pencil)
        clr.b   V_HAVEMAP(%a5)                  | ($013D: a fortress's map)
        rts
| $EAC1, at a stage's end
rec_take:
        bsr.s   rec_clear
        lea     rec_vars(%pc),%a0
        lea     V_SNAP(%a5),%a1
        moveq   #26,%d1
1:      move.w  (%a0)+,%d0
        bmi.s   2f
        move.b  0(%a5,%d0.w),(%a1)
2:      addq.w  #1,%a1
        dbra    %d1,1b
        rts
| $EADA and $C44B, when Pit has died; also a new game and a password
rec_back:
        bsr.s   rec_clear
        lea     rec_vars(%pc),%a0
        lea     V_SNAP(%a5),%a1
        moveq   #25,%d1
1:      move.w  (%a0)+,%d0
        bmi.s   2f
        move.b  (%a1),0(%a5,%d0.w)
2:      addq.w  #1,%a1
        dbra    %d1,1b
        clr.b   V_HEARTS(%a5)                   | (the high bytes the record keeps 4 bits of)
        move.b  V_SNAP+13(%a5),V_HEARTS(%a5)
        move.w  #0x0F,V_HEALTH(%a5)             | cut back to the cells when the status is drawn
        clr.w   V_STR(%a5)
        move.b  V_SNAP+20(%a5),V_STR+1(%a5)
        clr.w   V_BARS(%a5)
        move.b  V_SNAP+25(%a5),V_BARS+1(%a5)
        rts
| a new game: the record of $F0B9's WRAM (26 zeros, health $0F)
rec_new:
        lea     V_SNAP(%a5),%a0
        moveq   #25,%d0
1:      clr.b   (%a0)+
        dbra    %d0,1b
        move.b  #0x0F,(%a0)
        bra.s   rec_back

| ---- "ENTER SACRED WORDS" -------------------------------------------------------------------------
| CONTINUE on the menu with nothing saved (bank 1 $A171 on; the NMI's $A5A9 each frame): the 64 characters in
| a grid, a blinking cursor on it and one on the place typed next. Right/left step through the grid, down/up a
| row of 12 ($A892, held keys repeat after 48 frames, then every 7: $AA34); A (fire, Space) types the character
| and moves on, B (Backspace) moves back ($A8FE, 24 places round); START (Return) checks the words ($ABC6):
| right, the game goes on from the record ($A109, a 1-1 record as a new game: $A1E7); wrong, "ERROR!TRY AGAIN"
| on a black screen for 128 frames, then the words again as they were. Esc goes back to the menu (the ST's).
| The ST takes areas 2-8 (stages 1-3 of a world, a fortress's or the sky world's start); others are wrong
| here. Gives d0: 0 go on, -1 the menu.
E_ROWS  = 25                                    | NES rows 3-27 in the window
pw_entry:
        lea     V_PWC(%a5),%a0                  | $A171: all at 0 (the cursors, the repeat, the words)
        moveq   #(V_TU-V_PWC)/2-1,%d0
1:      clr.w   (%a0)+
        dbra    %d0,1b
        moveq   #18,%d0                         | the screen's data (pack 18, ENTRY.DAT) unpacked into
        bsr     pack_get_far                    | stage_buf, which the stage fills again: the name table
        far     stage_table,%a1                 | first (the copy typed into), then the tiles and the cursor
        add.l   #stage_buf-stage_table,%a1
        bsr     lz_unpack
e_again:
        bsr     all_black
        bsr     e_draw
        move.l  V_WIN(%a5),%a0
        bsr     set_base
        far     stage_table,%a0
        add.l   #entry_pal-stage_table,%a0
        bsr     set_colours
        move.w  #0x40,V_PWV(%a5)                | (as after a key: the cursors shown at once)
        move.w  #0xFF,V_PWB(%a5)
e_loop:
3:      bsr     wait_vbl
        bsr     e_pad                           | d0 held, d1 pressed
        tst.b   %d1                             | ($A589: any button pressed)
        beq.s   31f
        snd     1,0x01
31:     btst    #31,%d0                         | Esc
        bne     8f
        btst    #4,%d1                          | START: the words checked
        bne     e_check
        bsr     e_repeat                        | $AA34
        bsr     e_move                          | $A892
        bsr     e_type                          | $A8FE
        bsr     e_blink                         | $A9BC
        bra.s   3b
8:      moveq   #-1,%d0
        rts

| the whole picture from stage_buf's copy of the name table, the margins black
e_draw:
        move.l  V_WIN(%a5),%a0
        move.w  #200*LINE/4-1,%d0
1:      clr.l   (%a0)+
        dbra    %d0,1b
        moveq   #0,%d1
2:      moveq   #0,%d2
3:      moveq   #0,%d3
        bsr     e_cell
        addq.w  #1,%d2
        cmp.w   #32,%d2
        bne.s   3b
        addq.w  #1,%d1
        cmp.w   #E_ROWS,%d1
        bne.s   2b
        rts

| the cell at window row d1, column d2 from the copy of the name table; d3 = 1: with a cursor behind it
| (sprite tile $0A, palette 1, shown where the tile has colour 0). Keeps d1-d3.
e_cell:
        far     stage_table,%a0
        add.l   #stage_buf-stage_table,%a0
        move.w  %d1,%d0
        lsl.w   #5,%d0
        add.w   %d2,%d0
        moveq   #0,%d4
        move.b  0(%a0,%d0.w),%d4
| tile d4 of entry_tiles at window row d1, column d2 (d3 as e_cell). Keeps d1-d3.
e_tile:
        lsl.w   #5,%d4
        far     stage_table,%a0
        add.l   #stage_buf-stage_table+o_entry_tiles,%a0
        add.w   %d4,%a0
        far     stage_table,%a2
        add.l   #stage_buf-stage_table+o_entry_cursor,%a2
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
        moveq   #7,%d5
1:      move.b  (%a0)+,%d0                      | the tile's planes
        move.b  (%a0)+,%d4
        move.b  (%a0)+,%d6
        move.b  (%a0)+,%d7
        tst.w   %d3
        beq.s   2f
        swap    %d3                             | where all four are 0, the cursor's pixels
        move.b  %d0,%d3
        or.b    %d4,%d3
        or.b    %d6,%d3
        or.b    %d7,%d3
        not.b   %d3
        move.b  2(%a2),-(%sp)                   | (planes: the high bytes of words 1-4)
        and.b   %d3,(%sp)
        or.b    (%sp)+,%d0
        move.b  4(%a2),-(%sp)
        and.b   %d3,(%sp)
        or.b    (%sp)+,%d4
        move.b  6(%a2),-(%sp)
        and.b   %d3,(%sp)
        or.b    (%sp)+,%d6
        move.b  8(%a2),-(%sp)
        and.b   %d3,(%sp)
        or.b    (%sp)+,%d7
        swap    %d3
        lea     10(%a2),%a2
2:      move.b  %d0,(%a1)
        move.b  %d4,2(%a1)
        move.b  %d6,4(%a1)
        move.b  %d7,6(%a1)
        lea     LINE(%a1),%a1
        dbra    %d5,1b
        rts

| d0: keys held in the NES pad's order (0 right, 1 left, 2 down, 3 up, 4 START, 6 B, 7 A; 31 Esc), d1: those
| pressed since the frame before
e_pad:
        lea     V_KEYS(%a5),%a0
        move.w  V_JOY(%a5),%d2
        moveq   #0,%d0
        tst.b   0x4D(%a0)
        bne.s   1f
        btst    #3,%d2
        beq.s   2f
1:      bset    #0,%d0
2:      tst.b   0x4B(%a0)
        bne.s   1f
        btst    #2,%d2
        beq.s   2f
1:      bset    #1,%d0
2:      tst.b   0x50(%a0)
        bne.s   1f
        btst    #1,%d2
        beq.s   2f
1:      bset    #2,%d0
2:      tst.b   0x48(%a0)
        bne.s   1f
        btst    #0,%d2
        beq.s   2f
1:      bset    #3,%d0
2:      tst.b   0x1C(%a0)                       | Return or Enter: START
        bne.s   1f
        tst.b   0x72(%a0)
        beq.s   2f
1:      bset    #4,%d0
2:      tst.b   0x0E(%a0)                       | Backspace: B
        beq.s   2f
        bset    #6,%d0
2:      tst.b   0x39(%a0)                       | fire, Space or Alt: A
        bne.s   1f
        tst.b   0x38(%a0)
        bne.s   1f
        btst    #7,%d2
        beq.s   2f
1:      bset    #7,%d0
2:      tst.b   0x01(%a0)
        beq.s   2f
        bset    #31,%d0
2:      move.w  V_PWPREV(%a5),%d1
        move.w  %d0,V_PWPREV(%a5)
        not.w   %d1
        and.w   %d0,%d1
        rts

| $AA34: a new press counts at once; the same keys held count again after 48 frames, then every 7
e_repeat:
        tst.b   %d1
        bne.s   5f
        cmp.b   V_PWH+1(%a5),%d0
        bne.s   5f
        move.w  V_PWN(%a5),%d2
        cmp.w   #0x30,%d2
        bcc.s   1f
        addq.w  #1,V_PWN(%a5)
        bra.s   3f
1:      beq.s   4f
        addq.w  #1,%d2
        cmp.w   #0x37,%d2
        bne.s   2f
        moveq   #0x30,%d2
2:      move.w  %d2,V_PWN(%a5)
3:      clr.w   V_PWR(%a5)
        rts
4:      move.w  V_PWH(%a5),V_PWR(%a5)
        addq.w  #1,V_PWN(%a5)
        rts
5:      and.w   #0xFF,%d1
        move.w  %d1,V_PWH(%a5)
        move.w  %d1,V_PWR(%a5)
        clr.w   V_PWN(%a5)
        rts

| $A892: right, left (64 round), down, up (a row of 12, not past the grid); the first of them counts
e_move:
        move.w  V_PWC(%a5),%d2
        move.w  V_PWR(%a5),%d0
        btst    #0,%d0
        beq.s   1f
        addq.w  #1,%d2
        cmp.w   #64,%d2
        bcs.s   5f
        moveq   #0,%d2
        bra.s   5f
1:      btst    #1,%d0
        beq.s   2f
        subq.w  #1,%d2
        bpl.s   5f
        moveq   #63,%d2
        bra.s   5f
2:      btst    #2,%d0
        beq.s   3f
        add.w   #12,%d2
        cmp.w   #64,%d2
        bcs.s   5f
        rts
3:      btst    #3,%d0
        beq.s   9f
        sub.w   #12,%d2
        bcs.s   9f
5:      move.w  V_PWC(%a5),%d0                  | the old place without its cursor
        move.w  %d2,V_PWC(%a5)
        bsr.s   e_gridcell
        moveq   #0,%d3
        bsr     e_cell
        bsr     e_reset                         | ($A9B1)
9:      rts

| the grid's cell of character d0: window row 12 + 2 * (d0 / 12), column 4 + 2 * (d0 mod 12)
e_gridcell:
        and.l   #0xFF,%d0
        divu    #12,%d0
        move.w  %d0,%d1
        add.w   %d1,%d1
        add.w   #15-3,%d1
        swap    %d0
        move.w  %d0,%d2
        add.w   %d2,%d2
        addq.w  #4,%d2
        rts
| the cell of place d0: rows 7 and 9 (12 each), columns 9-14 and 17-22
e_placecell:
        moveq   #7-3,%d1
        cmp.w   #12,%d0
        bcs.s   1f
        moveq   #9-3,%d1
        sub.w   #12,%d0
1:      moveq   #9,%d2
        add.w   %d0,%d2
        cmp.w   #6,%d0
        bcs.s   2f
        addq.w  #2,%d2
2:      rts
e_reset:                                        | $A9B1: the cursors shown again from the next frame
        move.w  #0x40,V_PWV(%a5)
        move.w  #0xFF,V_PWB(%a5)
        rts

| $A8FE: A types the character into the place (its tile into the name table) and moves on; B moves back
e_type:
        move.w  V_PWR(%a5),%d0
        btst    #7,%d0
        beq.s   4f
        move.w  V_PWP(%a5),%d0                  | $A947
        lea     V_PWCH(%a5),%a0
        move.b  V_PWC+1(%a5),0(%a0,%d0.w)
        bsr     e_placecell
        far     stage_table,%a0
        add.l   #stage_buf-stage_table+o_entry_chars,%a0
        move.w  V_PWC(%a5),%d0
        move.b  0(%a0,%d0.w),%d4
        far     stage_table,%a0
        add.l   #stage_buf-stage_table,%a0
        move.w  %d1,%d0
        lsl.w   #5,%d0
        add.w   %d2,%d0
        move.b  %d4,0(%a0,%d0.w)
        moveq   #0,%d3
        bsr     e_cell
        move.w  V_PWP(%a5),%d0                  | $A929
        addq.w  #1,%d0
        cmp.w   #24,%d0
        bcs.s   3f
        moveq   #0,%d0
        bra.s   3f
4:      btst    #6,%d0
        beq.s   9f
        move.w  V_PWP(%a5),%d0                  | $A93B: the old place without its cursor
        bsr     e_placecell
        moveq   #0,%d3
        bsr     e_cell
        move.w  V_PWP(%a5),%d0
        subq.w  #1,%d0
        bpl.s   3f
        moveq   #23,%d0
3:      move.w  %d0,V_PWP(%a5)
        bra     e_reset
9:      rts

| $A9BC: every 8th frame the cursors go off or on (on at once after a key, $A9B1)
e_blink:
        addq.b  #1,V_PWB+1(%a5)
        tst.w   V_PWV(%a5)
        beq.s   1f
        moveq   #7,%d0
        and.b   V_PWB+1(%a5),%d0
        bne.s   9f
        btst    #7,V_PWV+1(%a5)
        beq.s   1f
        move.w  #0x40,V_PWV(%a5)                | off
        moveq   #0,%d3
        bra.s   2f
1:      move.w  #0xC0,V_PWV(%a5)                | on
        moveq   #1,%d3
2:      move.w  V_PWC(%a5),%d0
        bsr     e_gridcell
        bsr     e_cell
        move.w  V_PWP(%a5),%d0
        bsr     e_placecell
        bra     e_cell
9:      rts

| $ABC6: the 24 characters' low six bits, first bit first, make 18 bytes ($ABD0); $ACB7 unpacks them into
| the record and $AC36 checks the sum
e_check:
        lea     pw_buf(%pc),%a0
        moveq   #PW_A-1,%d0
1:      clr.b   (%a0)+
        dbra    %d0,1b
        lea     pw_buf+PW_P(%pc),%a0
        lea     V_PWCH(%a5),%a1
        moveq   #0,%d2                          | the bit's place
        moveq   #23,%d3
2:      move.b  (%a1)+,%d0
        moveq   #5,%d4
3:      lsr.b   #1,%d0
        bcc.s   4f
        move.w  %d2,%d1
        lsr.w   #3,%d1
        move.w  %d2,%d5
        and.w   #7,%d5
        bset    %d5,0(%a0,%d1.w)
4:      addq.w  #1,%d2
        dbra    %d4,3b
        dbra    %d3,2b
        moveq   #0,%d0                          | $AC36: the sum of 17 bytes (the top nibble of the tenth is
        moveq   #0,%d1                          | the sum's)
        moveq   #16,%d2
5:      move.b  (%a0)+,%d1
        cmp.w   #7,%d2
        bne.s   6f
        and.b   #0x0F,%d1
6:      add.w   %d1,%d0
        dbra    %d2,5b
        cmp.b   (%a0),%d0
        bne     e_wrong
        lsr.w   #8,%d0
        and.b   #0x0F,%d0
        move.b  pw_buf+PW_P+9(%pc),%d1
        lsr.b   #4,%d1
        cmp.b   %d1,%d0
        bne     e_wrong
        lea     pw_buf+PW_P(%pc),%a0            | $ACB7
        lea     pw_buf+PW_REC(%pc),%a1
        moveq   #2,%d2
7:      move.b  0(%a0,%d2.w),%d0
        move.b  %d0,%d1                         | weapon_state: bits 0-1 and 7 (from bit 2)
        and.b   #3,%d1
        move.b  %d0,%d3
        lsl.b   #5,%d3
        and.b   #0x80,%d3
        or.b    %d3,%d1
        move.b  %d1,0(%a1,%d2.w)
        move.b  %d0,%d1                         | weapon_kind: bits 3-4 as 0-1, 5-6 as 4-5, 7
        lsr.b   #3,%d1
        and.b   #3,%d1
        move.b  %d0,%d3
        lsr.b   #1,%d3
        and.b   #0x30,%d3
        or.b    %d3,%d1
        and.b   #0x80,%d0
        or.b    %d0,%d1
        move.b  %d1,3(%a1,%d2.w)
        dbra    %d2,7b
        move.b  3(%a0),6(%a1)                   | total_score
        move.b  4(%a0),7(%a1)
        move.b  5(%a0),8(%a1)
        move.b  6(%a0),12(%a1)                  | hearts, low
        move.b  7(%a0),%d0
        move.b  %d0,%d1
        and.b   #0x0F,%d1
        move.b  %d1,13(%a1)                     | hearts, high
        lsr.b   #4,%d0
        move.b  %d0,15(%a1)                     | debt, high
        move.b  8(%a0),14(%a1)                  | debt, low
        moveq   #1,%d0
        and.b   9(%a0),%d0
        move.b  %d0,16(%a1)                     | the card
        move.b  10(%a0),17(%a1)                 | hammers, feathers, bottles
        move.b  11(%a0),18(%a1)
        move.b  12(%a0),19(%a1)
        move.b  13(%a0),%d0
        move.b  %d0,%d1
        lsr.b   #4,%d1
        move.b  %d1,20(%a1)                     | strength
        and.b   #0x0F,%d0
        move.b  %d0,25(%a1)                     | containers
        move.b  14(%a0),%d0                     | treasures, two bits each
        moveq   #2,%d2
        lea     21(%a1),%a2
8:      moveq   #3,%d1
        and.b   %d0,%d1
        move.b  %d1,(%a2)+
        lsr.b   #2,%d0
        dbra    %d2,8b
        move.b  15(%a0),24(%a1)                 | centurions
        move.b  16(%a0),%d0                     | area, stage
        move.b  %d0,%d1
        lsr.b   #4,%d1
        and.w   #7,%d0                          | (areas 2-8 here)
                                                | (d2 = 0: a 1-1 record, a new game, $A1E7)
        clr.w   V_FNUM(%a5)
        clr.w   V_W3(%a5)
        clr.b   V_SKYMODE(%a5)
        cmp.b   #6,%d1                          | World 3: stages 0-2 with V_W3
        bne.s   16f
        move.w  #1,V_W3(%a5)
        moveq   #2,%d1
        moveq   #1,%d2
        cmp.w   #3,%d0
        bcc     e_wrong
        bra.s   13f
16:     cmp.b   #7,%d1                          | World 3's fortress
        bne.s   18f
        move.w  #2,V_FNUM(%a5)
        moveq   #3,%d1
        bra.s   15f
18:     cmp.b   #8,%d1                          | the sky world
        bne.s   17f
        tst.w   %d0
        bne     e_wrong
        move.b  #1,V_SKYMODE(%a5)
        moveq   #7,%d0
        moveq   #1,%d2                          | its record kept ($A1E7 clears only 1-1's)
        bra.s   13f
17:     cmp.b   #5,%d1                          | World 2's fortress
        bne.s   15f
        move.w  #1,V_FNUM(%a5)
        moveq   #3,%d1
15:     cmp.b   #3,%d1
        bne.s   12f
        tst.w   %d0
        bne     e_wrong
        moveq   #3,%d0
        moveq   #1,%d2
        bra.s   13f
12:     cmp.b   #4,%d1                          | World 2: the ST's stages 4-6
        bne.s   14f
        cmp.w   #3,%d0
        bcc     e_wrong
        addq.w  #4,%d0
        moveq   #1,%d2
        bra.s   13f
14:     cmp.b   #2,%d1
        bne     e_wrong
        cmp.w   #3,%d0
        bcc     e_wrong
        move.w  %d0,%d2
13:     move.w  %d0,V_STAGE(%a5)
        lea     V_SNAP(%a5),%a2                 | $A109: the record in, health $0F; $A1E7: 1-1 as a new game
        moveq   #25,%d1
9:      move.b  (%a1)+,(%a2)+
        dbra    %d1,9b
        move.b  #0x0F,(%a2)
        tst.w   %d2
        bne.s   10f
        bsr     rec_new
        bra.s   11f
10:     bsr     rec_back
11:     bsr     game_clear
        moveq   #0,%d0
        rts

| $AC71: "ERROR!TRY AGAIN" on row 16 from column 8 of a black screen for 128 frames, then the words again
e_wrong:
        snd     4,0x08                          | $A1AB
        move.l  V_WIN(%a5),%a0
        move.w  #200*LINE/4-1,%d0
1:      clr.l   (%a0)+
        dbra    %d0,1b
        moveq   #16-3,%d1
        moveq   #8,%d2
        moveq   #0,%d3
        moveq   #0,%d7
2:      far     stage_table,%a0
        add.l   #stage_buf-stage_table+o_entry_error,%a0
        moveq   #0,%d4
        move.b  0(%a0,%d7.w),%d4
        move.w  %d7,-(%sp)
        bsr     e_tile
        move.w  (%sp)+,%d7
        addq.w  #1,%d2
        addq.w  #1,%d7
        cmp.w   #15,%d7
        bne.s   2b
        move.w  #127,%d7
3:      bsr     wait_vbl
        dbra    %d7,3b
        bsr     e_draw
        bsr     e_reset
        bra     e_loop
