| Test build only (make test): the pad comes from a script, and each frame's Pit x, y, camera and pose
| go to C:\PITLOG.BIN when the script ends. tools/pit_test.py compares it with the NES.
T_PTR   = 0
T_LEFT  = 4
T_BUT   = 6
T_FRAME = 8
T_PREV  = 10
T_RNGFC = 12

test_pad:
        lea     V_TV(%a5),%a4
        tst.w   T_LEFT(%a4)
        bne.s   1f
        move.l  T_PTR(%a4),%a0
        move.w  (%a0)+,%d0
        beq.s   9f
        move.w  %d0,T_LEFT(%a4)
        move.w  (%a0)+,T_BUT(%a4)
        move.l  %a0,T_PTR(%a4)
1:      subq.w  #1,T_LEFT(%a4)
        move.w  T_PREV(%a4),%d1
        move.w  T_BUT(%a4),%d0
        move.w  %d0,T_PREV(%a4)
        move.w  %d0,V_HELD(%a5)
        not.w   %d1
        and.w   %d0,%d1
        move.w  %d1,V_NEW(%a5)
        rts
9:      clr.w   V_HELD(%a5)
        clr.w   V_NEW(%a5)
        rts

| the NES's random byte $26 each frame (test_rng in test_input.s)
test_random:
        lea     V_TV(%a5),%a4
        move.w  T_FRAME(%a4),%d0
        cmp.w   T_RNGFC(%a4),%d0
        beq.s   1f
        move.w  %d0,T_RNGFC(%a4)
        cmp.w   #TEST_FRAMES,%d0
        bcc.s   2f
        lea     stage_table(%pc),%a0             | (far)
        add.l   #test_rng-stage_table,%a0
        move.b  0(%a0,%d0.w),V_RNG+1(%a5)
        bra.s   2f
1:      move.b  V_RNG+1(%a5),%d0
        move.b  %d0,%d1
        lsr.b   #2,%d0
        lsl.b   #7,%d1
        or.b    %d1,%d0
        add.b   #0x23,%d0
        move.b  %d0,V_RNG+1(%a5)
2:      move.w  T_FRAME(%a4),%d0
        cmp.w   #TEST_FRAMES,%d0
        bcc.s   3f
        lea     stage_table(%pc),%a0             | (far)
        add.l   #test_ef-stage_table,%a0
        move.b  0(%a0,%d0.w),V_EF(%a5)
3:      moveq   #0,%d0
        move.b  V_RNG+1(%a5),%d0
        rts

.ifdef TEST_SKY_ENEMIES
test_sky_random:
        lea     V_TV(%a5),%a4
        move.w  T_FRAME(%a4),%d0
        cmp.w   #TEST_FRAMES,%d0
        bcc.s   1f
        lea     stage_table(%pc),%a0
        add.l   #test_ray_rng-stage_table,%a0
        move.b  0(%a0,%d0.w),V_RNG+1(%a5)
1:      moveq   #0,%d0
        move.b  V_RNG+1(%a5),%d0
        rts
.endif

test_frame_counter:
        lea     V_TV(%a5),%a4
        move.w  T_FRAME(%a4),%d0
        cmp.w   #TEST_FRAMES,%d0
        bcc.s   9f
        lsl.w   #1,%d0
        lea     stage_table(%pc),%a0
        add.l   #test_fc-stage_table,%a0
        move.w  0(%a0,%d0.w),V_FC(%a5)
9:      rts

.ifdef TEST_SKY_ENEMIES
REC     = 178
.else
REC     = 112                           | bytes logged a frame
.endif

| the NES's enemies, counter, health, hurt counter and hearts at the start (from tools/pit_test.py)
test_init:
.ifdef PROF8
        fcall   prof8_start
.endif
.ifndef NOSND
.ifdef START_SKY
        clr.l   V_SREQ(%a5)
        clr.w   V_SREQ+4(%a5)
        move.b  #0x08,V_SREQ+5(%a5)
.ifdef TEST_SKY_LATER
        bsr     snd_frame
