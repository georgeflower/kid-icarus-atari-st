| The NES's sound engine (bank 4: $A000 its start, $A003 once a frame) for the YM2149.
|
| The game asks for sounds as the NES does: bits in the request bytes V_SREQ ($0380 noise effects, $0381
| the first pulse channel's, $0383 the triangle's, $0384 effects on both pulse channels and four tunes,
| $0385 the songs). snd_frame runs from the VBL: the engine (from the disassembly: its tables, songs and
| drums are the ROM's own, read by their NES addresses from snd_a100 and snd_data), which writes the NES's
| sound registers through apu_w; a small model of that chip (envelopes, length counters, sweeps, the
| triangle's linear counter: clocked as the engine's $4017 writes make them, tools/sound_model.py is its
| description); and the YM's registers from what each channel plays: A and B the pulse channels, C the
| triangle as a square, with the noise mixed in.
|
| The engine's RAM $0300-$036F is V_S300 (a4 points at it: $0340,x is 0x40(%a4,%d6.w)), $0388-$038D V_SCON.
| a3 = snd_data - $AAFA and a2 = snd_a100 - $A100, so a NES address in a long register indexes them.

| ---- the NES's registers -----------------------------------------------------------------------------
| V_APU: the pulse channels at 0 and 12: 0 the volume register, 1 the sweep register, 2 the period (.w),
| 4 the length counter, 5 the envelope's start flag, 6 its divider, 7 its level, 8 the sweep's divider,
| 9 its reload flag; the triangle at 24: 0 its register, 1 the linear counter, 2 the period, 4 the length,
| 5 the reload flag; the noise at 32: 0 the volume register, 1 the mode and period, 4-7 as a pulse channel.

| register d0.w (0-15: $4000-$400F) = d1.b. Keeps d4-d7 and a1-a5.
apu_w:
.ifdef SNDTEST
        move.l  V_TESTP(%a5),%a0
        move.b  %d0,(%a0)+
        move.b  %d1,(%a0)+
        move.l  %a0,V_TESTP(%a5)
.endif
        lea     V_APU(%a5),%a0
        cmp.w   #8,%d0
        bcc.s   aw_tn
        btst    #2,%d0
        beq.s   1f
        lea     12(%a0),%a0
1:      and.w   #3,%d0
        beq.s   aw_r0
        subq.w  #1,%d0
        beq.s   aw_sw
        subq.w  #1,%d0
        beq.s   aw_lo
aw_hi:  move.b  %d1,%d2                         | the period's top bits, the length; the envelope starts
        and.b   #7,%d2
        move.b  %d2,2(%a0)
aw_len: st      5(%a0)
        lsr.b   #3,%d1
        and.w   #0x1F,%d1
        move.b  apu_len(%pc,%d1.w),4(%a0)
        rts
aw_sw:  move.b  %d1,1(%a0)
        st      9(%a0)
        rts
aw_lo:  move.b  %d1,3(%a0)
        rts
aw_tn:  lea     24(%a0),%a0                     | the triangle: $4008, $400A, $400B
        subq.w  #8,%d0
        beq.s   aw_r0
        subq.w  #2,%d0
        beq.s   aw_lo
        subq.w  #1,%d0
        beq.s   aw_hi
        addq.w  #8,%a0                          | the noise: $400C, $400E, $400F
        subq.w  #1,%d0
        beq.s   aw_r0
        subq.w  #2,%d0
        beq.s   1f
        subq.w  #1,%d0
        beq.s   aw_len
        rts                                     | ($4009, $400D: nothing)
1:      move.b  %d1,1(%a0)
        rts
aw_r0:  move.b  %d1,(%a0)
        rts
apu_len:
        .byte   10,254,20,2,40,4,80,6,160,8,60,10,14,12,26,14
        .byte   12,16,24,18,48,20,96,22,192,24,72,26,16,28,32,30

| The chip's clocks. The engine sets $4017 to $C0 as it starts, so a frame is: a quarter and a half frame,
| the engine's writes, two quarter frames, a half frame and a quarter frame: between one frame's writes
| and the next's, four quarter frames (the envelopes, the triangle's linear counter) and two half frames
| (the lengths, the sweeps), and neither group looks at the other. apu_c does all six after the engine's
| writes, so the YM is set from the chip as it stands when the next frame's writes come.
| An envelope's divider and level are kept only while they are heard or about to be (the decay in use, or
| a start pending); under a fixed level they stand still, where a real one runs on unseen. No sound of the
| game uses a level it has not kept (tools/sound_model.py counts such uses, tools/sound_test.py fails on one).
        .macro  envq off                        | the envelope of the channel at off(a0): four clocks
        move.b  \off(%a0),%d0
        tst.b   \off+5(%a0)
        bne.s   1f
        btst    #4,%d0
        bne.s   2f
1:      lea     \off(%a0),%a1
        bsr     ac_env
2:
        .endm
        .macro  lenq off, bit                   | a length counter: two clocks, unless its bit halts it
        btst    #\bit,\off(%a0)
        bne.s   2f
        move.b  \off+4(%a0),%d0
        subq.b  #2,%d0
        bcc.s   1f
        moveq   #0,%d0
1:      move.b  %d0,\off+4(%a0)
2:
        .endm
