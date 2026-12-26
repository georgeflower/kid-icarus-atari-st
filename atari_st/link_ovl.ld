/*
 * The play build's link (link.ld is the test and check builds'): as link.ld, but the code that only one
 * part of the game uses is an overlay. ovl_area is a hole of OVL_SIZE bytes in the program where that code
 * was (OVL_SIZE is the largest overlay's size, worked out by a first link with 0); each overlay is linked
 * to run there and its bytes go into a file of its own (the Makefile: objcopy -j), which ovl_load reads
 * in. The hole being in the middle of the code, the overlays reach the rest of it with 16-bit branches.
 * Linked with --no-check-sections: the overlays lie over the hole in .text.
 */
SECTIONS
{
  . = 0;

  .text :
  {
    *(.text.boot)
    *(.data*)
    *(.text)
    ovl_area = .;
    . = . + OVL_SIZE;
    *(.text.late)
    *(.rodata*)
    *(.stack*)
  }

  OVERLAY ovl_area : AT (0x1000000)
  {
    .ovlf { *(.text.ovlf) }
    .ovls { *(.text.ovls) }
    .ovlw { *(.text.ovlw) }
  }

  ASSERT(OVL_SIZE == 0 || (SIZEOF(.ovlf) <= OVL_SIZE && SIZEOF(.ovls) <= OVL_SIZE && SIZEOF(.ovlw) <= OVL_SIZE), "an overlay is larger than the hole")

  /DISCARD/ :
  {
    *(.comment*)
    *(.note*)
    *(.eh_frame*)
  }
}