.endif
.else
        move.b  #0x01,V_SREQ+5(%a5)             | music plays, as in the game (the stage's, the fortress's),
        cmp.w   #3,V_STAGE(%a5)                 | so that the frames' times are the game's
        bne.s   0f
        move.b  #0x40,V_SREQ+5(%a5)
0:      bsr     snd_frame
.endif
.endif
        lea     stage_table(%pc),%a0             | (far)
        add.l   #test_start-stage_table,%a0
        lea     V_EN(%a5),%a1
        moveq   #31,%d0
1:      move.b  (%a0)+,(%a1)+
        dbra    %d0,1b
        move.b  (%a0)+,V_TYPECNT+1(%a5)
        move.b  (%a0)+,V_HEALTH+1(%a5)
        move.b  (%a0)+,V_INV+1(%a5)
        move.b  (%a0)+,V_HEARTS+1(%a5)
        lea     V_FLK(%a5),%a1                  | the flock
        moveq   #31,%d0
2:      move.b  (%a0)+,(%a1)+
        dbra    %d0,2b
        move.b  (%a0)+,V_FC(%a5)                | the frame counter's high byte ($15)
        lea     V_G2(%a5),%a1                   | the second group
        moveq   #63,%d0
3:      move.b  (%a0)+,(%a1)+
        dbra    %d0,3b
        move.b  (%a0)+,V_SHOT(%a5)              | the shot
        move.b  (%a0)+,V_SHOT+1(%a5)
        move.b  (%a0)+,V_SHOT+2(%a5)
        move.b  (%a0)+,V_SHOT+3(%a5)
        lea     V_SCORE(%a5),%a1                | score and skill
        moveq   #5,%d0
4:      move.b  (%a0)+,(%a1)+
        dbra    %d0,4b
        move.b  (%a0)+,V_ITEMS+3(%a5)           | items: card $014E, hammers, feathers, bottles $0151
        move.b  (%a0)+,V_ITEMS+2(%a5)
        move.b  (%a0)+,V_ITEMS+1(%a5)
        move.b  (%a0)+,V_ITEMS(%a5)
        lea     V_WEAP(%a5),%a1                 | weapons ($013E), their list ($0141), strength, containers
        move.b  (%a0)+,(%a1)+
        move.b  (%a0)+,(%a1)+
        move.b  (%a0)+,(%a1)+
        lea     V_WKIND(%a5),%a1
        move.b  (%a0)+,(%a1)+
        move.b  (%a0)+,(%a1)+
        move.b  (%a0)+,(%a1)+
        move.b  (%a0)+,V_WON(%a5)
        move.b  (%a0)+,V_STR+1(%a5)
        move.b  (%a0)+,V_BARS+1(%a5)
        move.b  (%a0)+,V_JAR(%a5)               | the fortress: the snakes' jar ($04E0, $04E1)
        move.b  (%a0)+,V_JAR+1(%a5)
        move.b  (%a0)+,V_EGG+1(%a5)             | Pit an eggplant ($6F)
        move.b  (%a0)+,V_HAM+1(%a5)             | the hammer in hand ($3C), the centurions, the map had,
        move.b  (%a0)+,V_CENT+1(%a5)            | $0724, the boss's health
        move.b  (%a0)+,V_HAVEMAP(%a5)
        move.b  (%a0)+,V_FPT+1(%a5)
        move.b  (%a0)+,V_BOSSHP+1(%a5)
        move.b  (%a0)+,V_TXS+1(%a5)             | the chambers' text ($04E2-$04E6, $0105)
        move.b  (%a0)+,V_TXC+1(%a5)
        move.b  (%a0)+,V_TXI+1(%a5)
        move.b  (%a0)+,V_TXN+1(%a5)
        move.b  (%a0)+,V_TXM+1(%a5)
        move.b  (%a0)+,V_TXA(%a5)
        move.b  (%a0)+,V_TXA+1(%a5)
        moveq   #0,%d0                          | the fortress's shop: its kind ($04EB) and state ($3A)
        move.b  (%a0)+,%d0
        moveq   #15,%d1
        and.b   (%a0)+,%d1
        cmp.w   #3,V_STAGE(%a5)
        bne.s   41f
        cmp.w   #0x16,V_FLAY(%a5)
        bne.s   41f
        cmp.b   #6,%d1
        seq     %d1
        and.w   #1,%d1
        move.w  %d1,V_FSH(%a5)
        move.l  %a0,-(%sp)
        bsr     shop_kind
        move.l  (%sp)+,%a0
