| Test build only (make test): the pad comes from a script, and each frame's Pit x, y, camera and pose
| go to C:\PITLOG.BIN when the script ends. tools/pit_test.py compares it with the NES.
T_PTR   = 0
T_LEFT  = 4
T_BUT   = 6
T_FRAME = 8
T_PREV  = 10

test_pad:
        lea     test_vars(%pc),%a4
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

test_init:
        lea     test_vars(%pc),%a4
        lea     test_input(%pc),%a0
        move.l  %a0,T_PTR(%a4)
        clr.w   T_LEFT(%a4)
        clr.w   T_FRAME(%a4)
        clr.w   T_PREV(%a4)
        rts

| Z clear when the script has ended
test_log:
        lea     test_vars(%pc),%a4
        lea     test_buf(%pc),%a0
        move.w  T_FRAME(%a4),%d0
        cmp.w   #TEST_FRAMES,%d0
        bcc.s   9f
        mulu    #16,%d0
        add.l   %d0,%a0
        move.w  V_PX(%a5),(%a0)+
        move.w  V_PY(%a5),(%a0)+
        move.w  V_CAM(%a5),(%a0)+
        move.w  V_VBL(%a5),(%a0)+               | frames that took too long
        move.l  V_ARR(%a5),(%a0)+               | the arrows: y, flags, range, x
        move.l  V_ARR+4(%a5),(%a0)+
        addq.w  #1,T_FRAME(%a4)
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
        pea     test_buf(%pc)
        lea     test_vars(%pc),%a4
        move.w  T_FRAME(%a4),%d0
        ext.l   %d0
        lsl.l   #4,%d0
        move.l  %d0,-(%sp)
        move.w  %d7,-(%sp)
        move.w  #0x40,-(%sp)                    | Fwrite
        trap    #1
        lea     12(%sp),%sp
        move.w  %d7,-(%sp)
        move.w  #0x3E,-(%sp)                    | Fclose
        trap    #1
        addq.l  #4,%sp
9:      rts
test_name:
        .asciz  "C:\\PITLOG.BIN"
        .even

        .data
test_vars:      .space  16
test_buf:       .space  TEST_FRAMES*16
        .text
