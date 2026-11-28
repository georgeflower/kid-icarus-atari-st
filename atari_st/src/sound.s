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

| a quarter frame: the three envelopes and the triangle's linear counter
apu_q:  lea     V_APU(%a5),%a0
        bsr.s   1f
        lea     V_APU+12(%a5),%a0
        bsr.s   1f
        lea     V_APU+32(%a5),%a0
        bsr.s   1f
        lea     V_APU+24(%a5),%a0
        tst.b   5(%a0)
        beq.s   5f
        moveq   #0x7F,%d0
        and.b   (%a0),%d0
        move.b  %d0,1(%a0)
        bra.s   6f
5:      tst.b   1(%a0)
        beq.s   6f
        subq.b  #1,1(%a0)
6:      tst.b   (%a0)
        bmi.s   7f
        clr.b   5(%a0)
7:      rts
1:      moveq   #15,%d0                         | an envelope
        and.b   (%a0),%d0
        tst.b   5(%a0)
        beq.s   2f
        clr.b   5(%a0)
        move.b  #15,7(%a0)
        move.b  %d0,6(%a0)
        rts
2:      tst.b   6(%a0)
        beq.s   3f
        subq.b  #1,6(%a0)
        rts
3:      move.b  %d0,6(%a0)
        tst.b   7(%a0)
        beq.s   4f
        subq.b  #1,7(%a0)
        rts
4:      btst    #5,(%a0)
        beq.s   7b
        move.b  #15,7(%a0)
        rts

| a half frame: the length counters and the pulse channels' sweeps
apu_h:  lea     V_APU(%a5),%a0
        moveq   #1,%d4                          | (the first channel's sweep takes one more off)
        bsr.s   3f
        lea     V_APU+12(%a5),%a0
        moveq   #0,%d4
        bsr.s   3f
        lea     V_APU+32(%a5),%a0
        tst.b   4(%a0)
        beq.s   1f
        btst    #5,(%a0)
        bne.s   1f
        subq.b  #1,4(%a0)
1:      lea     V_APU+24(%a5),%a0
        tst.b   4(%a0)
        beq.s   2f
        tst.b   (%a0)
        bmi.s   2f
        subq.b  #1,4(%a0)
2:      rts
3:      tst.b   4(%a0)
        beq.s   4f
        btst    #5,(%a0)
        bne.s   4f
        subq.b  #1,4(%a0)
4:      move.b  1(%a0),%d0
        tst.b   8(%a0)
        bne.s   7f
        tst.b   %d0
        bpl.s   7f
        moveq   #7,%d1
        and.b   %d0,%d1
        beq.s   7f
        move.w  2(%a0),%d2
        cmp.w   #8,%d2
        bcs.s   7f
        move.w  %d2,%d3
        lsr.w   %d1,%d3
        btst    #3,%d0
        beq.s   5f
        sub.w   %d3,%d2
        sub.w   %d4,%d2
        bpl.s   6f
        moveq   #0,%d2
        bra.s   6f
5:      add.w   %d3,%d2
        cmp.w   #0x800,%d2
        bcc.s   7f
6:      move.w  %d2,2(%a0)
7:      tst.b   8(%a0)
        beq.s   8f
        tst.b   9(%a0)
        bne.s   8f
        subq.b  #1,8(%a0)
        rts
8:      lsr.b   #4,%d0
        and.b   #7,%d0
        move.b  %d0,8(%a0)
        clr.b   9(%a0)
        rts

| the YM's registers 0-10 from the channels (V_YM), and out
ym_out: lea     V_APU(%a5),%a0
        lea     V_YM(%a5),%a1
        lea     V_YM+8(%a5),%a2
        bsr     ym_pulse
        lea     12(%a0),%a0
        bsr     ym_pulse
        lea     12(%a0),%a0                     | the triangle: twice the period, a fixed level
        moveq   #4,%d5                          | (the mixer: tone C off)
        moveq   #0,%d4
        move.w  2(%a0),%d0
        cmp.w   #2,%d0
        bcs.s   1f
        tst.b   4(%a0)
        beq.s   1f
        tst.b   1(%a0)
        beq.s   1f
        moveq   #0,%d5
        moveq   #11,%d4