41:
        lea     V_ITEM(%a5),%a1                 | the stage's item ($0750-$0753), its table's index ($A1),
        move.b  (%a0)+,(%a1)+                   | the harp's timer ($3E)
        move.b  (%a0)+,(%a1)+
        move.b  (%a0)+,(%a1)+
        move.b  (%a0)+,(%a1)+
        move.b  (%a0)+,V_ITEMI+1(%a5)
        move.b  (%a0)+,V_HAMT+1(%a5)
        move.b  (%a0)+,V_TYPECNT2+1(%a5)        | the second group's type counter ($41)
        lea     V_H2(%a5),%a1                   | World 2's boss's head ($0750-$075F)
        moveq   #15,%d0
7:      move.b  (%a0)+,(%a1)+
        dbra    %d0,7b
        move.b  (%a0)+,V_EF(%a5)                | the sound code's random bits ($EF, $F0)
        move.b  (%a0)+,V_EF+1(%a5)
        move.b  (%a0)+,V_SKYKILL(%a5)
.ifdef START_SKY
        move.b  (%a0)+,V_SKYSTATE(%a5)
        move.b  (%a0)+,V_SKYHP(%a5)
        move.b  (%a0)+,V_SKYHP+1(%a5)
        move.b  (%a0)+,V_SKYEND(%a5)
        move.b  (%a0)+,V_SKYTOP(%a5)
        move.b  (%a0)+,V_SKYBOT(%a5)
        lea     V_G2(%a5),%a0
        lea     V_SKYOBJ(%a5),%a1
        moveq   #63,%d0
1:      move.b  (%a0)+,(%a1)+
        dbra    %d0,1b
        lea     V_FLK(%a5),%a0
        moveq   #31,%d0
1:      move.b  (%a0)+,(%a1)+
        dbra    %d0,1b
        lea     V_EN(%a5),%a0
        moveq   #31,%d0
1:      move.b  (%a0)+,(%a1)+
        dbra    %d0,1b
        move.b  #1,V_SKYREADY(%a5)
.endif
        cmp.w   #3,V_STAGE(%a5)                 | the fortress: $0760-$07DF are its eight slots
        bne.s   6f
        lea     V_LAIR(%a5),%a1
        lea     V_G2(%a5),%a0
        moveq   #63,%d0
5:      move.b  (%a0),(%a1)+
        clr.b   (%a0)+
        dbra    %d0,5b
        lea     V_FLK(%a5),%a0
        moveq   #31,%d0
5:      move.b  (%a0),(%a1)+
        clr.b   (%a0)+
        dbra    %d0,5b
        lea     V_EN(%a5),%a0
        moveq   #31,%d0
5:      move.b  (%a0),(%a1)+
        clr.b   (%a0)+
        dbra    %d0,5b
6:
        lea     V_TV(%a5),%a4
        lea     stage_table(%pc),%a0             | (far)
        add.l   #test_input-stage_table,%a0
        move.l  %a0,T_PTR(%a4)
        clr.w   T_LEFT(%a4)
        clr.w   T_FRAME(%a4)
        clr.w   T_PREV(%a4)
        move.w  #-1,T_RNGFC(%a4)
        rts

| Z clear when the script has ended
test_log:
        lea     V_TV(%a5),%a4
        move.l  V_TESTP(%a5),%a0
        move.w  T_FRAME(%a4),%d0
        cmp.w   #TEST_FRAMES,%d0
        bcc     9f
        mulu    #REC,%d0
        add.l   %d0,%a0
        move.w  V_PX(%a5),(%a0)+
        move.w  V_PY(%a5),(%a0)+
        move.w  V_CAM(%a5),(%a0)+
        tst.w   V_W2(%a5)                       | (a sideways stage: its camera)
        beq.s   0f
        move.w  V_CX(%a5),-2(%a0)
