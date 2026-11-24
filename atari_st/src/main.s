| Kid Icarus for the Atari ST - start-up check.
| Goes to supervisor mode, saves the video state, switches the shifter to 60 Hz (the NTSC game's speed),
| shows 16 colour bars, waits for a key, puts everything back and returns to TOS.
| The code is position-independent (PC-relative), so the PRG needs no relocation table.

        .section .text.boot,"ax"
        .globl  _start
_start:
        bra     start

        .data
old_ssp:        .long 0
old_sync:       .byte 0
        .even
old_pal:        .space 32
        .section .stack,"aw"
        .space  4096

        .text
| game_start: offset 0 of .text, which tools/check_reach.py measures branch distances from.
        .globl  game_start
game_start:
start:
        clr.l   -(%sp)
        move.w  #0x20,-(%sp)                    | Super
        trap    #1
        addq.l  #6,%sp
        lea     old_ssp(%pc),%a0
        move.l  %d0,(%a0)

        lea     old_pal(%pc),%a0                | save the palette and the sync mode
        lea     0xffff8240.w,%a1
        moveq   #15,%d0
1:      move.w  (%a1)+,(%a0)+
        dbra    %d0,1b
        lea     old_sync(%pc),%a0
        move.b  0xffff820a.w,(%a0)

        move.w  #37,-(%sp)                      | Vsync: change modes at the start of a frame
        trap    #14
        addq.l  #2,%sp
        bclr    #1,0xffff820a.w                 | bit 1 clear = 60 Hz

        lea     bar_pal(%pc),%a1
        lea     0xffff8240.w,%a2
        moveq   #15,%d0
2:      move.w  (%a1)+,(%a2)+
        dbra    %d0,2b

        move.w  #3,-(%sp)                       | Logbase
        trap    #14
        addq.l  #2,%sp
        move.l  %d0,%a0
        move.w  #199,%d7                        | 200 lines of 20 16-pixel groups, colour = group & 15
3:      moveq   #0,%d6
4:      move.w  %d6,%d0
        moveq   #3,%d5
5:      lsr.w   #1,%d0
        scs     %d1
        ext.w   %d1
        move.w  %d1,(%a0)+
        dbra    %d5,5b
        addq.w  #1,%d6
        cmp.w   #20,%d6
        blt.s   4b
        dbra    %d7,3b

        move.w  #7,-(%sp)                       | Crawcin: wait for a key
        trap    #1
        addq.l  #2,%sp

        move.w  #37,-(%sp)
        trap    #14
        addq.l  #2,%sp
        move.b  old_sync(%pc),0xffff820a.w
        lea     old_pal(%pc),%a0
        lea     0xffff8240.w,%a1
        moveq   #15,%d0
6:      move.w  (%a0)+,(%a1)+
        dbra    %d0,6b

        move.l  old_ssp(%pc),-(%sp)
        move.w  #0x20,-(%sp)
        trap    #1
        addq.l  #6,%sp
        clr.w   -(%sp)                          | Pterm0
        trap    #1

bar_pal:
        .word   0x000,0x700,0x070,0x007,0x770,0x707,0x077,0x777
        .word   0x300,0x030,0x003,0x330,0x303,0x033,0x333,0x555

| The read-only tables are reached through a6 = table_anchor (the `ltab` macro, as in the Zelda port);
| tools/check_reach.py checks every ltab symbol after the link.
        .section .rodata
        .globl  table_anchor
table_anchor:
        .long   0
