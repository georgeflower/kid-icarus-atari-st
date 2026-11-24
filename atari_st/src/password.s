| Pit's death: the "SACRED WORDS" screen with the password (fixed bank $C8A1), then the stage again.
| The password is the CONTINUE record ($600D-$602A: the 27 bytes kept at each stage's start, area,
| stage) packed into 18 bytes ($C9A0), summed ($C975) and spread into 24 characters of 6 bits ($C8C6),
| shown through $CA88. The ST keeps no items yet, so the record is the NES's for a game without any:
| 26 zeros, health $0F, area 2, the stage, 0.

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
        move.b  V_BARS+1(%a5),PW_REC+25(%a0)    | the record: containers ($0170), health ($0171)
        move.b  #0x0F,PW_REC+26(%a0)
        move.b  #2,PW_REC+27(%a0)
        move.b  V_STAGE+1(%a5),PW_REC+28(%a0)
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
        lea     pw_line(%pc),%a2
        lea     pw_chars(%pc),%a3
        moveq   #5,%d2
1:      moveq   #0,%d3
        move.b  (%a4)+,%d3
        move.b  0(%a3,%d3.w),(%a2)+
        dbra    %d2,1b
        st      (%a2)
        lea     pw_line(%pc),%a2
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
pw_line:        .space  8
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
5:      bsr     pw_key
        beq.s   3b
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