apu_c:  lea     V_APU(%a5),%a0
        envq    0
        envq    12
        envq    32
        lenq    0, 5
        lenq    12, 5
        move.b  32+4(%a0),32+2(%a0)             | (the noise's length before the clocks, for ym_out)
        lenq    32, 5
        lenq    24, 7
        lea     V_APU(%a5),%a1
        moveq   #1,%d4                          | (the first channel's sweep takes one more off)
        bsr.s   ac_sweep
        lea     V_APU+12(%a5),%a1
        moveq   #0,%d4
        bsr.s   ac_sweep
        lea     V_APU+24(%a5),%a0               | the triangle's linear counter: loaded while the reload
        tst.b   5(%a0)                          | flag is set (which stays set under bit 7), else down
        beq.s   4f
        moveq   #0x7F,%d0
        and.b   (%a0),%d0
        tst.b   (%a0)
        bmi.s   3f
        clr.b   5(%a0)
        subq.b  #3,%d0
        bcc.s   3f
        moveq   #0,%d0
3:      move.b  %d0,1(%a0)
        rts
4:      move.b  1(%a0),%d0
        subq.b  #4,%d0
        bcc.s   5f
        moveq   #0,%d0
5:      move.b  %d0,1(%a0)
        rts
| the sweep of the pulse channel at a1, two clocks. Off (bit 7 clear, or no shift) only its divider
| moves: 2 down; from 1 or with the reload flag it ends at its period, or one under it
ac_sweep:
        move.b  1(%a1),%d0
        bpl.s   1f
        moveq   #7,%d1
        and.b   %d0,%d1
        bne.s   sw_on
1:      lsr.b   #4,%d0
        and.w   #7,%d0
        tst.b   9(%a1)
        beq.s   2f
        clr.b   9(%a1)
        bra.s   4f
2:      move.b  8(%a1),%d1
        cmp.b   #2,%d1
        bcs.s   3f
        subq.b  #2,8(%a1)
        rts
3:      tst.b   %d1
        beq.s   4f
        move.b  %d0,8(%a1)                      | (from 1: 0, then the period)
        rts
4:      tst.b   %d0                             | (from 0 or reloaded: the period, then one down)
        beq.s   5f
        subq.b  #1,%d0
5:      move.b  %d0,8(%a1)
        rts
sw_on:  moveq   #1,%d5                          | on: the two clocks one by one
1:      move.b  1(%a1),%d0
        tst.b   8(%a1)
        bne.s   4f
        moveq   #7,%d1
        and.b   %d0,%d1
        move.w  2(%a1),%d2
        cmp.w   #8,%d2
        bcs.s   4f
        move.w  %d2,%d3
        lsr.w   %d1,%d3
        btst    #3,%d0
        beq.s   2f
        sub.w   %d3,%d2
        sub.w   %d4,%d2
        bpl.s   3f
        moveq   #0,%d2
        bra.s   3f
2:      add.w   %d3,%d2
        cmp.w   #0x800,%d2
        bcc.s   4f
3:      move.w  %d2,2(%a1)
4:      tst.b   8(%a1)
        beq.s   5f
        tst.b   9(%a1)
        bne.s   5f
        subq.b  #1,8(%a1)
        bra.s   6f
5:      lsr.b   #4,%d0
        and.b   #7,%d0
        move.b  %d0,8(%a1)
        clr.b   9(%a1)
6:      dbra    %d5,1b
        rts
| the envelope at a1 (d0 its register), four clocks
ac_env: and.w   #15,%d0
        moveq   #3,%d1
2:      tst.b   5(%a1)
        beq.s   3f
        clr.b   5(%a1)                          | it starts: level 15
        move.b  #15,7(%a1)
        move.b  %d0,6(%a1)
        btst    #4,(%a1)
        bne.s   9f
        bra.s   6f
3:      tst.b   6(%a1)
        beq.s   4f
        subq.b  #1,6(%a1)
        bra.s   6f
4:      move.b  %d0,6(%a1)
        tst.b   7(%a1)
        beq.s   5f
        subq.b  #1,7(%a1)
        bra.s   6f
5:      btst    #5,(%a1)
        beq.s   6f
        move.b  #15,7(%a1)
6:      dbra    %d1,2b
9:      rts

| The YM's registers 0-10 from the channels. V_YM holds what each register was last given and only a
| changed value is written; V_YMC is the NES period each tone's was worked out from, so the multiply is
| done only for a new period.
        .macro  ymw reg, slot                   | d0.b into YM register reg, if it is not what it holds
        cmp.b   V_YM+\slot(%a5),%d0
        beq.s   1f
        move.b  %d0,V_YM+\slot(%a5)
        move.b  #\reg,(%a3)
        move.b  %d0,2(%a3)
1:
        .endm
        .macro  ympulse ch                      | a pulse channel: its level, then its period
        move.w  12*\ch+2(%a0),%d3
        moveq   #0,%d0
        cmp.w   #8,%d3                          | silent under period 8, or when its sweep would pass $7FF
        bcs.s   3f
        move.b  12*\ch+1(%a0),%d1
        btst    #3,%d1
        bne.s   2f
        and.w   #7,%d1
        move.w  %d3,%d2
        lsr.w   %d1,%d2
        add.w   %d3,%d2
        cmp.w   #0x800,%d2
        bcc.s   3f
2:      tst.b   12*\ch+4(%a0)
        beq.s   3f
        moveq   #15,%d0
        and.b   12*\ch(%a0),%d0
        btst    #4,12*\ch(%a0)
        bne.s   2f
        move.b  12*\ch+7(%a0),%d0
2:      move.b  0(%a6,%d0.w),%d0
3:      ymw     8+\ch, 8+\ch
        cmp.w   V_YMC+2*\ch(%a5),%d3
        beq.s   4f
        move.w  %d3,V_YMC+2*\ch(%a5)
        addq.w  #1,%d3
        mulu    #18308,%d3                      | * 2 MHz / 1.79 MHz
        lsl.l   #2,%d3
        swap    %d3
        move.b  %d3,%d0
        ymw     2*\ch, 2*\ch
        move.w  %d3,%d0
        lsr.w   #8,%d0
        ymw     2*\ch+1, 2*\ch+1
4:
        .endm
ym_out: lea     V_APU(%a5),%a0
        lea     0xffff8800.w,%a3
        lea     ym_vol(%pc),%a6
        ympulse 0
        ympulse 1
        moveq   #4,%d5                          | the triangle: twice the period, a fixed level; d5 the
        moveq   #0,%d4                          | mixer (tone C off), d4 channel C's level
        move.w  24+2(%a0),%d3
        cmp.w   #2,%d3
        bcs.s   5f
        tst.b   24+4(%a0)
        beq.s   5f
        tst.b   24+1(%a0)
        beq.s   5f
        moveq   #0,%d5
        moveq   #11,%d4
5:      cmp.w   V_YMC+4(%a5),%d3
        beq.s   7f
        move.w  %d3,V_YMC+4(%a5)
        addq.w  #1,%d3
        mulu    #18308,%d3
        lsl.l   #3,%d3
        swap    %d3
        cmp.w   #4095,%d3
        bls.s   6f
        move.w  #4095,%d3
6:      move.b  %d3,%d0
        ymw     4, 4
        move.w  %d3,%d0
        lsr.w   #8,%d0
        ymw     5, 5
7:      moveq   #15,%d0                         | the noise: its period, and into channel C while it sounds
        and.b   32+1(%a0),%d0
        move.b  ym_noise-ym_vol(%a6,%d0.w),%d0
        ymw     6, 6
        or.b    #0x38,%d5                       | (noise off on all three)
        tst.b   32+2(%a0)                       | (its length as the frame's writes left it: a drum of
        beq.s   9f                              | one frame, length 2, is heard)
        moveq   #15,%d0
        and.b   32(%a0),%d0
        btst    #4,32(%a0)
        bne.s   8f
        move.b  32+7(%a0),%d0
8:      move.b  0(%a6,%d0.w),%d0
        beq.s   9f
        subq.b  #4,%d0                          | four steps softer: the YM's noise is all in hearing
        tst.b   %d4                             | with the triangle sounding one of the two has the
        beq.s   82f                             | channel (the tone would chop the noise up): the noise
        cmp.b   #10,%d0                         | from level 10
        bcs.s   9f
82:     and.b   #0x1F,%d5                       | noise on C, its tone off
        or.b    #4,%d5
        move.b  %d0,%d4
9:      cmp.b   V_YM+7(%a5),%d5
        beq.s   10f
        move.b  %d5,V_YM+7(%a5)
        move.b  #7,(%a3)
        move.b  (%a3),%d0                       | (the mixer's top bits are the ports' directions: kept)
        and.b   #0xC0,%d0
        or.b    %d5,%d0
        move.b  %d0,2(%a3)
10:     move.b  %d4,%d0
        ymw     10, 10
.ifdef SNDTEST
        move.l  V_TESTP(%a5),%a0                | check build: $FD and the eleven values
        st      (%a0)
        subq.b  #2,(%a0)+
        lea     V_YM(%a5),%a1
        moveq   #10,%d0
11:     move.b  (%a1)+,(%a0)+
        dbra    %d0,11b
        move.l  %a0,V_TESTP(%a5)
.endif
        rts
ym_vol: .byte   0,7,9,10,11,12,12,13,13,14,14,14,14,15,15,15    | the NES's level (linear) as the YM's
ym_noise:
        .byte   1,1,1,2,4,7,9,11,14,18,27,31,31,31,31,31        | the NES's noise period as the YM's

| ---- the engine ---------------------------------------------------------------------------------------
| $A006: all still
snd_init:
        lea     V_SREQ(%a5),%a0
        move.w  #(V_SNDEND-V_SREQ)/2-1,%d0
1:      clr.w   (%a0)+
        dbra    %d0,1b
        lea     V_YM(%a5),%a0                   | (what the YM holds is not known: every register is written
        moveq   #(V_SNDEND-V_YM)/2-1,%d0        | at the first frame)
2:      move.w  #0xFFFF,(%a0)+
        dbra    %d0,2b
        bra     s_quiet

| $A0FD: a frame
snd_frame:
        lea     V_S300(%a5),%a4
        lea     stage_table(%pc),%a3
        add.l   #snd_data-stage_table-0xAAFA,%a3
        lea     stage_table(%pc),%a2
        add.l   #snd_a100-stage_table-0xA100,%a2
.ifdef SNDTEST
        move.l  V_TESTP(%a5),%a0                | check build: $FE starts a frame's writes
        st      (%a0)
        subq.b  #1,(%a0)+
        move.l  %a0,V_TESTP(%a5)
.endif
        btst    #0,V_SREQ(%a5)                  | $A2D5: bit 0 of the noise's request: all still
        beq.s   1f
        bsr     s_stop
        bra.s   8f
1:      tst.b   V_SPAUSE(%a5)
        bne     s_pause
        clr.b   0x02(%a4)
        bsr     s_noise                         | $A210
        bsr     s_multi                         | $A242 (and the first pulse channel's, $A21E)
        bsr     s_tri                           | $A232
        bsr     s_music                         | $ABE7
8:      clr.l   V_SREQ(%a5)                     | $A2F0
        clr.w   V_SREQ+4(%a5)
9:      bsr     apu_c                           | the chip's clocks until the next frame's writes
        bra     ym_out

| $A2A7: the game is paused ($DF): all still, then 18 frames of the first pulse channel's sweeps
s_pause:
        tst.b   0x02(%a4)
        bne.s   1f
        addq.b  #1,0x02(%a4)
        bsr     s_quiet
        clr.b   0x03(%a4)
        bra.s   9b
1:      move.b  0x03(%a4),%d1
        bne.s   2f
        moveq   #0x4A,%d2                       | $A2C4
        moveq   #0,%d3
        bsr     s_regs
        bra.s   4f
2:      cmp.b   #0x12,%d1
        beq.s   9b
        and.b   #2,%d1
        beq.s   3f
        move.b  #0x84,%d1
        bra.s   31f
3:      move.b  #0x8B,%d1
31:     moveq   #1,%d0
        bsr     apu_w
4:      addq.b  #1,0x03(%a4)
        bra.s   9b

| $A276-$A282: four register values from $A100 + d2 into the channel's registers from d3 (0, 4, 8, 12)
s_regs: move.l  %d2,%d5
        and.l   #0xFF,%d5
        add.l   #0xA100,%d5
        moveq   #3,%d4
1:      move.w  %d3,%d0
        move.b  0(%a2,%d5.l),%d1
        bsr     apu_w
        addq.l  #1,%d5
        addq.w  #1,%d3
        dbra    %d4,1b
        rts

| $A31D: everything stops ($A336, $A35A, $A327)
s_stop: clr.l   0x4A(%a4)
        clr.b   0x07(%a4)
        clr.l   V_SCON(%a5)
        clr.w   V_SCON+4(%a5)
        bsr.s   s_quiet
s_327:  clr.b   0x2D(%a4)                       | $A327
        clr.b   0x02(%a4)
        clr.b   0x4F(%a4)
        clr.b   0x2C(%a4)
        rts
| $A35A: the channels silent
s_quiet:
        moveq   #0,%d0
        moveq   #0x10,%d1
        bsr     apu_w
        moveq   #4,%d0
        moveq   #0x10,%d1
        bsr     apu_w
        moveq   #12,%d0
        moveq   #0x10,%d1
        bsr     apu_w
        moveq   #8,%d0
        moveq   #0,%d1
        bra     apu_w

| d0.b a request: d1 = its highest bit counted from the top (bit 7 is 0: $A3F6, $AC0D)
s_top:  moveq   #0,%d1
        move.b  %d0,%d2
1:      add.b   %d2,%d2
        bcs.s   2f
        addq.w  #1,%d1
        bra.s   1b
2:      rts

| $A242: $0384: the four tunes in its top bits (songs 8-11) or an effect on both pulse channels; with none
| asked for or going on ($038C), the first pulse channel's effects ($A21E)
s_multi:
        moveq   #4,%d6
        move.b  V_SREQ+4(%a5),%d0
        beq.s   1f
        bsr.s   s_top
        lea     m_init(%pc),%a1
        cmp.w   #4,%d1
        bcc     s_go
        addq.w  #8,%d1
        bra.s   s_song
1:      move.b  V_SCON+4(%a5),%d0
        beq.s   2f
        lea     m_cont(%pc),%a1
        bra     s_go
2:      moveq   #1,%d6
        move.b  V_SREQ+1(%a5),%d0
        lea     q_init(%pc),%a1
        bne     s_go
        move.b  V_SCON+1(%a5),%d0
        lea     q_cont(%pc),%a1
        bne     s_go
        rts

mus_vol:                                        | $ABD7 and $ABB7's routines: the two channels' registers
        .byte   0xF5,0xF6, 0x93,0x96, 0xB4,0xB4, 0x93,0x96, 0xB3,0xB1, 0xB4,0xB4, 0xB4,0xB4, 0xB4,0xB4
        .byte   0xF5,0xF6, 0xF5,0xF6, 0xB4,0xB4, 0xF6,0xF8
| $ABE7: a song to start again ($034F), a song asked for ($0385), or the one playing ($038D) goes on
s_music:
        move.b  0x4F(%a4),%d0
        bne.s   1f
        move.b  V_SREQ+5(%a5),%d0
        bne.s   1f
        tst.b   V_SCON+5(%a5)
        bne     s_play
        rts
1:      bsr     s_top
| song d1 (0-7 by $0385's bits from the top, 8-11 $0384's) starts; d0 its request ($AC27-$AC62, $A893)
s_song: move.w  %d1,%d7
        add.w   %d1,%d1
        move.b  #0x7F,0x44(%a4)                 | $A8CF: no sweeps, the two channels' volume registers
        move.b  #0x7F,0x45(%a4)
        lea     mus_vol(%pc),%a0
        move.b  0(%a0,%d1.w),0x28(%a4)
        move.b  1(%a0,%d1.w),0x29(%a4)
        cmp.b   V_SCON+5(%a5),%d0               | $A316: the same song again only starts over
        beq.s   1f
        move.w  %d0,-(%sp)
        bsr     s_stop
        move.w  (%sp)+,%d0
        bra.s   2f
1:      bsr     s_327
2:      move.b  %d0,V_SCON+5(%a5)
        moveq   #0,%d0                          | its header ($AC88 + $ABAB[song]): 13 bytes to $032B
        move.w  %d7,%d0
        add.l   #0xABAB,%d0
        moveq   #0,%d1
        move.b  0(%a3,%d0.l),%d1
        add.l   #0xAC88,%d1
        lea     0(%a3,%d1.l),%a0
        lea     0x2B(%a4),%a1
        moveq   #4,%d0
3:      move.b  (%a0)+,(%a1)+
        dbra    %d0,3b
        moveq   #3,%d0                          | (the four tracks' addresses: high byte first here)
4:      move.b  1(%a0),(%a1)+
        move.b  (%a0),(%a1)+
        addq.w  #2,%a0
        dbra    %d0,4b
        move.l  #0x01010101,0x40(%a4)
        clr.l   0x38(%a4)
        lea     V_SENV(%a5),%a1                 | (where the two envelopes' tables are: $AC64 + 2 * its
        moveq   #0,%d6                          | number - 2 holds the address)
5:      moveq   #0,%d5
        move.b  0x2E(%a4,%d6.w),%d5
        add.w   %d5,%d5
        add.l   #0xAC62,%d5
        moveq   #0,%d0
        move.b  1(%a3,%d5.l),%d0
        lsl.w   #8,%d0
        move.b  0(%a3,%d5.l),%d0
        lea     0(%a3,%d0.l),%a0
        move.l  %a0,(%a1)+
        addq.w  #1,%d6
        cmp.w   #2,%d6
        bne.s   5b                              | (and on into the song's frame)

| $A9AF: the song's frame: each track whose note has ended reads on; then the two envelopes
s_play: cmp.b   #1,0x40(%a4)                    | $A8DE: a note about to end: its envelope from the start
        bne.s   1f
        move.b  #1,0x5B(%a4)
1:      cmp.b   #1,0x41(%a4)
        bne.s   2f
        move.b  #1,0x5C(%a4)
2:      moveq   #0,%d6
s_trk:  move.w  %d6,%d1
        add.w   %d1,%d1
        tst.b   0x30(%a4,%d1.w)                 | (no track: its address's high byte is 0)
        beq     s_nxt
        subq.b  #1,0x40(%a4,%d6.w)
        bne     s_nxt
s_rd:   bsr     s_next
        tst.b   %d0
        bne.s   1f
        tst.b   0x2C(%a4)                       | 0: the song's end ($A30A): again, or all still
        beq     s_stop
        move.b  V_SCON+5(%a5),0x4F(%a4)
        rts
1:      cmp.b   #0xFF,%d0
        bne.s   3f
        tst.b   0x24(%a4,%d6.w)                 | $FF: back to the repeat's start while its count lasts
        beq.s   s_rd
        subq.b  #1,0x24(%a4,%d6.w)
        move.b  0x3C(%a4,%d6.w),0x38(%a4,%d6.w)
        bne.s   s_rd
2:      and.b   #0x3F,%d0                       | $C0 + n: a repeat of n starts here (the NES falls in
        subq.b  #1,%d0                          | here with $FF when the start's index is 0)
        move.b  %d0,0x24(%a4,%d6.w)
        move.b  0x38(%a4,%d6.w),0x3C(%a4,%d6.w)
        bra.s   s_rd
3:      move.b  %d0,%d1
        and.b   #0xC0,%d1
        cmp.b   #0xC0,%d1
        beq.s   2b
        move.b  %d0,%d1
        and.b   #0xB0,%d1
        cmp.b   #0xB0,%d1
        bne.s   s_note
        and.l   #0x0F,%d0                       | $B0 + n: the notes' length from here ($AB86)
        add.b   0x2B(%a4),%d0
        add.l   #0xAB86,%d0
        move.b  0(%a3,%d0.l),%d0
        move.b  %d0,0x20(%a4,%d6.w)
        cmp.w   #2,%d6
        bne.s   6f
        move.b  0x2D(%a4),%d1                   | $AAB7: the triangle's linear counter for that length
        and.b   #0x0F,%d1
        bne.s   5f
        move.b  0x2D(%a4),%d1
        and.b   #0xF0,%d1
        beq.s   4f
        st      %d1
        bra.s   5f
4:      move.b  %d0,%d1
        subq.b  #1,%d1
        lsl.b   #2,%d1
        cmp.b   #0x3C,%d1
        bcs.s   5f
        moveq   #0x3C,%d1
5:      move.b  %d1,0x2A(%a4)
6:      bsr     s_next
s_note: cmp.w   #3,%d6
        beq     s_drum
        and.l   #0xFF,%d0                       | a note: its period ($AAFA; 0: a rest)
        add.l   #0xAAFA,%d0
        move.w  %d6,%d7
        lsl.w   #2,%d7
        move.b  1(%a3,%d0.l),%d1
        beq.s   1f
        move.b  %d1,0x00(%a4,%d7.w)
        move.b  0(%a3,%d0.l),%d1
        or.b    #8,%d1
        move.b  %d1,0x01(%a4,%d7.w)
        move.b  0x28(%a4,%d6.w),%d5
        bra.s   2f
1:      moveq   #0x10,%d5
        cmp.w   #2,%d6
        bne.s   2f
        moveq   #0,%d5
2:      move.b  0x4A(%a4,%d6.w),%d1             | $AA73: not while an effect has the channel
        subq.b  #1,%d1
        cmp.b   %d6,%d1
        beq.s   s_len
        cmp.w   #2,%d6
        beq.s   3f
        tst.b   0x2E(%a4,%d6.w)                 | (a pulse channel with an envelope: its level comes later)
        bne.s   4f
3:      move.w  %d7,%d0
        move.b  %d5,%d1
        bsr     apu_w
4:      move.b  %d5,0x5D(%a4,%d6.w)
        move.w  %d7,%d0
        addq.w  #2,%d0
        move.b  0x00(%a4,%d7.w),%d1
        bsr     apu_w
        move.w  %d7,%d0
        addq.w  #3,%d0
        move.b  0x01(%a4,%d7.w),%d1
        bsr     apu_w
        move.w  %d7,%d0
        addq.w  #1,%d0
        move.b  0x44(%a4,%d6.w),%d1
        bsr     apu_w
s_len:  move.b  0x20(%a4,%d6.w),0x40(%a4,%d6.w)
s_nxt:  addq.w  #1,%d6
        cmp.w   #4,%d6
        bne     s_trk
        moveq   #0,%d6                          | $A922: the pulse channels' envelopes
        bsr.s   s_env
        moveq   #1,%d6
        bra.s   s_env
s_drum: move.b  V_SCON(%a5),%d1                 | $AADE: a drum: three noise registers from $A100 + the note
        and.b   #0xFE,%d1
        bne.s   s_len
        and.l   #0xFF,%d0
        add.l   #0xA100,%d0
        move.l  %d0,%d5
        moveq   #12,%d0
        move.b  0(%a2,%d5.l),%d1
        bsr     apu_w
        moveq   #14,%d0
        move.b  1(%a2,%d5.l),%d1
        bsr     apu_w
        moveq   #15,%d0
        move.b  2(%a2,%d5.l),%d1
        bsr     apu_w
        bra.s   s_len

| $A92C: channel d6's envelope ($AC64: a table of levels a frame; $FF holds the register, $F0 is silence)
s_env:  tst.b   0x2E(%a4,%d6.w)
        beq.s   9f
        tst.b   0x07(%a4)                       | ($A8F3)
        beq.s   0f
        bsr.s   s_back
0:      moveq   #0x10,%d1
        cmp.b   0x5D(%a4,%d6.w),%d1
        beq.s   3f
        move.w  %d6,%d0
        lsl.w   #2,%d0
        lea     V_SENV(%a5),%a0
        move.l  0(%a0,%d0.w),%a0
        moveq   #0,%d2
        move.b  0x5B(%a4,%d6.w),%d2
        move.b  0(%a0,%d2.w),%d1
        cmp.b   #0xFF,%d1
        bne.s   1f
        move.b  0x28(%a4,%d6.w),%d1
        bra.s   4f
1:      cmp.b   #0xF0,%d1
        bne.s   2f
        moveq   #0x10,%d1
        bra.s   4f
2:      moveq   #-16,%d0
        and.b   0x28(%a4,%d6.w),%d0
        or.b    %d0,%d1
3:      addq.b  #1,0x5B(%a4,%d6.w)
4:      tst.b   0x4A(%a4,%d6.w)
        bne.s   9f
        lea     V_APU(%a5),%a0                  | (the volume register: as apu_w does, without its sorting)
        move.w  %d6,%d0
        beq.s   5f
        lea     12(%a0),%a0
5:
.ifdef SNDTEST
        move.l  V_TESTP(%a5),%a1
        lsl.w   #2,%d0
        move.b  %d0,(%a1)+
        move.b  %d1,(%a1)+
        move.l  %a1,V_TESTP(%a5)
.endif
        move.b  %d1,(%a0)
9:      rts
| $A8F3: after an effect the pulse channels get the song's sweeps and periods back
s_back: tst.b   0x07(%a4)
        beq.s   9b
        clr.b   0x07(%a4)
        moveq   #1,%d0
        move.b  0x44(%a4),%d1
        bsr     apu_w
        moveq   #2,%d0
        move.b  0x00(%a4),%d1
        bsr     apu_w
        moveq   #3,%d0
        move.b  0x01(%a4),%d1
        bsr     apu_w
        moveq   #5,%d0
        move.b  0x45(%a4),%d1
        bsr     apu_w
        moveq   #6,%d0
        move.b  0x04(%a4),%d1
        bsr     apu_w
        moveq   #7,%d0
        move.b  0x05(%a4),%d1
        bra     apu_w

| $A988: track d6's next byte into d0 (its address's page goes on when the index wraps)
s_next: move.w  %d6,%d1
        add.w   %d1,%d1
        moveq   #0,%d0
        move.w  0x30(%a4,%d1.w),%d0
        moveq   #0,%d2
        move.b  0x38(%a4,%d6.w),%d2
        add.l   %d2,%d0
        addq.b  #1,0x38(%a4,%d6.w)
        bne.s   1f
        add.w   #0x100,0x30(%a4,%d1.w)
1:      move.b  0(%a3,%d0.l),%d0
        rts

| ---- the effects --------------------------------------------------------------------------------------
| The effects' own tables are kept behind $A100-$A17D in snd_a100 (tools/make_w1.py, SND_TABS): T_... are
| their places as NES addresses from a2, and stab points a0 at one.
        .equ    T_a411, 0xA17E
        .equ    T_a440, T_a411+18
        .equ    T_a5d5, T_a440+18
        .equ    T_a5e0, T_a5d5+11
        .equ    T_a5e6, T_a5e0+6                | (19 bytes: the last step reads the byte after the table)
        .equ    T_a5f9, T_a5e6+19
        .equ    T_a731, T_a5f9+6
        .macro  stab t
        move.l  #\t,%a0
        add.l   %a2,%a0
        .endm
| A request's (or a going sound's) highest bit picks the routine: d0 the byte (kept in d7: $E8), a1 the
| table of eight routines (bit 7 first), d6 the channel's number ($034E: 0 noise, 1 the first pulse
| channel, 3 the triangle, 4 both pulse channels).
s_go:   move.b  %d0,%d7
        bsr     s_top
        add.w   %d1,%d1
        move.w  0(%a1,%d1.w),%d1
        jmp     0(%a1,%d1.w)
s_noise:                                        | $A210
        moveq   #0,%d6
        move.b  V_SREQ(%a5),%d0
        lea     n_init(%pc),%a1
        bne.s   s_go
        move.b  V_SCON(%a5),%d0
        lea     n_cont(%pc),%a1
        bne.s   s_go
        rts
s_tri:  moveq   #3,%d6                          | $A232
        move.b  V_SREQ+3(%a5),%d0
        lea     t_init(%pc),%a1
        bne.s   s_go
        move.b  V_SCON+3(%a5),%d0
        lea     t_cont(%pc),%a1
        bne.s   s_go
        rts

| $A36E: an effect starts: d0 the frames a step takes, d2 its four registers' place from $A100
s_init: move.b  %d0,0x51(%a4,%d6.w)
        moveq   #12,%d3
        tst.w   %d6
        beq.s   1f
        moveq   #0,%d3
        cmp.w   #1,%d6
        beq.s   1f
        moveq   #8,%d3
1:      bsr     s_regs
        bsr.s   s_keep                          | $A3AF
        move.b  %d6,0x49(%a4,%d6.w)             | ($034A + its number: the channel is the effect's)
        clr.b   0x56(%a4,%d6.w)
        clr.b   0x60(%a4,%d6.w)
        clr.b   0x64(%a4,%d6.w)
        clr.b   0x68(%a4,%d6.w)
        clr.b   0x07(%a4)
        rts
s_keep: lea     V_SCON(%a5),%a0                 | $A3AF: the request goes on
        move.b  %d7,0(%a0,%d6.w)
        rts
s_over: lea     V_SCON(%a5),%a0                 | $A3BD: it is over
        clr.b   0(%a0,%d6.w)
        rts
| $A3C3: a frame of the step's count; Z set when the step is up
s_tick: addq.b  #1,0x56(%a4,%d6.w)
        move.b  0x56(%a4,%d6.w),%d0
        cmp.b   0x51(%a4,%d6.w),%d0
        bne.s   1f
        clr.b   0x56(%a4,%d6.w)
1:      rts
| a register (d0) from a table of the code's own: a0 the table, d2 the index
s_tab:  and.w   #0xFF,%d2
        move.b  0(%a0,%d2.w),%d1
        bra     apu_w

| the noise's effects ($A1B0, $A1C0)
n_init: .word   n7i-n_init, n6i-n_init, n5i-n_init, n4i-n_init, n3i-n_init, n2i-n_init, n1i-n_init, s_rts-n_init
n_cont: .word   n7c-n_cont, n6c-n_cont, n5c-n_cont, n3c-n_cont, n3c-n_cont, n2c-n_cont, n1c-n_cont, s_rts-n_cont
n7i:    moveq   #0x06,%d0                       | $A484
        moveq   #0x0A,%d2
        bsr     s_init
        move.b  #9,0x60(%a4)
s_rts:  rts
n6i:    moveq   #0x02,%d0                       | $A47E
        moveq   #0x16,%d2
        bra     s_init
n5i:    moveq   #0x11,%d0                       | $A45D
        moveq   #0x0A,%d2
        bra     s_init
n4i:    or.b    #4,V_SREQ+1(%a5)                | $A4A9: and the first pulse channel's third effect
        moveq   #0x16,%d0
        moveq   #0x0E,%d2
        bra     s_init
n3i:    moveq   #0x02,%d0                       | $A4B8
        moveq   #0x12,%d2
        bra     s_init
n2i:    moveq   #0x04,%d0                       | $A4BE
        moveq   #0x16,%d2
        bra     s_init
n1i:    moveq   #0x10,%d0                       | $A423
        moveq   #0x1A,%d2
        bra     s_init
n7c:    bsr     s_tick                          | $A491: two up a frame
        beq.s   n_end
        addq.b  #1,0x60(%a4)
        bra.s   n_up
n6c:    bsr     s_tick                          | $A46C: one up a step, to $10
        bne.s   s_rts
        addq.b  #1,0x60(%a4)
        cmp.b   #0x10,0x60(%a4)
        beq.s   n_end
        bra.s   n_set
n5c:    bsr     s_tick                          | $A464: by the table at $A440
        beq.s   n_end
        addq.b  #1,0x60(%a4)
        move.b  0x60(%a4),%d2
        stab    T_a440
        moveq   #14,%d0
        bra     s_tab
n3c:    bsr     s_tick                          | $A49B: just its time
        bne.s   s_rts
n_end:  bsr     s_over                          | $A4A0
        moveq   #12,%d0
        moveq   #0x10,%d1
        bra     apu_w
n2c:    bsr     s_tick                          | $A4C4: one up a frame
        beq.s   n_end
n_up:   addq.b  #1,0x60(%a4)                    | $A4C9
n_set:  moveq   #14,%d0
        move.b  0x60(%a4),%d1
        bra     apu_w
n1c:    bsr     s_tick                          | $A42A: by the table at $A411
        beq.s   n_end
        move.b  0x60(%a4),%d2
        addq.b  #1,0x60(%a4)
        stab    T_a411
        moveq   #14,%d0
        bra     s_tab

| the first pulse channel's effects ($A1D0, $A1E0)
q_init: .word   q7i-q_init, q6i-q_init, q5i-q_init, q4i-q_init, q3i-q_init, q2i-q_init, q1i-q_init, q0i-q_init
q_cont: .word   q7c-q_cont, q6c-q_cont, q5c-q_cont, q4c-q_cont, q3c-q_cont, q1c-q_cont, q1c-q_cont, q0c-q_cont
q7i:    moveq   #0x08,%d0                       | $A5FF
        moveq   #0x5E,%d2
        bra     s_init
q6i:    moveq   #0x0A,%d0                       | $A65E
        moveq   #0x42,%d2
        bra     s_init
q5i:    moveq   #0x05,%d0                       | $A67A
        moveq   #0x52,%d2
        bsr     s_init
        move.b  #0x0D,0x65(%a4)
        rts
q4i:    moveq   #0x08,%d0                       | $A69C
        moveq   #0x56,%d2
        bsr     s_init
        move.b  #0x06,0x65(%a4)
        rts
q3i:    moveq   #0x02,%d0                       | $A6F5
        moveq   #0x4E,%d2
        bsr     s_init
        move.l  #0xA150,%d0
        move.b  0(%a2,%d0.l),0x61(%a4)
        rts
q2i:    moveq   #0x18,%d0                       | $A6E7: not over the fourth or fifth effect
        and.b   V_SCON+1(%a5),%d0
        bne.s   q_rts
        moveq   #0x05,%d0
        moveq   #0x46,%d2
        bra     s_init
q1i:    moveq   #0x18,%d0                       | $A68E
        and.b   V_SCON+1(%a5),%d0
        bne.s   q_rts
        moveq   #0x07,%d0
        moveq   #0x4A,%d2
        bra     s_init
q0i:    moveq   #0x04,%d0                       | $A6B0
        moveq   #0x5A,%d2
        bsr     s_init
        clr.b   0x65(%a4)
q_rts:  rts
q7c:    bsr     s_tick                          | $A606: a sweep every third frame, three sets of registers
        beq.s   2f
        cmp.b   #2,0x69(%a4)
        bne.s   1f
        clr.b   0x69(%a4)
        move.b  0x65(%a4),%d2
        addq.b  #1,0x65(%a4)
        stab    T_a5f9
        moveq   #1,%d0
        bra     s_tab
1:      addq.b  #1,0x69(%a4)
        rts
2:      clr.b   0x65(%a4)                       | $A628
        moveq   #0x62,%d2
        move.b  0x61(%a4),%d0
        beq.s   3f
        moveq   #0x66,%d2
        subq.b  #1,%d0
        beq.s   3f
        subq.b  #1,%d0
        beq.s   q_end
        rts
3:      moveq   #0,%d3
        bsr     s_regs
        addq.b  #1,0x61(%a4)
        rts
q6c:    bsr     s_tick                          | $A64A: the registers once more, then the end
        bne.s   q_rts
        addq.b  #1,0x61(%a4)
        cmp.b   #2,0x61(%a4)
        beq.s   q_end
        moveq   #0x3E,%d2
        moveq   #0,%d3
        bra     s_regs
q1c:    bsr     s_tick                          | $A664: just its time
        bne.s   q_rts
q_end:  moveq   #0,%d0                          | $A669
        moveq   #0x10,%d1
        bsr     apu_w
        clr.b   0x4A(%a4)
        bsr     s_over
        addq.b  #1,0x07(%a4)
        rts
q5c:    bsr     s_tick                          | $A685
        bne     q_rts
        moveq   #0x52,%d2
        bra.s   q_step
q4c:    bsr     s_tick                          | $A6A7
        bne     q_rts
        moveq   #0x56,%d2
        bra.s   q_step
q0c:    bsr     s_tick                          | $A6BD
        bne     q_rts
        moveq   #0x5A,%d2
q_step: moveq   #0,%d3                          | $A6C4: the registers, then a period and a level by the step
        bsr     s_regs
        move.b  0x65(%a4),%d2
        add.b   0x61(%a4),%d2
        stab    T_a5e6
        moveq   #2,%d0
        bsr     s_tab
        move.b  0x61(%a4),%d2
        stab    T_a5e0
        and.w   #0xFF,%d2
        tst.b   0(%a0,%d2.w)
        beq.s   q_end0
        moveq   #0,%d0
        bsr     s_tab
        addq.b  #1,0x61(%a4)
        rts
q_end0: moveq   #0,%d0                          | (the level 0 is written, then the end)
        moveq   #0,%d1
        bsr     apu_w
        bra.s   q_end
q3c:    bsr     s_tick                          | $A703: the period falls by an eighth a step, eight times
        bne.s   q_rts2
        addq.b  #1,0x65(%a4)
        cmp.b   #9,0x65(%a4)
        beq     q_end
        move.b  0x61(%a4),%d1
        move.b  %d1,%d0
        lsr.b   #3,%d0
        move.b  %d0,0x69(%a4)
        sub.b   %d0,%d1
        subq.b  #1,%d1
        move.b  %d1,0x61(%a4)
        moveq   #2,%d0
        bsr     apu_w
        moveq   #3,%d0
        moveq   #0x18,%d1
        bra     apu_w
q_rts2: rts

| the triangle's effects ($A1F0, $A200)
t_init: .word   t7i-t_init, t6i-t_init, t_rts-t_init, t_rts-t_init, t3i-t_init, t_rts-t_init, t1i-t_init, t0i-t_init
t_cont: .word   t7c-t_cont, t6c-t_cont, t_rts-t_cont, t_rts-t_cont, t3c-t_cont, t_rts-t_cont, t1c-t_cont, t0c-t_cont
t7i:    moveq   #0x03,%d0                       | $A77A
        moveq   #0x72,%d2
        bsr     s_init
        bra.s   t_note
t7c:    bsr     s_tick                          | $A784: periods by the table at $A731
        bne.s   t_rts
t_note: move.b  0x63(%a4),%d2                   | $A789
        and.w   #0xFF,%d2
        stab    T_a731
        tst.b   0(%a0,%d2.w)
        beq.s   tr_end
        moveq   #10,%d0
        bsr     s_tab
        move.l  #0xA175,%d0
        move.b  0(%a2,%d0.l),%d1
        moveq   #11,%d0
        bsr     apu_w
        addq.b  #1,0x63(%a4)
t_rts:  rts
t6i:    moveq   #0x05,%d0                       | $A808
        moveq   #0x7A,%d2
        bra     s_init
t6c:    bsr     s_tick                          | $A80F: the registers once more, then the end
        bne.s   t_rts
        moveq   #0x7A,%d2
        moveq   #8,%d3
        bsr     s_regs
        addq.b  #1,0x63(%a4)
        cmp.b   #2,0x63(%a4)
        bne.s   t_rts
tr_end:  moveq   #8,%d0                          | $A7B6
        moveq   #0,%d1
        bsr     apu_w
        clr.b   0x4C(%a4)
        bra     s_over
t3i:    moveq   #0x03,%d0                       | $A7D6: a random number of steps
        moveq   #0x76,%d2
        bsr     s_init
        moveq   #0x0F,%d0
        and.b   V_EF(%a5),%d0
        or.b    #0x06,%d0
        move.b  %d0,0x6B(%a4)
        rts
t3c:    bsr     s_tick                          | $A7E7: random periods
        bne.s   t_rts
        move.b  V_EF(%a5),%d1
        or.b    #0x90,%d1
        moveq   #10,%d0
        bsr     apu_w
        move.l  #0xA179,%d0
        move.b  0(%a2,%d0.l),%d1
        moveq   #11,%d0
        bsr     apu_w
        addq.b  #1,0x63(%a4)
        move.b  0x63(%a4),%d0
        cmp.b   0x6B(%a4),%d0
        bne.s   t_rts
        bra.s   tr_end
t1i:    moveq   #0x0A,%d0                       | $A74A
        moveq   #0x6E,%d2
        bsr     s_init
        move.l  #0xA170,%d0
        move.b  0(%a2,%d0.l),0x63(%a4)
        rts
t1c:    bsr     s_tick                          | $A758: the period down 7 a frame, its low bits random
        beq.s   tr_end
        subq.b  #7,0x63(%a4)
        moveq   #0x3F,%d1
        and.b   V_EF(%a5),%d1
        or.b    #0x10,%d1
        move.b  %d1,0x67(%a4)
        move.b  0x63(%a4),%d0
        and.b   #0xC0,%d0
        or.b    %d0,%d1
        moveq   #10,%d0
        bra     apu_w
t0i:    moveq   #0x03,%d0                       | $A7C2: from a random period
        moveq   #0x6A,%d2
        bsr     s_init
        moveq   #0x3F,%d1
        and.b   V_EF(%a5),%d1
        or.b    #0x60,%d1
        move.b  %d1,0x63(%a4)
        moveq   #10,%d0
        bra     apu_w
t0c:    bsr     s_tick                          | $A79E: the period down 4 a frame
        beq     tr_end
        subq.b  #4,0x63(%a4)
        move.b  0x63(%a4),%d1
        moveq   #10,%d0
        bra     apu_w

| the effects on both pulse channels ($ABB7, $ABC7: the first four of each are the tunes)
m_init: .word   0, 0, 0, 0, m3i-m_init, m2i-m_init, m1i-m_init, m0i-m_init
m_cont: .word   m_rts-m_cont, m_rts-m_cont, m_rts-m_cont, m_rts-m_cont, m3c-m_cont, m2c-m_cont, m1c-m_cont, m0c-m_cont
m3i:    moveq   #0x36,%d2                       | $A4D3
        moveq   #0x0F,%d0
        moveq   #0x3A,%d5
        bra.s   m_start
m2i:    moveq   #0x2E,%d2                       | $A4FB
        moveq   #0x0F,%d0
        moveq   #0x32,%d5
        bra.s   m_start
m1i:    moveq   #0x26,%d2                       | $A5B2
        moveq   #0x02,%d0
        moveq   #0x2A,%d5
        bra.s   m_start
m0i:    tst.b   V_SCON+1(%a5)                   | $A55E: not over the first pulse channel's first effect
        bmi.s   m_rts
        moveq   #0x1E,%d2
        moveq   #0,%d3
        bsr     s_regs
        moveq   #3,%d1                          | (both channels' top period bits random)
        and.b   V_EF(%a5),%d1
        or.b    #0x41,%d1
        moveq   #3,%d0
        bsr     apu_w
        moveq   #0x02,%d0
        moveq   #0x22,%d2
        bsr.s   m_set
        move.b  V_EF(%a5),%d1
        lsr.b   #3,%d1
        and.b   #3,%d1
        or.b    #0x41,%d1
        moveq   #7,%d0
        bra     apu_w
| d2 the first channel's registers' place, d5 the second's, d0 the step's frames
m_start:
        move.w  %d0,-(%sp)
        moveq   #0,%d3
        move.w  %d5,-(%sp)
        bsr     s_regs
        move.w  (%sp)+,%d2
        move.w  (%sp)+,%d0
| $A517: d0 the step's frames, d2 the second channel's registers' place
m_set:  move.b  %d0,0x55(%a4)
        moveq   #4,%d3
        bsr     s_regs
        bsr     s_keep
        move.b  #1,0x4A(%a4)
        move.b  #2,0x4B(%a4)
        clr.b   V_SCON+1(%a5)
        clr.b   0x61(%a4)
        clr.b   0x65(%a4)
        clr.b   0x69(%a4)
        clr.b   0x5A(%a4)
        clr.b   0x07(%a4)
m_rts:  rts
m3c:    bsr     s_tick                          | $A4DF: both channels' registers again, three times
        bne.s   m_rts
        moveq   #0x36,%d2
        moveq   #0,%d3
        bsr     s_regs
        moveq   #0x3A,%d2
        moveq   #4,%d3
        bsr     s_regs
        addq.b  #1,0x61(%a4)
        cmp.b   #3,0x61(%a4)
        bne.s   m_rts
        bra     m_end
m2c:    bsr     s_tick                          | $A507: both periods random each frame
        beq     m_end
        move.b  V_EF(%a5),%d5
        or.b    #0x80,%d5
        moveq   #2,%d0
        move.b  %d5,%d1
        bsr     apu_w
        moveq   #6,%d0
        move.b  %d5,%d1
        bra     apu_w
m1c:    bsr     s_tick                          | $A5BE: both sweeps by the table at $A5D5
        bne.s   m_rts
        move.b  0x61(%a4),%d2
        and.w   #0xFF,%d2
        stab    T_a5d5
        move.b  0(%a0,%d2.w),%d5
        beq.s   m_end
        moveq   #1,%d0
        move.b  %d5,%d1
        bsr     apu_w
        moveq   #5,%d0
        move.b  %d5,%d1
        bsr     apu_w
        addq.b  #1,0x61(%a4)
        rts
m0c:    bsr     s_tick                          | $A587: random periods for five steps, then five more
        bne.s   m_rts
        tst.b   0x65(%a4)
        bne.s   1f
        move.b  V_EF(%a5),%d5
        or.b    #0xC0,%d5
        moveq   #2,%d0
        move.b  %d5,%d1
        bsr     apu_w
        sub.b   #0x28,%d5
        moveq   #6,%d0
        move.b  %d5,%d1
        bsr     apu_w
1:      addq.b  #1,0x61(%a4)
        move.b  0x61(%a4),%d0
        cmp.b   #5,%d0
        bne.s   2f
        addq.b  #1,0x65(%a4)
        rts
2:      cmp.b   #0x0B,%d0
        bne     m_rts
m_end:  moveq   #0,%d0                          | $A53F
        moveq   #0x10,%d1
        bsr     apu_w
        moveq   #4,%d0
        moveq   #0x10,%d1
        bsr     apu_w
        moveq   #1,%d0
        moveq   #0x7F,%d1
        bsr     apu_w
        moveq   #5,%d0
        moveq   #0x7F,%d1
        bsr     apu_w
        bsr     s_over
        clr.b   0x4A(%a4)
        clr.b   0x4B(%a4)
        addq.b  #1,0x07(%a4)
        rts