0:      move.w  V_VBL(%a5),(%a0)+               | frames that took too long
        move.l  V_ARR(%a5),(%a0)+               | the arrows: y, flags, range, x
        move.l  V_ARR+4(%a5),(%a0)+
        lea     V_EN(%a5),%a1                   | the walkers: y, flags, target, x
        moveq   #8,%d2
        cmp.w   #3,V_STAGE(%a5)                 | (the fortress: its slots 4-7)
        bne.s   1f
        lea     V_LAIR+64(%a5),%a1
        moveq   #16,%d2
1:      moveq   #3,%d1
11:     move.l  (%a1),(%a0)+
        add.w   %d2,%a1
        dbra    %d1,11b
        move.b  V_HEALTH+1(%a5),(%a0)+
        move.b  V_INV+1(%a5),(%a0)+
        move.w  V_HEARTS(%a5),(%a0)+
        lea     V_FLK(%a5),%a1                  | the flock: y, flags, target, x
        cmp.w   #3,V_STAGE(%a5)                 | (the fortress: the second fireball, the boss, his burst)
        bne     21f
        cmp.w   #1,V_FNUM(%a5)
        bne.s   20f
        cmp.w   #0xF0,V_FKIND(%a5)
        bcs.s   20f
        lea     V_H2(%a5),%a1                   | (World 2's boss: his head, three pieces, rounds, health)
        move.b  (%a1),(%a0)+
        move.b  1(%a1),(%a0)+
        move.b  3(%a1),(%a0)+
        move.b  7(%a1),(%a0)+
        move.b  14(%a1),(%a0)+
        move.b  15(%a1),(%a0)+
        move.b  6(%a1),(%a0)+
        move.b  12(%a1),(%a0)+
        moveq   #7,%d1
        and.b   1(%a1),%d1
        cmp.b   #1,%d1
        bne.s   23f
        move.b  V_LAIR+0x49(%a5),(%a0)+
        move.b  V_LAIR+0x4A(%a5),(%a0)+
        move.b  V_LAIR+0x59(%a5),(%a0)+
        move.b  V_LAIR+0x5A(%a5),(%a0)+
        move.b  V_LAIR+0x69(%a5),(%a0)+
        move.b  V_LAIR+0x6A(%a5),(%a0)+
        bra.s   24f
23:     clr.l   (%a0)+
        clr.w   (%a0)+
24:     move.b  V_BDP+1(%a5),(%a0)+
        move.b  V_BOSSHP+1(%a5),(%a0)+
        bra.s   22f
20:     move.l  V_LAIR+0x48(%a5),(%a0)+
        move.l  V_LAIR+0x58(%a5),(%a0)+
        move.l  V_LAIR+0x5C(%a5),(%a0)+
        move.b  V_BDP+1(%a5),(%a0)+
        move.b  V_BOSSHP+1(%a5),(%a0)+
        move.b  V_BDR(%a5),(%a0)+
        move.b  V_BDM(%a5),(%a0)+
        bra.s   22f
21:     moveq   #3,%d1
2:      move.l  (%a1),(%a0)+
        addq.w  #8,%a1
        dbra    %d1,2b
22:
        lea     V_G2(%a5),%a1                   | the second group: y, flags, target, x
        cmp.w   #3,V_STAGE(%a5)                 | (the fortress: its slots 0-3)
        bne.s   31f
        lea     V_LAIR(%a5),%a1
31:
.ifdef TEST_SKY_ENEMIES
        moveq   #63,%d1
3:      move.b  (%a1)+,(%a0)+
        dbra    %d1,3b
.else
        moveq   #3,%d1
3:      move.l  (%a1),(%a0)+
        lea     16(%a1),%a1
        dbra    %d1,3b
.endif
        lea     V_SCORE(%a5),%a1                | score and skill
        moveq   #5,%d1
4:      move.b  (%a1)+,(%a0)+
        dbra    %d1,4b
        cmp.w   #3,V_STAGE(%a5)                 | (the boss's room: the centurions' arrows, $0740-$074B)
        bne.s   41f
        cmp.w   #0xF0,V_FKIND(%a5)
        bcs.s   41f
        move.l  V_CARR(%a5),(%a0)+
        move.l  V_CARR+4(%a5),(%a0)+
        move.l  V_CARR+8(%a5),(%a0)+
        move.l  #0xF8000000,(%a0)+
        bra.s   42f
41:     move.l  V_FLM(%a5),(%a0)+               | the fire arrows' flames
        move.l  V_FLM+4(%a5),(%a0)+
        move.l  V_CRY(%a5),(%a0)+               | the crystals
        move.l  V_CRY+4(%a5),(%a0)+
42:     move.l  V_SREQ(%a5),(%a0)+              | what the frame asked of the sound engine ($0380-$0385)
        move.w  V_SREQ+4(%a5),(%a0)+
        move.l  V_ITEM(%a5),(%a0)+              | the stage's item, the hammers, the harp's timer
        move.b  V_ITEMS+2(%a5),(%a0)+
        move.b  V_HAMT+1(%a5),(%a0)+
        clr.w   (%a0)+
        move.l  V_SHOT(%a5),(%a0)+
        move.b  V_SKYSTATE(%a5),(%a0)+
        move.b  V_SKYHP(%a5),(%a0)+
        move.b  V_SKYHP+1(%a5),(%a0)+
        move.b  V_SKYEND(%a5),(%a0)+
.ifdef TEST_SKY_ENEMIES
        move.l  V_SKYBOSS(%a5),(%a0)+
        move.l  V_SKYBOSS+4(%a5),(%a0)+
        move.w  V_ST(%a5),(%a0)+
        move.w  V_XS(%a5),(%a0)+
        move.w  V_AW(%a5),(%a0)+
        move.w  V_INV(%a5),(%a0)+
        move.w  V_HEALTH(%a5),(%a0)+
.endif
        addq.w  #1,T_FRAME(%a4)
.ifndef NOSND
        movem.l %d1-%d7/%a0-%a4/%a6,-(%sp)      | and the engine's frame (the game runs it from the VBL);
        bsr     snd_frame                       | NOSND=1 leaves it out, to see what it costs
        movem.l (%sp)+,%d1-%d7/%a0-%a4/%a6
.else
        clr.l   V_SREQ(%a5)
        clr.w   V_SREQ+4(%a5)
.endif
        moveq   #0,%d0
        rts
9:      moveq   #1,%d0
        rts

test_write:
        clr.w   -(%sp)
        pea     test_name(%pc)
        move.w  #0x3C,-(%sp)                    | Fcreate
        trap    #1
        addq.l  #8,%sp
        move.w  %d0,%d7
        bmi.s   9f
        move.l  V_TESTP(%a5),-(%sp)
        lea     V_TV(%a5),%a4
        move.w  T_FRAME(%a4),%d0
        ext.l   %d0
        mulu    #REC,%d0
        move.l  %d0,-(%sp)
        move.w  %d7,-(%sp)
        move.w  #0x40,-(%sp)                    | Fwrite
        trap    #1
        lea     12(%sp),%sp
        move.w  %d7,-(%sp)
        move.w  #0x3E,-(%sp)                    | Fclose
        trap    #1
        addq.l  #4,%sp
9:
.ifdef PROF8
        fcall   prof8_write
.endif
.ifdef PROF4
        clr.w   -(%sp)                          | profiling: the beam line after the logic and after the
        pea     prof_name(%pc)                  | drawing, and the VBLs gone by then, 4 bytes a frame
        move.w  #0x3C,-(%sp)
        trap    #1
        addq.l  #8,%sp
        move.w  %d0,%d7
        pea     prof_buf(%pc)
        move.l  #6*TEST_FRAMES,-(%sp)
        move.w  %d7,-(%sp)
        move.w  #0x40,-(%sp)
        trap    #1
        lea     12(%sp),%sp
        move.w  %d7,-(%sp)
        move.w  #0x3E,-(%sp)
        trap    #1
        addq.l  #4,%sp
.endif
        rts
.ifdef PROF4
prof_name:
        .asciz  "C:\\PROF.BIN"
        .even
prof_mark:                                      | d1 = 0 at the start, 2 after the logic, 4 after the drawing
        lea     V_TV(%a5),%a4
        move.w  T_FRAME(%a4),%d0
        cmp.w   #TEST_FRAMES,%d0
        bcc.s   9f
        mulu    #6,%d0
        add.w   %d1,%d0
        lea     prof_buf(%pc),%a4
        add.w   %d0,%a4
        move.w  V_VBL(%a5),%d0
        sub.w   V_LASTVBL(%a5),%d0
        move.b  %d0,1(%a4)

        bsr     beam_line
        move.b  %d0,(%a4)
9:      rts
        .data
prof_buf:       .space  6*TEST_FRAMES
        .text
.endif
.ifdef PROF8
        .section .text.late,"ax"
| PROF=8: per frame 18 bytes: for marks 0-8 (pmark) the VBL counter's low byte and MFP timer A's count
| (counting down from 256, 651 cycles a count), written to C:\\PROF.BIN at the end
prof8:  movem.l %d0/%a0/%a4,-(%sp)
        lea     V_TV(%a5),%a4
        move.w  T_FRAME(%a4),%d0
        cmp.w   #TEST_FRAMES,%d0
        bcc.s   9f
        mulu    #42,%d0
        add.w   16(%sp),%d0
        add.w   16(%sp),%d0
        far     prof_buf,%a4
        add.w   %d0,%a4
        move.b  V_VBL+1(%a5),(%a4)+
        move.b  0xfffffa1f.w,(%a4)
        cmp.w   #8,16(%sp)                      | mark 8: the counts (sprites drawn, their lines, lines put back)
        bne.s   9f
        lea     18-17(%a4),%a4
        move.w  prof8_n(%pc),(%a4)+
        move.w  prof8_l(%pc),(%a4)+
        move.w  prof8_r(%pc),(%a4)+
        move.w  prof8_d(%pc),(%a4)+
        lea     prof8_acc(%pc),%a0
        moveq   #7,%d0
0:      move.w  (%a0),(%a4)+
        clr.w   (%a0)+
        dbra    %d0,0b
        lea     prof8_n(%pc),%a4
        clr.l   (%a4)+
        clr.l   (%a4)
9:      movem.l (%sp)+,%d0/%a0/%a4
        rts
prof8_n: .word  0
prof8_l: .word  0
prof8_r: .word  0
prof8_d: .word  0
prof8_acc: .space 16
prof8_write:                                    | (the profile into C:\PROF.BIN, at the end)
        clr.w   -(%sp)
        far     prof_name8,%a0
        move.l  %a0,-(%sp)
        move.w  #0x3C,-(%sp)
        trap    #1
        addq.l  #8,%sp
        move.w  %d0,%d7
        far     prof_buf,%a0
        move.l  %a0,-(%sp)
        move.l  #42*TEST_FRAMES,-(%sp)
        move.w  %d7,-(%sp)
        move.w  #0x40,-(%sp)
        trap    #1
        lea     12(%sp),%sp
        move.w  %d7,-(%sp)
        move.w  #0x3E,-(%sp)
        trap    #1
        addq.l  #4,%sp
        rts
prof8_trap:                                     | (trap 9: the mark's number above the SR and PC)
        move.w  6(%sp),-(%sp)
        bsr     prof8
        addq.l  #2,%sp
        rte
prof8_start:
        lea     prof8_trap(%pc),%a0
        move.l  %a0,0xa4.w
        clr.b   0xfffffa19.w
        clr.b   0xfffffa1f.w
        move.b  #7,0xfffffa19.w
        rts
        .section .stack.prof,"aw"
prof_buf:       .space  42*TEST_FRAMES
        .section .text.late,"ax"
prof_name8:
        .asciz  "C:\\PROF.BIN"
        .even
        .text
.endif
test_name:
        .asciz  "C:\\PITLOG.BIN"
        .even


