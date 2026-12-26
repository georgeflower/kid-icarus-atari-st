| Packs: the packed data of the stages, the fortress and the title (tools/make_w1.py: add_pack). The play
| build (--defsym DISKDATA=1, the Makefile's own) keeps them as files in the disk's folder DATA. A stage's
| pack, the title's and the fortress's are read into the scroll buffers' memory, which is free then (the
| picture is made black first, and everything in the buffers is drawn again after the unpacking), so they
| cost no memory of their own. Two things have to stay while the picture is in use and go into the pack
| buffer (V_PACKB, PACKSIZE bytes above the save slots): World 2's or 3's rooms (pack 8, 16, kept until something
| else is put there) and the fortress's rooms (fort_start copies its pack's first part there).
| Other builds (the tests') keep the packs in the program.
| A file is read by GEMDOS with the system's own VBL routine back (its floppy code counts on it); the
| keyboard stays ours, so the pad is right when the game goes on. With the file missing the game ends
| and says which (leave_super).
| d0.w = a pack's number (0-2 World 1's stages, 3 its fortress, 4-6 World 2's stages, 7 the title, 8 World
| 2's rooms, 9 World 2's fortress, 10-11 and 15 the worlds' pictures, 12-14 World 3's stages, 16 its
| rooms, 17 its fortress, 18 the entry screen, 19 the fortress's code, 20 the sky stage, 21 sky enemies'
| pictures, 22 the sky's code, 23 the pause screen, 24 the ending's movie, 25 the credits, 26 World 2's
| enemies' code) -> a0 = its
| bytes, a2 = their end.
| Uses d0, d1.
| d0.w = an overlay's pack (19 the fortress's code, 22 the sky's, 26 World 2's enemies): unless there already, read and unpacked into
| ovl_area (link_ovl.ld). Only the play build has overlays; elsewhere their code is in the program.
ovl_load:
.ifdef DISKDATA
        cmp.w   V_OVL(%a5),%d0
        beq.s   9f
        move.w  %d0,-(%sp)
        move.w  #-1,V_OVL(%a5)
        bsr.s   pack_get
        lea     ovl_area(%pc),%a1
        bsr     lz_unpack
        move.w  (%sp)+,V_OVL(%a5)
9:
.endif
        rts

pack_get:
.ifndef DISKDATA
        far     stage_table,%a0
        add.l   #pack_tab-stage_table,%a0
        lsl.w   #3,%d0
        move.l  %a0,%a2
        add.l   4(%a0,%d0.w),%a2
        add.l   0(%a0,%d0.w),%a0
        rts
.else
        movem.l %d2-%d7/%a1/%a3-%a6,-(%sp)
        move.w  %d0,%d7
        cmp.w   #8,%d7
        beq.s   1f
        cmp.w   #16,%d7                         | (World 3's rooms too)
        beq.s   1f
        bsr     all_black_far                   | into the scroll buffers' memory
        move.l  V_BUF(%a5),%a3
        move.l  #BUFSIZE,%d4                    | (a scroll buffer)
        bsr.s   pack_read
        move.l  V_BUF(%a5),%a0
        bra.s   9f
1:      cmp.w   V_PACKN(%a5),%d7                | World 2's rooms: into the pack buffer, if not there
        beq.s   2f
        move.w  #-1,V_PACKN(%a5)
        move.l  V_PACKB(%a5),%a3
        move.l  #PACKSIZE,%d4
        bsr.s   pack_read
        move.l  %d5,V_PACKE(%a5)
        move.w  %d7,V_PACKN(%a5)
2:      move.l  V_PACKE(%a5),%d5
        move.l  V_PACKB(%a5),%a0
9:      move.l  %d5,%a2
        movem.l (%sp)+,%d2-%d7/%a1/%a3-%a6
        rts

| pack d7's file read to a3 (d4.l bytes at most) -> d5 = its end
pack_read:
        bsr     tos_on
        far     stage_table,%a0
        add.l   #pack_names-stage_table,%a0
        move.w  %d7,%d0
        mulu    #20,%d0
        add.l   %d0,%a0
        clr.w   -(%sp)
        move.l  %a0,-(%sp)
        move.w  #0x3D,-(%sp)                    | Fopen, to read
        trap    #1
        addq.l  #8,%sp
        move.l  %d0,%d6
        bmi.s   7f
        move.l  %a3,-(%sp)
        move.l  %d4,-(%sp)
        move.w  %d6,-(%sp)
        move.w  #0x3F,-(%sp)                    | Fread
        trap    #1
        lea     12(%sp),%sp
        move.l  %d0,%d5
        move.w  %d6,-(%sp)
        move.w  #0x3E,-(%sp)                    | Fclose
        trap    #1
        addq.l  #4,%sp
        tst.l   %d5
        ble.s   7f
        add.l   %a3,%d5
        bra     tos_off
7:      bsr     tos_off                         | no such file: the game ends and says so
        addq.w  #1,%d7
        move.w  %d7,V_DERR(%a5)
        bra     leave_far

| the system's VBL routine back for a disk access, the sound chip's three levels down (nothing plays on)
tos_on: move.w  #0x2700,%sr
        move.l  V_OLDVEC(%a5),0x70.w
        lea     0xffff8800.w,%a0
        lea     V_YM(%a5),%a1                   | (what the engine thinks the chip holds)
        moveq   #8,%d0
1:      move.b  %d0,(%a0)
        clr.b   2(%a0)
        clr.b   0(%a1,%d0.w)
        addq.w  #1,%d0
        cmp.w   #11,%d0
        bne.s   1b
        move.w  #0x2300,%sr
        rts
| and ours again; the drives are deselected, as the system's routine would have done in time
tos_off:
        move.w  #0x2700,%sr
        lea     0xffff8800.w,%a0
        move.b  #14,(%a0)
        move.b  (%a0),%d0
        or.b    #6,%d0
        move.b  %d0,2(%a0)
        lea     vbl_handler(%pc),%a0
        move.l  %a0,0x70.w
        move.w  #0x2300,%sr
        move.w  V_VBL(%a5),V_LASTVBL(%a5)
        rts
.endif