1:      addq.w  #1,%d0
        mulu    #18308,%d0
        lsl.l   #3,%d0
        swap    %d0
        cmp.w   #4095,%d0
        bls.s   2f
        move.w  #4095,%d0
2:      move.b  %d0,(%a1)+
        lsr.w   #8,%d0
        move.b  %d0,(%a1)+
        addq.w  #8,%a0                          | the noise
        moveq   #15,%d0
        and.b   1(%a0),%d0
        lea     ym_noise(%pc),%a3
        move.b  0(%a3,%d0.w),(%a1)+
        or.b    #0x38,%d5                       | (noise off on all three)
        tst.b   4(%a0)
        beq.s   4f
        moveq   #15,%d0
        and.b   (%a0),%d0
        btst    #4,(%a0)
        bne.s   3f
        move.b  7(%a0),%d0
3:      move.b  ym_vol-ym_noise(%a3,%d0.w),%d0
        beq.s   4f
        and.b   #0x1F,%d5                       | noise on C
        cmp.b   %d4,%d0
        bls.s   4f
        move.b  %d0,%d4
4:      move.b  %d5,(%a1)+
        move.b  %d4,(%a2)
.ifdef SNDTEST
        move.l  V_TESTP(%a5),%a0                | check build: $FD and the eleven values
        st      (%a0)
        subq.b  #2,(%a0)+
        lea     V_YM(%a5),%a1
        moveq   #10,%d0
5:      move.b  (%a1)+,(%a0)+
        dbra    %d0,5b
        move.l  %a0,V_TESTP(%a5)
.endif
        lea     V_YM(%a5),%a0
        lea     0xffff8800.w,%a1
        moveq   #0,%d0
6:      move.b  %d0,(%a1)
        move.b  (%a0)+,%d1
        cmp.w   #7,%d0
        bne.s   7f
        move.b  (%a1),%d2                       | (the mixer's top bits are the ports' directions: kept)
        and.b   #0xC0,%d2
        or.b    %d2,%d1
7:      move.b  %d1,2(%a1)
        addq.w  #1,%d0
        cmp.w   #11,%d0
        bne.s   6b
        rts
ym_vol: .byte   0,7,9,10,11,12,12,13,13,14,14,14,14,15,15,15    | the NES's level (linear) as the YM's
ym_noise:
        .byte   1,1,1,2,4,7,9,11,14,18,27,31,31,31,31,31        | the NES's noise period as the YM's
| a pulse channel at a0: its period to (a1)+, its level to (a2)+
ym_pulse:
        move.w  2(%a0),%d0
        moveq   #0,%d2
        cmp.w   #8,%d0                          | silent under period 8, or when its sweep would pass $7FF
        bcs.s   3f
        move.b  1(%a0),%d1
        btst    #3,%d1
        bne.s   1f
        and.w   #7,%d1
        move.w  %d0,%d3
        lsr.w   %d1,%d3
        add.w   %d0,%d3
        cmp.w   #0x800,%d3
        bcc.s   3f
1:      tst.b   4(%a0)
        beq.s   3f
        moveq   #15,%d2
        and.b   (%a0),%d2
        btst    #4,(%a0)
        bne.s   2f
        move.b  7(%a0),%d2
2:      move.b  ym_vol(%pc,%d2.w),%d2
3:      move.b  %d2,(%a2)+
        addq.w  #1,%d0
        mulu    #18308,%d0                      | * 2 MHz / 1.79 MHz
        lsl.l   #2,%d0
        swap    %d0
        move.b  %d0,(%a1)+
        lsr.w   #8,%d0
        move.b  %d0,(%a1)+
        rts

| ---- the engine ---------------------------------------------------------------------------------------
| $A006: all still
snd_init:
        lea     V_SREQ(%a5),%a0
        move.w  #(V_SNDEND-V_SREQ)/2-1,%d0
1:      clr.w   (%a0)+
        dbra    %d0,1b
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
        bsr     apu_q                           | ($4017 = $C0: everything clocked once)
        bsr     apu_h
        btst    #0,V_SREQ(%a5)                  | $A2D5: bit 0 of the noise's request: all still
        beq.s   1f
        bsr     s_stop
        bra.s   8f
1:      tst.b   V_SPAUSE(%a5)
        bne     s_pause
        clr.b   0x02(%a4)
        bsr     s_multi                         | $A242 (the noise's effects, $A210: not done yet)
        bsr     s_music                         | $ABE7
8:      clr.l   V_SREQ(%a5)                     | $A2F0
        clr.w   V_SREQ+4(%a5)
9:      bsr     apu_q                           | the frame's other clocks
        bsr     apu_q
        bsr     apu_h
        bsr     apu_q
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
        moveq   #3,%d6
1:      move.w  %d3,%d0
        move.b  0(%a2,%d5.l),%d1
        bsr     apu_w
        addq.l  #1,%d5
        addq.w  #1,%d3
        dbra    %d6,1b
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

| $A242: $0384: the four tunes in its top bits (songs 8-11); its effects, and with none of them the first
| pulse channel's ($A21E), are not done yet
s_multi:
        move.b  V_SREQ+4(%a5),%d0
        beq.s   9f
        bsr.s   s_top
        cmp.w   #4,%d1
        bcc.s   9f
        addq.w  #8,%d1
        bra.s   s_song
9:      rts

| $ABE7: a song to start again ($034F), a song asked for ($0385), or the one playing ($038D) goes on
s_music:
        move.b  0x4F(%a4),%d0
        bne.s   1f
        move.b  V_SREQ+5(%a5),%d0
        bne.s   1f
        tst.b   V_SCON+5(%a5)
        bne     s_play
        rts
1:      bsr.s   s_top
| song d1 (0-7 by $0385's bits from the top, 8-11 $0384's) starts; d0 its request ($AC27-$AC62, $A893)
s_song: move.w  %d1,%d7
        add.w   %d1,%d1
        move.b  #0x7F,0x44(%a4)                 | $A8CF: no sweeps, the two channels' volume registers
        move.b  #0x7F,0x45(%a4)
        move.b  mus_vol(%pc,%d1.w),0x28(%a4)
        move.b  mus_vol+1(%pc,%d1.w),0x29(%a4)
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
        bra.s   s_play
mus_vol:                                        | $ABD7 and $ABB7's routines: the two channels' registers
        .byte   0xF5,0xF6, 0x93,0x96, 0xB4,0xB4, 0x93,0x96, 0xB3,0xB1, 0xB4,0xB4, 0xB4,0xB4, 0xB4,0xB4
        .byte   0xF5,0xF6, 0xF5,0xF6, 0xB4,0xB4, 0xF6,0xF8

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
s_env:  moveq   #0,%d5
        move.b  0x2E(%a4,%d6.w),%d5
        beq.s   9f
        bsr.s   s_back
        move.b  #0x10,%d1
        cmp.b   0x5D(%a4,%d6.w),%d1
        beq.s   3f
        add.w   %d5,%d5
        add.l   #0xAC62,%d5
        moveq   #0,%d0
        move.b  1(%a3,%d5.l),%d0
        lsl.w   #8,%d0
        move.b  0(%a3,%d5.l),%d0
        moveq   #0,%d2
        move.b  0x5B(%a4,%d6.w),%d2
        add.l   %d2,%d0
        move.b  0(%a3,%d0.l),%d1
        cmp.b   #0xFF,%d1
        bne.s   1f
        move.b  0x28(%a4,%d6.w),%d1
        bra.s   4f
1:      cmp.b   #0xF0,%d1
        bne.s   2f
        moveq   #0x10,%d1
        bra.s   4f
2:      move.b  0x28(%a4,%d6.w),%d0
        and.b   #0xF0,%d0
        or.b    %d0,%d1
3:      addq.b  #1,0x5B(%a4,%d6.w)
4:      tst.b   0x4A(%a4,%d6.w)
        bne.s   9f
        move.w  %d6,%d0
        lsl.w   #2,%d0
        bra     apu_w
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
