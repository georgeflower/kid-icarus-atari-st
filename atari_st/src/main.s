| Kid Icarus for the Atari ST - World 1, stage 1-1: the vertical scrolling and Pit's movement.
|
| The program runs at 60 Hz, one NES frame per VBL. The NES's 256-pixel-wide picture sits in the middle of
| the ST's 320; the ST shows 200 of the NES's 240 lines (NES lines 32-231), and the margins hold the status.
|
| Scrolling. The STFM has no fine scroll: the screen address moves in steps of 256 bytes, which is 8 lines
| of 160 bytes. So the stage is kept in four buffers, each a ring of 200 lines (plus a copy of the first
| 192 lines after the end, so any window of 200 lines is one piece of memory). Buffer k holds world line
| w at ring slot (w - 2k) mod 200, so every even top line has a buffer where the window starts on a slot
| that is a multiple of 8. The camera moves at most one line a frame (the NES rule), the display follows
| in steps of two lines, and only the two new lines are drawn into each buffer.
|
| Pit and the status are drawn into the buffer that is about to be shown; what they covered in the buffer
| shown before is put back after the next VBL, when that buffer is no longer on screen.
|
| Everything Pit does follows the NES code (fixed bank $CD31-$D313 and bank 2 $9411): the same seven map
| samples, speeds, platform and wall rules and the camera rule. Not yet: shooting, ice, enemies, doors.
|
| The code is position-independent (PC-relative); a5 points at the variables all the time.

        .include "w1.s"
.ifdef TEST
        .section .rodata                        | after w1.s (its length varies with the script)
        .include "test_input.s"
.endif

.ifdef STE
| The STE's lines are 168 bytes: its fine scroll ($FF8265) shows a line from a pixel 0-15 on and then
| reads 8 bytes more, so the sideways stages move a pixel at a time; with no fine scroll the 8 bytes are
| passed over ($FF820F = 4 words). Both are set in the VBL from V_HSC.
LINE            = 168
.else
LINE            = 160
.endif
RING            = 200                   | lines in a ring
.ifdef STE
| The STE starts the picture at any line ($FF820D), so the upright stages move a line at a time: a window
| may start at any ring line, and the copy after the ring is of all 200 (render_line).
BUFLINES        = 400
.else
BUFLINES        = 392                   | ring plus the copy of its first 192 lines
.endif
BUFSIZE         = BUFLINES*LINE         | 62720 = 245 * 256
VIEW_TOP        = 32                    | first NES line the ST shows
PF              = 16                    | byte offset of the playfield in a line (two 16-pixel groups)
PIT_LINES       = 25
| The sideways stages (world2.s): eight buffers of one picture each, 123 * 256 bytes apart, so that their
| last 512 bytes (in the black bar under the picture) are the next one's first.
| W2FINE (a check build's option, 1 MB only): sixteen buffers a pixel apart, the view a pixel at a time
| as the NES's. Tried: every frame then shows a new buffer, and the crowded scenes lose many more frames
| (w2_frog 25 of 632, the sky 60 of 968, even with the blitter), so the machines keep two-pixel steps.
.ifdef W2FINE
W2BUFS          = 16
W2PX            = 1
.else
W2BUFS          = 8
W2PX            = 2                             | pixels between one buffer and the next
.endif
.ifdef STE
W2STRIDE        = 196*LINE                      | (any address will do: the bars still overlap)
.else
W2STRIDE        = 123*256
.endif
.ifdef W2FINE
BUFTOTAL        = 15*W2STRIDE+200*LINE          | 504320: more than the four rings
.else
.ifdef STE
BUFTOTAL        = 4*BUFSIZE                     | 268800: more than the eight sideways windows
.else
BUFTOTAL        = 7*W2STRIDE+200*LINE           | 252416: more than the four rings (4 * BUFSIZE = 250880)
.endif
.endif

| variables (offsets from a5)
V_VBL           = 0                     | .w  VBL counter (the VBL handler adds one)
V_BUF           = 2                     | .l  first buffer (256-byte aligned)
V_CAM           = 6                     | .w  NES camera: world line at the top of the NES picture
V_DISP          = 8                     | .w  world line at the top of the ST picture (even)
V_K             = 10                    | .w  buffer on screen
V_OLDK          = 12                    | .w  buffer on screen the frame before
V_PX            = 14                    | .w  Pit x (0-255)
V_PY            = 16                    | .w  Pit y (0-255, NES screen)
V_XS            = 18                    | .w  x speed (signed byte in the low byte), $1C
V_YS            = 20                    | .w  y speed, $1D
V_ST            = 22                    | .w  $1E: 0 on the ground, $80 in the air, $40 dropping through
V_POSE          = 24                    | .w  pose drawn
V_FC            = 26                    | .w  frame counter ($14)
V_HELD          = 28                    | .w  pad held, NES bits: 0 right, 1 left, 2 down, 3 up, 6 B, 7 A
V_NEW           = 30                    | .w  pad pressed this frame
V_JOY           = 32                    | .w  last joystick byte from the IKBD
V_SKIP          = 34                    | .w  IKBD packet bytes still to skip
V_JOYNEXT       = 36                    | .w  next IKBD byte is the joystick's
V_SAMP          = 38                    | 7 bytes: map samples $04D3-$04D9 (D3 at +0 ... D9 at +6)
V_PEND          = 46                    | .w  buffer with lines still to draw (-1 none)
V_PENDW         = 48                    | .w  first of the two pending world lines
V_SCR           = 50                    | 8 bytes: where Pit's right half goes when it is off the edge
V_AW            = 58                    | .w  arrow_wait ($1F), low byte
V_ARR           = 60                    | 2 arrows of 4 bytes, as $0738/$073C: y, flags, range, x
V_HSHIFT        = 68                    | .w  Pit's head shift in the air ($D027): -2, 0, +2
V_WIN           = 70                    | .l  window of the buffer being drawn
V_AIM           = 74                    | .w  up means aiming (fire was held when up was pushed)
V_UPPREV        = 76                    | .w  up held last frame
V_MENUPREV      = 78                    | .w  Esc or Tab held last frame
V_OLDVEC        = 98                    | .l VBL, .l ACIA
V_OLDBASE       = 106                   | .l  screen address before
V_OLDRES        = 110                   | .w  resolution and sync before
V_OLDPAL        = 112                   | 16 .w
V_KEYS          = 144                  | 128 bytes: key down
V_EN            = 272                   | 4 walkers of 8 bytes, as $07C0-$07DF: y, flags, target, x, vx, vy
V_TYPECNT       = 304                   | .w  $40: last enemy type given to the slots and how often (low 3 bits)
V_INV           = 306                   | .w  $0728: Pit can't be hurt while it counts down
V_HEALTH        = 308                   | .w  $A6: Pit's health
V_HEARTS        = 310                   | .w  $014A: hearts (0-999)
V_SCROLLED      = 312                   | .w  $27: 1 when the camera moved this frame
V_HUDVAL        = 314                   | .w  hearts shown in the status
V_ESAMP         = 316                   | 4 bytes: an enemy's map samples D3, D4, D5, D6
V_ESPR          = 320                   | 4 walkers: top picture, bottom picture ($FF none), top x, bottom x
V_PITDEAD       = 336                   | .w  Pit's health ran out
V_LASTVBL       = 80                    | .w  VBL count when the frame began
V_SAVEP         = 338                   | .l  save slots (above the screen buffers): two areas of SLOTS, V_AREA says whose
V_TESTP         = 342                   | .l  the test build's log (after the save slots)
SLOTS           = 41                    | 0-1 Pit, 2-3 arrows, 4-11 walkers, 12-14 jumper, 15-17 flames, 18-25 flock, 26-33 second group, 34-36 its jumper, 37 shot, 38-39 crystals, 40 the stage's item
SLOT            = 6+(PIT_LINES-8)*16    | .w lines, .l address, the lines (16 bytes each); the largest is Pit's body
V_STAGE         = 346                   | .w  0-2: stage 1-1 to 1-3
V_SPAL          = 348                   | the stage (copied from stage_table): .l palette
V_SMT           = 352                   | .l  blocks
V_SGFX          = 356                   | .l  map of blocks
V_SCOLL         = 360                   | .l  map numbers (collision)
V_STYPES        = 364                   | .l  enemy type per screen
V_SROWS         = 368                   | .w  rows
V_SCAM0         = 370                   | .w  the camera at the start
V_SLINES        = 372                   | .w  rows * 16
V_NEXT          = 374                   | .w  1: Pit went through the exit door
V_SJUMP         = 376                   | .l  the jumper's places per screen (copied with the stage)
V_JPOSE         = 380                   | .w  the jumper's pose ($20-$27), -1 none
V_FLK           = 382                   | the flock: 4 x 8 bytes, as $07A0-$07BF
V_FSPR          = 414                   | its pictures, 4 bytes each as V_ESPR
V_GSPR          = 430                   | .l  draw_group: pictures
V_GOBJ          = 434                   | .l  draw_group: objects
V_GSAVE         = 438                   | .w  draw_group: first save slot
V_STYPE2        = 440                   | .l  the second group's type per screen ($7CD0)
V_G2            = 444                   | the second group: 4 x 16 bytes, as $0760-$079F
V_G2PIC         = 508                   | its pictures: 4 x 4 bytes as V_ESPR ($FE: a 16 x 16 picture, pose next)
V_TYPECNT2      = 524                   | .w  its type counter ($41, $DCD5)
V_GSTEP         = 526                   | .w  draw_group: bytes from one object to the next
V_RNG           = 530                   | .w  the random byte $26 (low byte)
V_JSLOT         = 532                   | .l  the jumper being run: its slot
V_JPRB          = 536                   | .l  its first probe (the second 4 bytes on)
V_JPP           = 540                   | .l  its pose word
V_JPOSE2        = 544                   | .w  the second group's jumper's pose, -1 none
V_JSAVE         = 546                   | .w  draw_jumper: first save slot
V_SJUMP2        = 548                   | .l  the second group's jumper places per screen ($7D05)
V_JADDR         = 552                   | .w  the jumper being run: its slot's NES address
V_SHOT          = 554                   | the pop-up's shot, as $07F0: y, flags, direction, x
V_SHOTPIC       = 558                   | .w  its picture in spr8_gfx, -1 none
V_HUDHP         = 560                   | .w  health shown in the status
V_MSEL          = 562                   | .w  the menu's line: 0 START, 1 CONTINUE
V_MPREV         = 564                   | .w  up/down held last frame in the menu
V_SCORE         = 568                   | 3 bytes, low first ($0131)
V_SKILL         = 571                   | 3 bytes ($0134)
V_TSCORE        = 574                   | 3 bytes: total_score ($0144)
V_TSKILL        = 577                   | 3 bytes: total_skill ($0147)
V_BARS          = 580                   | .w  health containers ($AA)
V_CCAM          = 582                   | .w  the corridor: the camera before it
V_CTEST         = 586                   | .w  the corridor check build's frames
V_CS            = 588                   | .b  the corridor's state ($0724)
V_CT            = 589                   | .b  the tally's next step ($0760)
V_C61           = 590                   | .b  the step running ($0761)
V_C62           = 591                   | .b  ($0762)
V_C63           = 592                   | .b  ($0763)
V_C66           = 593                   | .b  the chunk ($0766)
V_C67           = 594                   | .b  the containers worked out ($0767)
V_DOOR          = 596                   | .w  the chamber door Pit went in ($3B), 0 none
V_RCAM          = 598                   | .w  the camera, Pit's y and x before it ($04DA-$04DF)
V_RPY           = 600
V_RPX           = 602
V_ITEMS         = 604                   | .b x4: bottles ($0151: count, $40 the barrel), feathers ($0150),
                                        | hammers, the card ($014E)
V_EF            = 608                   | .w  the sound code's random bits $EF, $F0 (bank 4 $A25F)
V_RSTATE        = 610                   | .w  a chamber's state ($3A: 8 the room, 9 the god, 10 the end)
V_RTIME         = 612                   | .w  its timer ($0724)
V_POTS          = 614                   | 8 x 8 bytes: the treasure chamber's pots (chamber.s)
V_RHUD          = 682                   | .w x2: the status drawn in room buffers 0 and 1 (hearts, health)
V_LPIC          = 686                   | 8 x 4: the enemies' chamber's pictures
V_LAIR          = 718                   | 8 x 16: its enemies
V_FLY           = 846                   | .w  $A7: the feather's flight, frames left
V_TXS           = 848                   | .w  the chambers' text (shop.s): the script ($04E2)
V_TXC           = 850                   | .w  its frame counter ($04E3)
V_TXI           = 852                   | .w  its place in the script ($04E4)
V_TXN           = 854                   | .w  $04E5
V_TXM           = 856                   | .w  $04E6
V_TXA           = 858                   | .w  the name table address of the last character ($0105)
V_TXG           = 860                   | 96: the text on NES rows 6, 8 and 14 (32 places each, -1 none)
V_TXD           = 956                   | 2 x 96: what room buffers 0 and 1 show of it
V_SHOPK         = 1148                  | .w  the kind of shop ($04EB: 0-2 the shop, 5 the black market)
V_PIDX          = 1150                  | .w  its row of prices ($04EC)
V_CREDIT        = 1152                  | .w  bought on credit ($04ED)
V_SITEMS        = 1154                  | 4: its three items ($04EE)
V_SPRICE        = 1158                  | 4: their prices, tens as two digits ($04F1)
V_H70           = 1162                  | .b  haggling: $70
V_H71           = 1163                  | .b  haggled this visit ($71)
V_SPIC          = 1164                  | 4: pictures of the keeper and the items (shop_gfx), -1 none
V_DEBT          = 1168                  | .w  card_debt ($014C)
V_WEAP          = 1170                  | 4: weapon_state ($013E, 3 bytes)
V_TORCH         = 1174                  | .b  have_torch ($013A)
V_PENCIL        = 1175                  | .b  have_pencil ($013B)
V_STR           = 1176                  | .w  strength ($0152)
V_R726          = 1178                  | .w  a chamber's second timer ($0726)
V_P2            = 1180                  | .w  the second pad's A and B held (the H key: haggling)
V_GIFT          = 1182                  | .w  the god's chamber: a gift this visit ($0727)
V_GOT           = 1184                  | .b  the gift taken in this world ($0137)
V_WKIND         = 1186                  | 4: the weapons' list ($0141, 3 places)
V_WON           = 1190                  | .b  weapons_on ($A5): a bit per working weapon
V_DRAWC         = 1194                  | .w  beam lines the last drawing on the shown buffer took
V_FLM           = 1196                  | 2 flames of 4 bytes, as $0740/$0744 (the fire arrows): y, flags, turn, x
V_CRY           = 1204                  | 2 crystals of 4 bytes, as $0748/$074C: y, flags, step, x
V_DUMMY         = 1212                  | 4: where a crystal's hit "removes" nothing
V_BANDS         = 1216                  | .l  the bands of lines the sprites covered the frame before
V_SNAP          = 1220                  | 28: the record at the stage's start ($0157-$016F, $0170, $0171)
V_PWC           = 1248                  | .w  "ENTER SACRED WORDS": the grid's cursor ($0703, 0-63)
V_PWP           = 1250                  | .w  the place typed next ($0702, 0-23)
V_PWR           = 1252                  | .w  buttons pressed or repeated this frame ($0709)
V_PWH           = 1254                  | .w  the buttons being repeated ($0708)
V_PWN           = 1256                  | .w  the repeat counter ($070A)
V_PWB           = 1258                  | .w  the blink counter ($070B)
V_PWV           = 1260                  | .w  the blink state ($0700)
V_PWPREV        = 1262                  | .w  buttons held the frame before
V_PWCH          = 1264                  | 24: the characters typed ($6031)
V_TU            = 1288                  | .w  the title: lines scrolled (mod 2400; the ST shows it when even)
V_TS            = 1290                  | .w  the NES's scroll, 0-479 (name table 2 from 240)
V_TFC           = 1292                  | .w  its frame counter ($14/$15)
V_TPREV         = 1294                  | .w  fire held the frame before
V_ROOM          = 1296                  | .w  the fortress: the room ($46, 8 a row)
V_FDIR          = 1298                  | .w  the way Pit left the last room ($47: 0 the start, 1 down, 2 left, 3 up, 4 right)
V_FSTATE        = 1300                  | .w  $3A & 15: 2 going out, 3 the next room, 4, 5 in the room
V_FT            = 1302                  | .w  $0724: the frames of going out
V_FPST          = 1304                  | .w  Pit's own state ($0721 & 15): 1, 3 up through the top, 4 down
                                        |     through the floor, 5 coming in from the top, 6 from the bottom
V_FPT           = 1306                  | .w  $0724,x ($0704+$20): frames before climbing
V_ETAB          = 1308                  | .l  hearts left (16 by type / 8), damage (16), hit points (16): the
                                        |     stages' tables or the fortress's ($7232, $7243, $7221)
V_FPIC          = 1312                  | .l  the fortress: its enemies' pictures (in stage_buf)
V_FKIND         = 1316                  | .w  the fortress: the room's byte of $712F (enemies, places)
V_JAR           = 1318                  | .w  the fortress: where the snakes come from ($04E0 y, $04E1 x; y 0 none)
V_EGG           = 1320                  | .w  Pit is an eggplant ($6F): no shooting, until the hospital
V_BOFF          = 1322                  | 4 .w: lines added to a buffer's world lines (0; the fortress's second
                                        |     buffer -2, so that two buffers show the same room: fort_show)
V_PRIS          = 1330                  | .w  the fortress: sprites are put back from a clean copy of the room
V_PWIN          = 1332                  | .l  that copy's window (buffer 1); no saving under the sprites then
V_FLAY          = 1336                  | .w  the fortress: the room's layout byte ($15 the hospital, $16 a shop)
V_HAM           = 1338                  | .w  the hammer is in hand ($3C)
V_CENT          = 1340                  | .w  centurions freed ($0156)
V_FRD           = 1342                  | .w  buffers still to get the map row V_FRDROW drawn again (a statue gone)
V_FRDROW        = 1344                  | .w
V_MAPO          = 1346                  | .b x2: the map lying in the room ($0750: y, x; y 0: not there)
V_MAPT          = 1348                  | .b  the map has been taken from its room ($71BB = $FF)
V_HAVEMAP       = 1349                  | .b  $013D: Pit has the fortress's map
V_BOSSHP        = 1350                  | .w  the boss's health ($6B)
V_FST           = 1352                  | 4 .l: the status row shown in the three buffers and the clean copy
V_FSTT          = 1368                  | 4 bytes: a number's text
V_FHUD          = 1372                  | 3 .w: the margin's status shown in the three buffers (hearts, health)
V_SLOFF         = 1378                  | .w  added to a save slot's address: the fortress's third buffer keeps
                                        |     its records (lines, address) 8 bytes into the first area's slots
V_TXD3          = 1380                  | 96: what the fortress's third buffer shows of the text
V_CARR          = 1476                  | the boss room: the three centurions' arrows, as $0740-$074B
V_BPIC          = 1488                  | .w  the boss's picture: 0-3 his poses, 4 the treasure, -1 none
V_BPY           = 1490                  | .b  where it is shown: y,
V_BPX           = 1491                  | .b  x
V_BDP           = 1492                  | .w  his burst: rounds left ($0174)
V_BDR           = 1494                  | 2 .w: its two radii, 8.8 ($0712/$0715, $0716/$0719 of his slot)
V_BDM           = 1498                  | .b  the pieces out ($070E)
V_BDPC          = 1500                  | 8 x 2: the pieces' y, x
V_BDD           = 1516                  | 8 x 2: as they are shown
V_CPIC          = 1532                  | 3 x 4: the centurions' pictures (14-17 flying, 1 struck, $FF none), y, x
V_FBP           = 1544                  | 3 x 4: the fireballs shown (0, $FF none), y, x
V_FSH           = 1556                  | .w  the fortress's shop: 0 the welcome ($3A's 5), 1 the shop (6)
V_SREQ          = 1582                  | 6: sounds asked for ($0380-$0385: sound.s), cleared each frame
V_SCON          = 1588                  | 6: the sounds going on ($0388-$038D)
V_SPAUSE        = 1594                  | .b  the game is paused ($DF)
V_S300          = 1596                  | 112: the sound engine's RAM $0300-$036F
V_APU           = 1708                  | 40: the NES's sound channels (sound.s)
V_YM            = 1748                  | 12: the YM's registers 0-10 as last set
V_YMC           = 1760                  | .w x3: the NES periods the YM's three were worked out from
V_SENV          = 1766                  | .l x2: the song's two envelope tables ($AC64's), where they are
V_SNDEND        = 1774
V_UNP           = 1774                  | .l  the pause screen's data, unpacked into a buffer not shown
V_VISIT         = 1574                  | 8: the fortress's rooms come into with the pencil, a bit a room
V_TV            = 1558                  | 16: the test build's own (test.s; in here, as code past 32 KB
                                        |     cannot reach .data with a PC-relative operand)
V_SORT          = 1778                  | .w  draw_sprite keeps the sprites for ds_flush (drawing on the screen shown)
V_QN            = 1780                  | .w  how many are kept
V_QH            = 1782                  | .b x25: per band of 8 lines the first kept sprite + 1 (0: none); .b $FF
V_Q             = 1808                  | SLOTS x 16: picture.l, x.w, line.w, lines.w, slot.b, the next + 1 .b
V_ORD           = 2448                  | per save area: .w bytes used, SLOTS x .l: the slots in the order drawn
ORDSIZE         = 2+4*SLOTS
V_HUDA0         = 2448+2*ORDSIZE        | 8 .l: where the status is drawn, per buffer (0 none)
V_W2            = V_HUDA0+32            | .w  a sideways stage (world2.s)
V_CX            = V_W2+2                | .w  its camera: the world x at the NES picture's left ($1B:$FE - $100)
V_CXMAX         = V_W2+4                | .w  where the camera stops: the last screen
V_DX            = V_W2+6                | .w  the world x the ST shows (even)
V_XOFF          = V_W2+8                | .w  V_CX - V_DX: added to every sprite's x
V_CLIPT         = V_W2+10               | .w  sprites are cut to the picture's lines: its first (0; 4 sideways)
V_CLIPB         = V_W2+12               | .w  and the line after its last (200; 196)
V_WCOLS         = V_W2+14               | .w  columns of blocks in the stage
V_WMAP          = V_W2+16               | .l  the map of blocks, 16 bytes a column
V_WBLK          = V_W2+20               | .l  the blocks' pictures
V_WMT           = V_W2+24               | .l  block -> metatile (the map numbers)
V_WCOL0         = V_W2+28               | 8 .w: per buffer, the column of blocks at its left edge
V_WROW0         = V_W2+44               | 8 .w: rows done of the step a buffer is making
V_WDIFF         = V_W2+60               | 12 x 64: per row shown, a bit a column: its block is not the next's
V_WHUD0         = V_WDIFF+12*64         | 8 .l: the status each buffer shows (hearts, health)
V_WHUD          = V_WHUD0
V_PACKN         = V_WHUD+32             | .w  the pack in the pack buffer, -1: none (disk.s)
V_DERR          = V_WHUD+34             | .w  a pack's number + 1: its file was not found
V_PACKB         = V_WHUD+36             | .l  the pack buffer; .l the end of the pack in it
V_PACKE         = V_WHUD+40
V_FPACK         = V_WHUD+44             | .l  the fortress's pack: its rooms' table first
V_WDOORS        = V_WHUD+48             | .l  a sideways stage's list of chamber doors
V_RW2           = V_WHUD+52             | .w  the chamber was entered from a sideways stage
V_AREA0         = V_WHUD+54             | .b x8: the save area (0, 1) of each buffer's sprites
V_WTYPES        = V_WHUD+62             | .l  a sideways stage's enemy types by screen: the walkers', the group's
V_ITEM          = V_WHUD+66             | the stage's item ($0750): y, flags ($80 waiting, $81 there), kind, x
V_ITEMI         = V_WHUD+70             | .w  $A1: the next entry of its table
V_HAMT          = V_WHUD+72             | .w  $3E: the harp's timer; while it runs enemies are hammers
V_ITEMPIC       = V_WHUD+74             | .w  the item's picture (-1: none)
V_LASTSCR       = V_WHUD+76             | .w  the screen the camera was in the frame before (-1: none yet)
V_FNUM          = V_WHUD+78             | .w  which fortress: 0 World 1's, 1 World 2's (V_STAGE is 3 in both)
V_FTR           = V_WHUD+80             | .l  the treasure's picture from V_FPIC (then a centurion struck)
V_FBOSSRM       = V_WHUD+84             | .w  the boss's room ($CBC8: $37, $2E)
V_H2            = V_WHUD+86             | 16: World 2's boss's head, as $0750-$075F (his body: V_LAIR+$40-$77)
V_B2HP          = V_WHUD+102            | .w  the head's picture shown (0-3, -1 none), then its y, x
V_B2HY          = V_WHUD+104            | .b
V_B2HX          = V_WHUD+105            | .b
V_B2P           = V_WHUD+106            | 12 x 2: the body's pieces as shown (y, x; y $F0 and more: none)
V_FBD           = V_WHUD+130            | .l  the burst's piece's picture from V_FPIC
V_PICN          = V_WHUD+134            | .w  the world whose pictures are in wpics, -1: none (pics_load)
V_W3            = V_WHUD+136            | .w  1: World 3 (its stages are 0-2, with World 1's code and World 3's tables)
V_RINGC         = V_WHUD+138            | .w  the camera V_RINGE was worked out for (sample_at)
V_RINGE         = V_WHUD+140            | .w  the line where the NES's two screens of map end (sample_at)
V_BIGP          = V_WHUD+142            | .b  the big flyer's picture this frame (World 3, w3enemy.s)
V_OVL           = V_WHUD+144            | .w  the overlay in ovl_area (19 fortress, 22 sky), -1: none (ovl_load)
V_SKYKILL       = V_WHUD+146            | .b  sky-world enemies defeated ($C9)
V_SKYSTATE      = V_WHUD+147            | .b  sky boss state ($81)
V_SKYHP         = V_WHUD+148            | 2 bytes: boss slot flags/target ($07C5-$07C6)
V_SKYEND        = V_WHUD+150            | .b  sky-world completion flag ($AB)
V_SKYSC         = V_WHUD+152            | .w  sky's cumulative screen index across its loop
V_SKYMODE       = V_WHUD+154            | .b  sky-world runtime mode
V_SKYTOP        = V_WHUD+162            | .b  sky steering bounds (shares V_CLINE with the text scratch)
V_SKYBOT        = V_WHUD+163            | .b
V_CLINE         = V_WHUD+162            | 8-byte scratch line shared by corridor and password text
V_SKYOBJ        = V_CLINE+8             | 128 bytes: contiguous mirror of NES $0760-$07DF during the boss
V_SKYBOSS       = V_SKYOBJ+0x64         | 8 bytes: boss object ($07C4-$07CB)
V_SKYREADY      = V_SKYOBJ+128          | .b  the boss RAM mirror has been loaded
V_WINR          = V_SKYREADY+2          | .w  the ring line of buffer V_K's window's first line (upright stages)
V_DPH           = V_SKYREADY+4          | .w  restore_sprites, upright stages: ring lines from the buffer put back to
V_DLT           = V_SKYREADY+6          | .l  its clean source buffer, and the bytes from a line to the same in it
V_OAB           = V_SKYREADY+10         | .l  stage_sprites: the save area of the sprites to take off
V_ON            = V_SKYREADY+14         | .w  they are listed by band (V_OHA) and taken off as the drawing comes down
V_ODLT          = V_SKYREADY+16         | .l  from V_QH to their lists (ds_flush)
V_OHA           = V_SKYREADY+20         | .b 2 x 32: per save area and band of 8 lines its first sprite + 1 (0: none),
                                        |     the rest linked through the slots' byte 8 (ds_now, upright stages);
                                        |     bands 25-31 stay empty
V_OHL           = V_SKYREADY+84         | .l  the old sprites' lists (ds_flush)
V_OHP           = V_SKYREADY+88         | .l  the lists the sprites drawn now go into (ds_now)
V_FPRE          = V_SKYREADY+92         | .w  the fortress: the next room's picture made while Pit goes out
                                        |     (fortmore.s, fort_pre: a step a frame; -1 done)
V_FPX           = V_SKYREADY+94         | .w  the buffer shown meanwhile
V_HSC           = V_SKYREADY+96         | .b .b the STE's line offset ($FF820F: 4, or 0 with a fine scroll) and
                                        |     fine scroll ($FF8265), written in the VBL
V_EDGE          = V_SKYREADY+98         | .b x8 the STE: a sideways buffer's edges made for its fine scroll (world2.s)
V_HUDSH         = V_SKYREADY+106        | .b x8 the STE: its status shifted a pixel right
V_LATE          = V_SKYREADY+114        | .w  an upright stage: the bands above this one are drawn after the logic
                                        |     (behind the beam, ds_late); 0: none
V_OLIM          = V_SKYREADY+116        | .l  ds_pass: the end of the old sprites' lists it takes off
V_DEFER         = V_SKYREADY+120        | .w  show put off the last scroll step (too late in the frame for its sprites)
V_PENDN         = V_SKYREADY+122        | .w  how many pending world lines (V_PENDW on)
V_RBHON         = V_SKYREADY+124        | .w  a chamber of World 1 or 3: Pit behind the room's picture (bh_room)
V_BHKL          = V_SKYREADY+126        | .w  bh_draw: the key's line of the picture being drawn
V_BHKP          = V_SKYREADY+128        | .l  its key's place in V_BHKEY
V_BHKEY         = V_SKYREADY+132        | 2 x 4 .w  per Pit slot: line, lines, group, what is known (bh_hit)
V_BHT           = V_SKYREADY+148        | 64 .w  the backdrop masks' tags: group * 4096 + line (bh_fill)
V_BHM           = V_SKYREADY+276        | 64 .l  per line & 31 (twice): the backdrop, inverted (bh_fill)
V_SIZE0         = V_SKYREADY+532
| The per-buffer arrays: with sixteen sideways buffers (W2FINE) they are here, after the rest.
.ifdef W2FINE
V_HUDAB         = V_SIZE0               | 16 .l
V_WCOL          = V_SIZE0+64            | 16 .w
V_WROW          = V_SIZE0+96            | 16 .w
V_WHUDB         = V_SIZE0+128           | 16 .l
V_AREA          = V_SIZE0+192           | 16 .b
V_SIZE          = V_SIZE0+208           | keep the following workspace word-aligned
.else
V_HUDAB         = V_HUDA0
V_WCOL          = V_WCOL0
V_WROW          = V_WROW0
V_WHUDB         = V_WHUD0
V_AREA          = V_AREA0
V_SIZE          = V_SIZE0               | keep the following workspace word-aligned
.endif
V_HUDA          = V_HUDAB
.ifdef DISKDATA
PACKSIZE        = (PACK_RES+255) & -256         | the pack buffer: what has to stay (disk.s)
.else
PACKSIZE        = 0
.endif
SAVESIZE        = 2*SLOTS*SLOT                  | two areas: only two buffers have sprites at a time
.ifdef TEST
.ifdef TEST_SKY_ENEMIES
TESTSIZE        = TEST_FRAMES*178
.else
TESTSIZE        = TEST_FRAMES*112               | as REC in test.s
.endif
.else
.ifdef CORRTEST
TESTSIZE        = 4096
.else
.ifdef CHAMBERTEST
TESTSIZE        = 132300                        | 2700 records of 49 bytes (cham_log)
.else
.ifdef SNDTEST
TESTSIZE        = SNDFRAMES*64                  | (tools/sound_test.py)
.else
TESTSIZE        = 0
.endif
.endif
.endif
.endif
CHECKLOG        = 0
.ifdef CORRTEST
CHECKLOG        = 1
.endif
.ifdef CHAMBERTEST
CHECKLOG        = 1
.endif
.ifdef SNDTEST
CHECKLOG        = 1
.endif

| the address of a table past the code, from the first 32 KB of it (the image is linked at 0): where
| `lea x(%pc)` does not reach any more
| The NES's "lda #bits, sta $0380 + reg": a request to the sound engine (sound.s), which the VBL takes
        .macro  snd reg, bits
        move.b  #\bits,V_SREQ+\reg(%a5)
        .endm
        .macro  far sym, reg
.Lfar\@:
        lea     .Lfar\@(%pc),\reg
        add.l   #\sym-.Lfar\@,\reg
        .endm

| A call to any distance that keeps every register (the CCR is lost): the PRG has no relocations, so an
| absolute `jsr sym` goes to the link address. Used where no stub is in a 16-bit reach (the overlays in
| the larger test build).
.ifdef PROF8                                    | PROF=8's timings inside the drawing (not in the sky's
.ifndef START_SKY                               | build: its overlays would be out of reach)
PROFD = 1
.endif
.endif
        .macro  pmark n                         | PROF=8: MFP timer A at this place (test.s, prof8,
.ifdef PROF8                                    | through trap 9: few bytes, no register or flag changed)
        move.w  #\n,-(%sp)
        trap    #9
        lea     2(%sp),%sp
.endif
        .endm
        .macro  pbeg                            | PROF=8: time from here to pend into accumulator n
.ifdef PROFD                                    | (not in the sky's build: its overlays would be out of reach)
        move.w  %sr,-(%sp)
        clr.w   -(%sp)
        move.b  0xfffffa1f.w,1(%sp)
.endif
        .endm
        .macro  pend n
.ifdef PROFD
        movem.l %d0/%a4,-(%sp)
        moveq   #0,%d0
        move.b  0xfffffa1f.w,%d0
        neg.w   %d0
        add.w   8(%sp),%d0
        and.w   #255,%d0
        far     prof8_acc+2*\n,%a4
        add.w   %d0,(%a4)
        movem.l (%sp)+,%d0/%a4
        addq.l  #2,%sp
        move.w  (%sp)+,%sr
.endif
        .endm
        .macro  fcall sym
        pea     .Lfr\@(%pc)
        pea     .Lfb\@(%pc)
.Lfb\@:
        add.l   #\sym-.Lfb\@,(%sp)
        rts
.Lfr\@:
        .endm

        .section .text.boot,"ax"
        .globl  _start
_start:
        bra     start

        .data
        .even
vars:           .space  V_SIZE
pit_scratch:    .space  PIT_LINES*10            | Pit in a hurt palette (pit_recol)
basepage:       .long   0
old_ssp:        .long   0
.ifndef STACKRES
STACKRES        = 2048                          | kept free under the top of memory: the stack is there
.endif

        .text
        .globl  game_start
game_start:
start:
        move.l  4(%sp),%d0                      | basepage
        lea     basepage(%pc),%a0
        move.l  %d0,(%a0)
        clr.l   -(%sp)
        move.w  #0x20,-(%sp)                    | Super
        trap    #1
        addq.l  #6,%sp
        lea     old_ssp(%pc),%a0
        move.l  %d0,(%a0)
        lea     vars(%pc),%a5

| ---- memory: four buffers above the program ----------------------------------------------
        move.l  basepage(%pc),%a0
        move.l  8(%a0),%d0                      | p_tbase
        add.l   12(%a0),%d0                     | + text, data, bss
        add.l   20(%a0),%d0
        add.l   28(%a0),%d0
        add.l   #255,%d0
        and.l   #0xFFFFFF00,%d0
        move.l  %d0,V_BUF(%a5)
        add.l   #BUFTOTAL,%d0
        move.l  %d0,V_SAVEP(%a5)
        add.l   #SAVESIZE,%d0
        move.l  %d0,V_PACKB(%a5)
        add.l   #PACKSIZE,%d0
        move.w  #-1,V_PACKN(%a5)
        move.w  #-1,V_PICN(%a5)
        move.w  #-1,V_RINGC(%a5)
        move.w  #-1,V_OVL(%a5)
        move.l  %d0,V_TESTP(%a5)
        add.l   #TESTSIZE,%d0
        add.l   #STACKRES,%d0
        cmp.l   4(%a0),%d0                      | p_hitpa
        bls.s   1f
        pea     nomem_text(%pc)
        move.w  #9,-(%sp)                       | Cconws
        trap    #1
        addq.l  #6,%sp
        move.w  #7,-(%sp)                       | Crawcin
        trap    #1
        addq.l  #2,%sp
        bra     leave_super
1:      move.l  V_BUF(%a5),%a0                  | clear the buffers
        move.w  #4*BUFSIZE/16-1,%d0
        moveq   #0,%d1
2:      move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        dbra    %d0,2b

| ---- keyboard: no mouse, joystick events ------------------------------------------------------
        pea     ikbd_game(%pc)
        move.w  #1,-(%sp)
        move.w  #25,-(%sp)                      | Ikbdws: $12 mouse off, $14 joystick events
        trap    #14
        addq.l  #8,%sp

| ---- save the machine state, take the VBL and the ACIA ----------------------------------------
        move.w  #37,-(%sp)                      | Vsync
        trap    #14
        addq.l  #2,%sp
        move.w  #0x2700,%sr
        move.l  0x70.w,V_OLDVEC(%a5)
        move.l  0x118.w,V_OLDVEC+4(%a5)
        moveq   #0,%d0
        move.b  0xffff8201.w,%d0
        lsl.w   #8,%d0
        move.b  0xffff8203.w,%d0
        lsl.l   #8,%d0
        move.l  %d0,V_OLDBASE(%a5)
        move.b  0xffff8260.w,%d0
        lsl.w   #8,%d0
        move.b  0xffff820a.w,%d0
        move.w  %d0,V_OLDRES(%a5)
        lea     0xffff8240.w,%a0
        lea     V_OLDPAL(%a5),%a1
        moveq   #15,%d0
3:      move.w  (%a0)+,(%a1)+
        dbra    %d0,3b
        bsr     snd_init
        lea     vbl_handler(%pc),%a0
        move.l  %a0,0x70.w
        lea     acia_handler(%pc),%a0
        move.l  %a0,0x118.w
        move.w  #0x2300,%sr

        bsr     wait_vbl
        clr.b   0xffff8260.w                    | low resolution
        bclr    #1,0xffff820a.w                 | 60 Hz
.ifdef STE
        move.w  #0x0400,V_HSC(%a5)              | lines of 168 bytes, no fine scroll
        move.b  #4,0xffff820f.w
        clr.b   0xffff8265.w
.endif
        move.w  #200,V_CLIPB(%a5)
        bsr     game_new                        | a new game
.ifdef START_STAGE
        move.w  #START_STAGE,V_STAGE(%a5)       | make START_STAGE=N: begin in 1-(N+1)
.ifdef TEST_FNUM
        move.w  #TEST_FNUM,V_FNUM(%a5)          | (make START_FNUM=1: World 2's fortress)
.endif
.endif
.ifdef START_SKY
        move.b  #1,V_SKYMODE(%a5)               | check build: start in the sky world
.endif
.ifdef TEST_W3
        move.w  #1,V_W3(%a5)                    | (make START_W3=1: World 3's stages)
.endif
        move.w  #0x5A3C,V_EF(%a5)               | (any start but 0)
.ifdef SNDTEST
        move.w  #0xAA00,V_EF(%a5)               | (the engine's random bits as it starts them, $A033)
                                                | check build: the sound engine alone for SNDFRAMES frames, a
.ifdef SNDTIME
        clr.w   V_VBL(%a5)
.endif
        move.l  V_TESTP(%a5),-(%sp)             | request at the start (and one more at frame SNDAT2); what it
        moveq   #0,%d7                          | writes to the NES's registers and the YM's to C:\SND.BIN
1:      tst.w   %d7
        bne.s   2f
        move.b  #SNDVAL,V_SREQ+SNDREQ(%a5)
2:
.ifdef SNDAT2
        cmp.w   #SNDAT2,%d7
        bne.s   3f
        or.b    #SNDVAL2,V_SREQ+SNDREQ2(%a5)
3:
.endif
        move.w  %d7,-(%sp)
        bsr     ef_rot
        bsr     snd_frame
        move.w  (%sp)+,%d7
        addq.w  #1,%d7
        cmp.w   #SNDFRAMES,%d7
        bne.s   1b
.ifdef SNDTIME
        move.l  V_TESTP(%a5),%a0                | (timing: the VBLs the frames took, behind the log)
        move.w  V_VBL(%a5),(%a0)+
        move.l  %a0,V_TESTP(%a5)
.endif
        lea     sndtest_name(%pc),%a1
        bra     write_log
sndtest_name:
        .asciz  "C:\\SND.BIN"
        .even
.endif
.ifndef TEST
.ifndef START_STAGE
.ifndef START_EXIT
.ifndef CORRTEST
.ifndef PWSCREEN
.ifndef CHAMBERTEST
        bsr     title_far
        tst.w   %d0
        bmi     leave
        bsr     new_stage                       | (the screen and colours set up)
        bsr     start_menu
        tst.w   %d0
        bmi     leave
.endif
.endif
.endif
.endif
.endif
.endif
        bsr     new_stage
        bsr     stage_sound
.ifdef PWSCREEN
        bsr     password_screen                 | check build: the death screen at once
.endif
.ifdef START_DOOR
        move.w  #START_DOOR,V_DOOR(%a5)         | check build: into that chamber from the stage's start
.ifdef START_HEALTH
        move.w  #START_HEALTH,V_HEALTH(%a5)
.endif
.endif
.ifdef CHAMBERTEST
        move.w  #CHAMBERTEST,V_DOOR(%a5)        | check build: into a chamber at once, its log to C:\CHAM.BIN
        move.l  V_TESTP(%a5),-(%sp)
        bsr     chamber_far
        lea     chamtest_name(%pc),%a1
        bra.s   write_log
chamtest_name:
        .asciz  "C:\\CHAM.BIN"
        .even
.endif
.ifdef CORRTEST
        move.l  #0x39300000,V_SCORE(%a5)        | check build: score 12345, total 49900, skill 777
        move.w  #0xECC2,V_TSCORE(%a5)
        clr.b   V_TSCORE+2(%a5)
        move.b  #0x09,V_SKILL(%a5)
        move.b  #0x03,V_SKILL+1(%a5)
        move.l  V_TESTP(%a5),-(%sp)             | check build: the corridor at once, Pit's path to C:\CORR.BIN
        bsr     corridor_far
        lea     corrtest_name(%pc),%a1
        bra.s   write_log
corrtest_name:
        .asciz  "C:\\CORR.BIN"
        .even
.endif
.if CHECKLOG
write_log:                                      | the log from (sp) to V_TESTP into the file a1, then leave
        move.l  (%sp)+,%a0
        move.l  V_TESTP(%a5),%d0
        sub.l   %a0,%d0
        movem.l %d0/%a0,-(%sp)
        clr.w   -(%sp)
        move.l  %a1,-(%sp)
        move.w  #0x3C,-(%sp)
        trap    #1
        addq.l  #8,%sp
        move.w  %d0,%d7
        movem.l (%sp)+,%d0/%a0
        move.l  %a0,-(%sp)
        move.l  %d0,-(%sp)
        move.w  %d7,-(%sp)
        move.w  #0x40,-(%sp)
        trap    #1
        lea     12(%sp),%sp
        move.w  %d7,-(%sp)
        move.w  #0x3E,-(%sp)
        trap    #1
        addq.l  #4,%sp
        bra     leave
.endif
.ifdef PWTEST
        move.w  #PWTEST_STAGE,V_STAGE(%a5)      | check build: one password to C:\PW.BIN, then leave
        move.w  #PWTEST_RNG,V_RNG(%a5)
        move.w  #PWTEST_FC,V_FC(%a5)
        bsr     make_password
        clr.w   -(%sp)
        pea     pwtest_name(%pc)
        move.w  #0x3C,-(%sp)
        trap    #1
        addq.l  #8,%sp
        move.w  %d0,%d7
        pea     pw_buf(%pc)
        move.l  #72,-(%sp)
        move.w  %d7,-(%sp)
        move.w  #0x40,-(%sp)
        trap    #1
        lea     12(%sp),%sp
        move.w  %d7,-(%sp)
        move.w  #0x3E,-(%sp)
        trap    #1
        addq.l  #4,%sp
        bra     leave
pwtest_name:
        .asciz  "C:\\PW.BIN"
        .even
.endif
.ifdef TEST
.ifdef TEST_PY0
        move.w  #TEST_PX0,V_PX(%a5)
        move.w  #TEST_PY0,V_PY(%a5)
        move.w  V_K(%a5),%d0
        bsr     restore_sprites
        bsr     draw_sprites
.endif
        move.w  #TEST_FC0,V_FC(%a5)
        bsr     test_init
.endif

| ---- the frame loop -----------------------------------------------------------------------------
frame:
        cmp.w   #3,V_STAGE(%a5)                 | the fortress has its own frame (fortress.s)
        beq     fort_frame_far
        bsr     wait_frame
        pmark 0
        bsr     stage_sprites                   | the sprites now, ahead of the beam
.ifdef TEST_SKY_ENEMIES
        bsr     test_frame_counter
.endif
.ifdef PROF4
        moveq   #0,%d1
        bsr     prof_mark
.endif
        bsr     tidy_old                        | the buffer shown before: put back what Pit and the status covered
        pmark 1
        bsr     read_pad
.ifdef TEST
        bsr     test_pad
.endif
        bsr     random                          | $EB59
        bsr     pit_update
        tst.b   V_SKYMODE(%a5)
        bne.s   1f
        bsr     doors
1:
        bsr     camera
        bsr     arrows
        pmark 2
        tst.b   V_SKYMODE(%a5)
        bne.w   61f
        tst.w   V_W2(%a5)                       | (the sideways stages' enemies: not yet)
        beq.s   59f
        bsr     w2_enemies_far                  | ($9B17 on: w2enemy.s, an overlay)
        bra.s   60f
59:
.ifndef PROF2
        bsr     flock                           | $91F4
        bsr     walkers
        bsr     group2                          | $862A
.endif
        bsr     shot                            | $9175
        pmark 3
60:
        bsr     item_frame                      | $8434, $AA07: the stage's item
        bsr     screen_reset                    | $8110, $ABC9: a new screen: the type counters start again
        bsr     weapons_frame_far                   | $E195, $C453: the sacred treasures' list and switch
        pmark 4
        bra.w   62f
61:
.ifndef TEST_SKY_MOTION
        bsr     sky_enemies_far
        bsr     screen_reset
.ifndef TEST
.ifdef START_END
        st      V_SKYEND(%a5)                   | (make START_SKY=1 START_END=1: the ending at once)
.endif
        tst.b   V_SKYEND(%a5)                   | Medusa's end: area 9, the ending (it does not return)
        beq.s   62f
        bra     ending_far
.endif
.endif
62:
        tst.w   V_DOOR(%a5)                     | a chamber door: the room, then back here
        beq.s   6f
.ifndef TEST
        bsr     chamber_far
.endif
        clr.w   V_DOOR(%a5)
.ifndef TEST
        tst.w   V_PITDEAD(%a5)                  | (his end was in the room, and the wait and the tune:
        bne     41f                             | chamber.s)
        bsr     stage_music                     | ($CBA8: the stage's music again)
.endif
        bra     frame
6:      tst.w   V_NEXT(%a5)                     | through the exit door: the score corridor, then the next
        beq.s   2f                              | stage (after 1-3, 1-1 again)
stage_done:
        bsr     w2_off                          | (the corridor is drawn as the upright stages are)
.ifndef TEST
        bsr     corridor_far
.endif
        bsr     rec_take                        | $EAC1: the record of the stage's end
        move.w  V_STAGE(%a5),%d0                | 1-3 leads into the fortress, 1-4; that into 2-1 (stages
        cmp.w   #6,%d0                          | 4-6); 2-3 into World 2's fortress (stage 3 again, V_FNUM
        bne.s   31f                             | 1), that into 3-1 (stages 0-2 with V_W3); 3-3 into World
        move.w  #1,V_FNUM(%a5)                  | 3's fortress (V_FNUM 2), that into the sky world (stage
        moveq   #3,%d0                          | 7 with V_SKYMODE)
        bra.s   3f
31:     cmp.w   #3,%d0
        bne.s   33f
        move.w  V_FNUM(%a5),%d1
        beq.s   32f
        cmp.w   #2,%d1
        beq.s   34f
        clr.w   V_FNUM(%a5)
        moveq   #0,%d0
        subq.w  #1,%d1
        bne.s   3f
        move.w  #1,V_W3(%a5)
        bra.s   3f
34:     clr.w   V_FNUM(%a5)
        move.b  #1,V_SKYMODE(%a5)
        moveq   #7,%d0                          | 4-1: the sky world
        bra.s   3f
33:     cmp.w   #2,%d0                          | (3-3 into World 3's fortress: stage 3, V_FNUM 2)
        bne.s   32f
        tst.w   V_W3(%a5)
        beq.s   32f
        clr.w   V_W3(%a5)
        move.w  #2,V_FNUM(%a5)
        moveq   #3,%d0
        bra.s   3f
32:     addq.w  #1,%d0
3:      move.w  %d0,V_STAGE(%a5)
        bra.s   0f
2:
frame_end:
        tst.w   V_PITDEAD(%a5)                  | no health left and the fall done ($AB = $40), or fallen
        bmi.s   4f                              | off the bottom: the password screen, then the stage again
        bne.s   1f                              | (still falling: pit_update)
        cmp.w   #3,V_STAGE(%a5)                 | (no falling out of the fortress)
        beq.s   1f
        cmp.w   #0xE8,V_PY(%a5)
        bcs.s   1f
        tst.b   V_ITEMS+1(%a5)                  | (with a feather he flies next frame: pit_update)
        bne.s   1f
4:
.ifndef TEST
        snd     4,0x80                          | as the NES: the tune of Pit's end ($C0AE), 96 frames,
                                                | then "SACRED WORDS" with the tune still playing
        moveq   #95,%d7
5:      bsr     wait_vbl
        dbra    %d7,5b
41:     bsr     password_screen
.endif
        bsr     rec_back                        | $EADA: back to the record, health $0F
0:
restart_stage:
        bsr     new_stage
        bsr     stage_sound
        bra     frame
1:
.ifdef PROF4
        moveq   #2,%d1
        bsr     prof_mark
.endif
        bsr     show                            | scroll, Pit, status; the new screen address
        bsr     ds_late                         | (the top of the picture, behind the beam)
        pmark 8
        tst.w   V_W2(%a5)                       | (a sideways stage: the buffers not shown go on)
        beq.s   61f
        bsr     w2_work
61:
.ifdef PROF4
        moveq   #4,%d1
        bsr     prof_mark
.endif
        addq.w  #1,V_FC(%a5)
.ifdef TEST
        bsr     test_log
        bne.s   leave
.endif
.ifdef PAUSESHOT
        cmp.w   #30,V_FC(%a5)                   | check build: things had, then the pause screen
        bne.s   1f
        move.l  #0x42030501,V_ITEMS(%a5)
        move.w  #0x0101,V_TORCH(%a5)
        st      V_HAVEMAP(%a5)                  | (in a fortress: the map, some rooms marked)
        move.l  #0x00183C08,V_VISIT+2(%a5)
        move.l  #0x02020200,V_WEAP(%a5)
        move.l  #0x01030200,V_WKIND(%a5)
        move.w  #2,V_STR(%a5)
        move.b  #1,V_SNAP+21(%a5)               | two of the treasures (outside the sky: the ball)
        move.b  #1,V_SNAP+23(%a5)
        move.w  #2,V_BARS(%a5)
        move.w  #19,V_HEALTH(%a5)
        move.w  #123,V_HEARTS(%a5)
        move.w  #0x3930,V_SCORE(%a5)
        clr.b   V_SCORE+2(%a5)
        move.w  #0x87D6,V_TSCORE(%a5)
        move.b  #0x12,V_TSCORE+2(%a5)
        bsr     pause_far
1:
.endif
        bsr     menu_key
        tst.w   %d0
        bne.s   leave
        bsr     sprite_queue                    | the next frame's sprites, listed now: at its start only
        bra     frame                           | the drawing (stage_sprites), ahead of the beam
leave:

| ---- back to the desktop -----------------------------------------------------------------------
        bsr     wait_vbl
        move.w  #0x2700,%sr
        move.l  V_OLDVEC(%a5),0x70.w
        move.l  V_OLDVEC+4(%a5),0x118.w
        lea     0xffff8800.w,%a0                | the sound chip quiet
        moveq   #8,%d0
6:      move.b  %d0,(%a0)
        clr.b   2(%a0)
        addq.w  #1,%d0
        cmp.w   #11,%d0
        bne.s   6b
.ifdef STE
        clr.b   0xffff820f.w
        clr.b   0xffff8265.w
.endif
        move.w  V_OLDRES(%a5),%d0
        move.b  %d0,0xffff820a.w
        lsr.w   #8,%d0
        move.b  %d0,0xffff8260.w
        move.l  V_OLDBASE(%a5),%d0
        lsr.l   #8,%d0
        move.b  %d0,0xffff8203.w
        lsr.w   #8,%d0
        move.b  %d0,0xffff8201.w
        lea     V_OLDPAL(%a5),%a0
        lea     0xffff8240.w,%a1
        moveq   #15,%d0
5:      move.w  (%a0)+,(%a1)+
        dbra    %d0,5b
        move.w  #0x2300,%sr
        pea     ikbd_desk(%pc)
        move.w  #0,-(%sp)
        move.w  #25,-(%sp)                      | Ikbdws: $08 mouse back on
        trap    #14
        addq.l  #8,%sp
.ifdef TEST
        bsr     test_write
.endif
leave_super:
        move.w  V_DERR(%a5),%d0                 | a pack's file was not there: say which
        beq.s   1f
        pea     nofile_text(%pc)
        move.w  #9,-(%sp)                       | Cconws
        trap    #1
        addq.l  #6,%sp
.ifdef DISKDATA
        move.w  V_DERR(%a5),%d0
        subq.w  #1,%d0
        mulu    #20,%d0
        far     stage_table,%a0
        add.l   #pack_names-stage_table,%a0
        add.l   %d0,%a0
        move.l  %a0,-(%sp)
        move.w  #9,-(%sp)
        trap    #1
        addq.l  #6,%sp
.endif
        move.w  #7,-(%sp)                       | Crawcin
        trap    #1
        addq.l  #2,%sp
1:
        move.l  old_ssp(%pc),-(%sp)
        move.w  #0x20,-(%sp)
        trap    #1
        addq.l  #6,%sp
        clr.w   -(%sp)                          | Pterm0
        trap    #1

| ---- interrupts ---------------------------------------------------------------------------------
vbl_handler:
.ifdef STE
        move.l  %a0,-(%sp)
        lea     vars(%pc),%a0
        move.b  V_HSC(%a0),0xffff820f.w
        move.b  V_HSC+1(%a0),0xffff8265.w
        move.l  (%sp)+,%a0
.endif
.ifdef TEST
        move.l  %a0,-(%sp)                      | (the test build runs the sound once a game frame, from its
        lea     vars(%pc),%a0                   | log, which keeps the frame's requests: test.s)
        addq.w  #1,V_VBL(%a0)
        move.l  (%sp)+,%a0
.else
        movem.l %d0-%d7/%a0-%a6,-(%sp)
        lea     vars(%pc),%a5
        addq.w  #1,V_VBL(%a5)
.ifndef SNDTEST
.ifndef CHAMBERTEST
.ifndef NOSND
        bsr     snd_frame                       | the sound engine's frame, as in the NES's NMI (the check
.endif                                          | builds keep what was asked for their logs instead; NOSND=1
.endif                                          | is a build without sound, to see what it costs)
.endif
        movem.l (%sp)+,%d0-%d7/%a0-%a6
.endif
        rte

| The keyboard ACIA: key presses and releases, joystick packets ($FF, then the stick); other IKBD
| packets are skipped.
acia_handler:
        movem.l %d0/%a0-%a1,-(%sp)
        lea     vars(%pc),%a0
1:      btst    #0,0xfffffc00.w
        beq.s   9f
        moveq   #0,%d0
        move.b  0xfffffc02.w,%d0
        tst.w   V_JOYNEXT(%a0)
        beq.s   2f
        clr.w   V_JOYNEXT(%a0)
        move.w  %d0,V_JOY(%a0)
        bra.s   1b
2:      tst.w   V_SKIP(%a0)
        beq.s   3f
        subq.w  #1,V_SKIP(%a0)
        bra.s   1b
3:      cmp.w   #0xF6,%d0
        bcs.s   6f
        cmp.w   #0xFF,%d0                       | joystick 1
        bne.s   4f
        move.w  #1,V_JOYNEXT(%a0)
        bra.s   1b
4:      subi.w  #0xF6,%d0                       | $F6-$FE: bytes that follow
        move.b  ikbd_len(%pc,%d0.w),%d0
        move.w  %d0,V_SKIP(%a0)
        bra.s   1b
6:      lea     V_KEYS(%a0),%a1
        bclr    #7,%d0                          | Z set: a press
        seq     0(%a1,%d0.w)
        bra.s   1b
9:      bclr    #6,0xfffffa11.w                 | end of the MFP's ACIA interrupt
        movem.l (%sp)+,%d0/%a0-%a1
        rte
ikbd_len:
        .byte   7,5,2,2,2,2,6,2,1
ikbd_game:
        .byte   0x12,0x14
ikbd_desk:
        .byte   0x08,0
nofile_text:
        .asciz  "Not found: "
nomem_text:
        .asciz  "Not enough memory (needs about 385 KB free).\r\n"
        .even

wait_vbl:
        move.w  V_VBL(%a5),%d0
1:      cmp.w   V_VBL(%a5),%d0
        beq.s   1b
        rts

| The next frame: wait for a VBL unless one has come since the last frame began (sprite drawing after the
| beam may run into the next frame's top border)
wait_frame:
        move.w  V_LASTVBL(%a5),%d0
        cmp.w   V_VBL(%a5),%d0
        bne.s   2f
1:      cmp.w   V_VBL(%a5),%d0
        beq.s   1b
2:      move.w  V_VBL(%a5),V_LASTVBL(%a5)
        rts

| $EB59: $26 = ($26 rotated right twice through carry) + $23, once a frame. The NES's carry going in
| depends on the code before; here it is taken as clear. The test build takes the NES's values instead.
random:
        bsr.s   ef_rot
.ifdef TEST
        bra     test_random
.else
        move.b  V_RNG+1(%a5),%d0                | two rors with carry clear: bit 0 to bit 7, the rest
        move.b  %d0,%d1                         | down two
        lsr.b   #2,%d0
        lsl.b   #7,%d1
        or.b    %d1,%d0
        add.b   #0x23,%d0
        move.b  %d0,V_RNG+1(%a5)
        rts
.endif

ef_rot: move.b  V_EF(%a5),%d0                   | bank 4 $A25F, once a frame: $EF and $F0 rotated right
        move.b  V_EF+1(%a5),%d1                 | as one, carry in = bit 1 of $EF xor bit 1 of $F0
        eor.b   %d1,%d0
        and.b   #2,%d0
        neg.b   %d0                             | (X set when not 0)
        move.w  V_EF(%a5),%d0
        roxr.w  #1,%d0
        move.w  %d0,V_EF(%a5)
        rts

| ---- input --------------------------------------------------------------------------------------
| The author's controls: up jumps (NES A, held for a higher jump), fire shoots (NES B), down ducks or drops
| through a platform. Up pushed while fire is held aims upward instead (NES up) until up is let go, so:
| hold fire, push up, and every further press of fire shoots up. Keys: cursor keys, Space or Alt = fire.
| Gives NES pad bits: 0 right, 1 left, 2 down, 3 up, 6 B, 7 A.
read_pad:
        lea     V_KEYS(%a5),%a0                 | H: the second pad's A and B (haggling in the shop)
        moveq   #0,%d2
        move.b  0x23(%a0),%d2
        move.w  %d2,V_P2(%a5)
        moveq   #0,%d2                          | stick: 0 up, 1 down, 2 left, 3 right, 7 fire
        move.w  V_JOY(%a5),%d2
        and.w   #0x8F,%d2
        lea     V_KEYS(%a5),%a0
        tst.b   0x48(%a0)
        beq.s   1f
        bset    #0,%d2
1:      tst.b   0x50(%a0)
        beq.s   2f
        bset    #1,%d2
2:      tst.b   0x4B(%a0)
        beq.s   3f
        bset    #2,%d2
3:      tst.b   0x4D(%a0)
        beq.s   4f
        bset    #3,%d2
4:      tst.b   0x39(%a0)
        bne.s   5f
        tst.b   0x38(%a0)
        beq.s   6f
5:      bset    #7,%d2
6:      moveq   #0,%d0
        tst.b   0x1C(%a0)                       | Return: SELECT (the hammer in hand or away)
        beq.s   61f
        bset    #5,%d0
61:
        btst    #3,%d2
        beq.s   7f
        bset    #0,%d0                          | right
7:      btst    #2,%d2
        beq.s   8f
        bset    #1,%d0                          | left
8:      btst    #1,%d2
        beq.s   9f
        bset    #2,%d0                          | down
9:      btst    #7,%d2
        beq.s   10f
        bset    #6,%d0                          | fire: B
10:     tst.b   V_SKYMODE(%a5)
        beq.s   11f
        btst    #0,%d2
        beq.s   14f
        bset    #3,%d0                          | flight: up steers, even while firing
        bra.s   14f
11:
        btst    #0,%d2
        bne.s   11f
        clr.w   V_AIM(%a5)                      | up let go
        clr.w   V_UPPREV(%a5)
        bra.s   14f
11:     tst.w   V_UPPREV(%a5)
        bne.s   12f
        move.w  #1,V_UPPREV(%a5)                | up just pushed: aim if fire is held
        clr.w   V_AIM(%a5)
        btst    #7,%d2
        beq.s   12f
        move.w  #1,V_AIM(%a5)
12:     tst.w   V_AIM(%a5)
        bne.s   15f
        tst.w   V_ST(%a5)                       | up still held after a jump: once Pit is back on
        beq.s   16f                             | the ground, aim until up is let go
        move.w  #2,V_UPPREV(%a5)                | (in the air since up was pushed)
        bra.s   13f
16:     cmp.w   #2,V_UPPREV(%a5)
        bne.s   13f
        move.w  #1,V_AIM(%a5)
15:     bset    #3,%d0                          | aiming up
        bra.s   14f
13:     bset    #7,%d0                          | jump
14:     move.w  V_HELD(%a5),%d1
        move.w  %d0,V_HELD(%a5)
        not.w   %d1
        and.w   %d0,%d1
        move.w  %d1,V_NEW(%a5)
        rts

| Esc or Tab: the pause screen (pause.s). There Esc or Tab goes on, Q leaves the game.
| d0 = 1 when the player chose to leave.
menu_key:
        lea     V_KEYS(%a5),%a0
        moveq   #0,%d0
        move.b  0x01(%a0),%d0
        or.b    0x0F(%a0),%d0
        move.w  V_MENUPREV(%a5),%d1
        move.w  %d0,V_MENUPREV(%a5)
        tst.b   %d0
        beq.s   9f
        tst.w   %d1
        bne.s   9f
        bsr     pause_far
        rts
9:      moveq   #0,%d0
        rts

| Text in the game's font, white: a0 = first 16-pixel group (even column), a2 = characters ending in $FF
draw_text:
        moveq   #0,%d3                          | 0 = left half of the group, 1 = right
draw_text_d3:
1:      moveq   #0,%d0
        move.b  (%a2)+,%d0
        cmp.b   #0xFF,%d0
        beq.s   9f
        lsl.w   #3,%d0
        far     stage_table,%a3            | (far)
        add.l   #font_gfx-stage_table,%a3
        add.w   %d0,%a3
        move.l  %a0,%a4
        add.w   %d3,%a4
        moveq   #7,%d4
2:      move.b  (%a3)+,%d0
        moveq   #3,%d5
        move.w  #FONT_COLOUR,%d6
        move.l  %a4,%a1
3:      lsr.w   #1,%d6
        bcc.s   4f
        or.b    %d0,(%a1)
        bra.s   5f
4:      not.b   %d0
        and.b   %d0,(%a1)
        not.b   %d0
5:      addq.w  #2,%a1
        dbra    %d5,3b
        lea     LINE(%a4),%a4
        dbra    %d4,2b
        eor.w   #1,%d3
        bne.s   1b
        addq.w  #8,%a0
        bra.s   1b
9:      rts

| The menu, and what it picked: START a new game in 1-1 (no hearts), CONTINUE the last stage begun.
| d0 -1 to leave.
start_menu:
1:
.ifdef PAUSESHOT
        moveq   #0,%d0                          | check build: START at once
.else
        bsr     menu
.endif
        tst.w   %d0
        bmi.s   9f
        beq.s   game_new
        bsr     pw_entry                        | CONTINUE: "ENTER SACRED WORDS"
        tst.w   %d0
        beq.s   9f
        move.l  V_SPAL(%a5),%a0                 | Esc there: the menu again
        bsr     set_colours_far
        bra.s   1b
9:      rts
| a new game in 1-1: the record of an empty slot, and what is not in a record
game_new:
        clr.w   V_STAGE(%a5)
        clr.w   V_W3(%a5)
        clr.b   V_SKYMODE(%a5)
        bsr     rec_new
game_clear:
        clr.b   V_WON(%a5)
        move.l  #0xF8000000,V_FLM(%a5)
        move.l  #0xF8000000,V_FLM+4(%a5)
        move.l  #0xF8000000,V_CRY(%a5)
        move.l  #0xF8000000,V_CRY+4(%a5)
        moveq   #0,%d0
        rts

| ---- the stage ----------------------------------------------------------------------------------
| The world's own pictures (spr16_gfx, the jumper's, the flock's, the platforms'): pack 10 (World 1 and its
| fortress), 11 (World 2 and its fortress) or 15 (World 3), unpacked behind the stage in stage_buf (wpics), where nothing
| else reaches; read only when the world changes (V_PICN).
pics_load:
        moveq   #0,%d0
        move.w  V_STAGE(%a5),%d1
        tst.b   V_SKYMODE(%a5)
        beq.s   8f
        moveq   #21,%d0
        cmp.w   V_PICN(%a5),%d0
        beq.s   9f
        move.w  %d0,V_PICN(%a5)
        bra.s   7f
8:
        cmp.w   #3,%d1
        bcs.s   3f
        bhi.s   2f
        move.w  V_FNUM(%a5),%d0
        bra.s   1f
3:      tst.w   V_W3(%a5)                       | (World 3: pack 15)
        beq.s   1f
        moveq   #2,%d0
        bra.s   1f
2:      moveq   #1,%d0
1:      cmp.w   V_PICN(%a5),%d0
        beq.s   9f
        move.w  %d0,V_PICN(%a5)
        add.w   #10,%d0
        cmp.w   #12,%d0
        bne.s   4f
        moveq   #15,%d0
4:
7:
        bsr     pack_get_far
        far     wpics,%a1
        bsr     lz_unpack
9:      rts

| d0.w = the stage's entry in stage_table and stage_doors: 0-2 World 1's, 3-5 World 3's
stage_no:
        move.w  V_STAGE(%a5),%d0
        tst.w   V_W3(%a5)
        beq.s   1f
        addq.w  #3,%d0
1:      rts

new_stage:
        bsr     bh_forget                       | (the picture under Pit changes)
        bsr     w2_off
        bsr     item_reset                      | $8426, $A9F9
        clr.l   V_BOFF(%a5)
        clr.l   V_BOFF+4(%a5)
        clr.w   V_PRIS(%a5)
        clr.w   V_SLOFF(%a5)
        far     stage_table,%a0            | the enemies' hearts and damage by type
        add.l   #enemy_hearts-stage_table,%a0
        tst.w   V_W3(%a5)
        beq.s   1f
        add.l   #w3_hearts-enemy_hearts,%a0
1:      move.l  %a0,V_ETAB(%a5)
        bsr     pics_load
        cmp.w   #3,V_STAGE(%a5)
        beq     fort_start_far
        clr.w   V_HAM(%a5)                      | (no hammer in hand or eggplant outside a fortress: their
        clr.w   V_EGG(%a5)                      | code is the fortress's overlay)
        cmp.w   #3,V_STAGE(%a5)
        bhi     w2_start                        | (world2.s)
        bsr     stage_no                        | the stage's blocks and maps unpacked into stage_buf
        move.w  %d0,%d1                         | (World 3's: packs 12-14)
        cmp.w   #3,%d0
        bcs.s   1f
        add.w   #9,%d0
1:      bsr     pack_get_far
        far     stage_table,%a1
        add.l   #stage_buf-stage_table,%a1
        bsr     lz_unpack
        far     stage_table,%a0            | the stage's tables and its colours
        bsr     stage_no
        mulu    #36,%d0
        add.w   %d0,%a0
        lea     V_SPAL(%a5),%a1
        far     stage_table,%a2            | offsets -> addresses
        moveq   #4,%d0
5:      move.l  (%a0)+,%d1
        add.l   %a2,%d1
        move.l  %d1,(%a1)+
        dbra    %d0,5b
        move.l  (%a0)+,%d1                      | the jumper's places
        add.l   %a2,%d1
        move.l  %d1,V_SJUMP(%a5)
        move.l  (%a0)+,%d1                      | the second group's types
        add.l   %a2,%d1
        move.l  %d1,V_STYPE2(%a5)
        move.l  (%a0)+,%d1                      | the second group's jumper places
        add.l   %a2,%d1
        move.l  %d1,V_SJUMP2(%a5)
        move.l  (%a0)+,(%a1)+                   | rows, cam0
        move.w  V_SROWS(%a5),%d0
        lsl.w   #4,%d0
        move.w  %d0,V_SLINES(%a5)
        clr.w   V_NEXT(%a5)
        bsr     wait_vbl
        move.l  V_SPAL(%a5),%a0
        lea     0xffff8240.w,%a1
        moveq   #15,%d0
4:      move.w  (%a0)+,(%a1)+
        dbra    %d0,4b
        move.w  V_SCAM0(%a5),V_CAM(%a5)
.ifdef TEST_CAM
        move.w  #TEST_CAM,V_CAM(%a5)            | test build: the camera of the NES state it starts from
.endif
        move.w  #PIT_X0,V_PX(%a5)
        move.w  #PIT_Y0,V_PY(%a5)
.ifdef START_EXIT
        tst.w   V_STAGE(%a5)                    | check build: 1-1 starts at its top, by the exit
        bne.s   1f
        clr.w   V_CAM(%a5)
        move.w  #0xD6,V_PX(%a5)
1:
.endif
        clr.w   V_FLY(%a5)
        bsr     open_doors_far                  | the chamber doors open again
        bsr.s   stage_objects
        bra     stage_view
| no objects, Pit standing (on leaving a chamber Pit's place, health and the camera are kept)
stage_objects:
        move.w  #-1,V_LASTSCR(%a5)
        clr.w   V_XS(%a5)
        clr.w   V_YS(%a5)
        clr.w   V_ST(%a5)
        move.w  #7,V_POSE(%a5)
        move.w  #-1,V_PEND(%a5)
        move.l  V_SAVEP(%a5),%a0                | no saved sprites
        move.w  #2*SLOTS-1,%d0
6:      clr.w   (%a0)
        lea     SLOT(%a0),%a0
        dbra    %d0,6b
        clr.w   V_AW(%a5)
        clr.l   V_ARR(%a5)
        clr.l   V_ARR+4(%a5)
        move.b  #0xF8,V_ARR(%a5)
        move.b  #0xF8,V_ARR+4(%a5)
        clr.w   V_HSHIFT(%a5)
        move.w  #-1,V_JPOSE(%a5)
        move.w  #-1,V_JPOSE2(%a5)
        move.l  #0xF8000000,V_SHOT(%a5)         | no shot
        move.w  #-1,V_SHOTPIC(%a5)
        lea     V_G2(%a5),%a0                   | no second group
        moveq   #15,%d0
9:      clr.l   (%a0)+
        dbra    %d0,9b
        moveq   #3,%d0
9:      move.l  #0xFFFF0000,(%a0)+
        dbra    %d0,9b
        clr.w   V_TYPECNT2(%a5)
        move.w  #8,V_GSTEP(%a5)
        lea     V_FLK(%a5),%a0                  | no flock
        moveq   #7,%d0
9:      clr.l   (%a0)+
        dbra    %d0,9b
        moveq   #3,%d0
9:      move.l  #0xFFFF0000,(%a0)+
        dbra    %d0,9b
        lea     V_EN(%a5),%a0                   | no enemies; health 7, no hearts
        moveq   #7,%d0
7:      clr.l   (%a0)+
        dbra    %d0,7b
        clr.w   V_TYPECNT(%a5)
        clr.w   V_INV(%a5)
        clr.w   V_HUDVAL(%a5)
        move.w  #-1,V_HUDHP(%a5)
        clr.w   V_SCROLLED(%a5)
        clr.w   V_PITDEAD(%a5)
        lea     V_ESPR(%a5),%a0
        moveq   #3,%d0
8:      move.l  #0xFFFF0000,(%a0)+
        dbra    %d0,8b
        lea     V_HUDA(%a5),%a0
        clr.l   (%a0)+
        clr.l   (%a0)+
        clr.l   (%a0)+
        clr.l   (%a0)+
        rts
| the stage's four buffers drawn at the camera, the status and the sprites
stage_view:
        tst.w   V_W2(%a5)
        bne     w2_view
        move.l  V_BUF(%a5),%a0                  | clear the buffers (margins too)
        move.w  #4*BUFSIZE/16-1,%d0
        moveq   #0,%d1
3:      move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        move.l  %d1,(%a0)+
        dbra    %d0,3b
        move.w  V_CAM(%a5),%d0
        add.w   #VIEW_TOP,%d0
.ifndef STE
        and.w   #0xFFFE,%d0
.endif
        move.w  %d0,V_DISP(%a5)
        moveq   #3,%d7                          | every buffer: the 200 lines of the window
1:      move.w  V_DISP(%a5),%d6
        move.w  #RING-1,%d5
2:      move.w  %d6,%d0
        move.w  %d7,%d1
        bsr     render_line
        addq.w  #1,%d6
        dbra    %d5,2b
        dbra    %d7,1b
        move.w  V_DISP(%a5),%d0
        bsr     disp_k
        move.w  %d0,V_K(%a5)
        move.w  %d0,V_OLDK(%a5)
        move.w  %d0,%d1
        move.w  V_DISP(%a5),%d0
        bsr     window
        move.l  %a0,-(%sp)
        bsr     draw_hud
        move.l  (%sp)+,%a0
        bsr     set_base
        bsr     draw_sprites
        rts

| d0 = the buffer that shows world line d0 at the top: one whose window starts on a screen address
| (every eighth line: the buffers lie two lines apart). On the STE any buffer: the next of the four
| for every line.
disp_k:
.ifdef STE
        and.w   #3,%d0
.else
        and.w   #7,%d0
        lsr.w   #1,%d0
.endif
        rts
| a0 = start of the window showing world line d0 (even) in buffer d1
window:
        tst.w   V_W2(%a5)                       | (a sideways stage: eight buffers of one picture)
        beq.s   0f
        move.l  V_BUF(%a5),%a0
        move.w  %d1,%d2
        mulu    #W2STRIDE,%d2
        add.l   %d2,%a0
        rts
0:      lea     V_BOFF(%a5),%a0
        move.w  %d1,%d2
        add.w   %d2,%d2
        add.w   0(%a0,%d2.w),%d0
        move.l  V_BUF(%a5),%a0
        move.w  %d1,%d2
        mulu    #BUFSIZE/2,%d2
        add.l   %d2,%a0
        add.l   %d2,%a0
        sub.w   %d1,%d0
        sub.w   %d1,%d0                         | w - 2k
        ext.l   %d0
        divu    #RING,%d0
        swap    %d0
        mulu    #LINE,%d0
        add.l   %d0,%a0
        rts

set_base:
        move.l  %a0,%d0
.ifdef STE
        move.l  %d0,%d1
.endif
        lsr.l   #8,%d0
        move.b  %d0,0xffff8203.w
        lsr.w   #8,%d0
        move.b  %d0,0xffff8201.w
.ifdef STE
        move.b  %d1,0xffff820d.w                | (after the others, which clear it)
.endif
        rts

| Draw world line d0 into buffer d1 (and into the copy after the ring). Keeps d5-d7.
render_line:
        move.l  V_BUF(%a5),%a1
        move.w  %d1,%d2
        mulu    #BUFSIZE/2,%d2
        add.l   %d2,%a1
        add.l   %d2,%a1
        move.w  %d0,%d3
        sub.w   %d1,%d3
        sub.w   %d1,%d3
        lea     V_BOFF(%a5),%a2
        move.w  %d1,%d2
        add.w   %d2,%d2
        add.w   0(%a2,%d2.w),%d3
        ext.l   %d3
        divu    #RING,%d3
        swap    %d3                             | ring slot
        move.w  %d3,%d4
        mulu    #LINE,%d4
        lea     PF(%a1,%d4.l),%a1
        move.l  #RING*LINE,%d2                  | the copy, for slots below 192
        cmp.w   #BUFLINES-RING,%d3
        bcs.s   1f
        moveq   #0,%d2
1:      cmp.w   V_SLINES(%a5),%d0
        bcc.s   8f
        move.w  %d0,%d3
        lsr.w   #4,%d3
        lsl.w   #4,%d3
        move.l  V_SGFX(%a5),%a2
        add.w   %d3,%a2
        and.w   #15,%d0
        lsl.w   #3,%d0
        move.l  V_SMT(%a5),%a3
        add.w   %d0,%a3
        lea     0(%a1,%d2.l),%a4
        moveq   #15,%d3
2:      moveq   #0,%d4
        move.b  (%a2)+,%d4
        lsl.w   #7,%d4
        move.l  0(%a3,%d4.w),%d0
        move.l  4(%a3,%d4.w),%d1
        move.l  %d0,(%a1)+
        move.l  %d1,(%a1)+
        tst.l   %d2
        beq.s   3f
        move.l  %d0,(%a4)+
        move.l  %d1,(%a4)+
3:      dbra    %d3,2b
        rts
8:      moveq   #31,%d3                         | outside the stage: black
        moveq   #0,%d0
9:      move.l  %d0,(%a1)+
        dbra    %d3,9b
        rts

| ---- each frame: what the screen needs ---------------------------------------------------------
| The buffer shown last frame is not on screen any more: put back the background under Pit, clear the
| status there and draw the lines it missed.
tidy_old:
        move.w  V_OLDK(%a5),%d7
        cmp.w   V_K(%a5),%d7
        beq.s   9f
        move.w  %d7,%d0
        tst.w   V_W2(%a5)                       | (an upright stage: from a clean buffer, rs_clean)
        bne.s   0f
        move.w  #2,V_PRIS(%a5)
0:      bsr     restore_sprites
        clr.w   V_PRIS(%a5)
        move.w  %d7,%d0
        lsl.w   #2,%d0
        lea     V_HUDA(%a5),%a0
        move.l  0(%a0,%d0.w),%d1
        beq.s   1f
        clr.l   0(%a0,%d0.w)
        move.l  %d1,%a0
        bsr     clear_hud
1:      cmp.w   V_PEND(%a5),%d7
        bne.s   2f
        move.w  V_PENDN(%a5),%d6
        subq.w  #1,%d6
3:      move.w  V_PENDW(%a5),%d0
        add.w   %d6,%d0
        move.w  %d7,%d1
        move.w  %d6,-(%sp)
        bsr     render_line
        move.w  (%sp)+,%d6
        dbra    %d6,3b
        move.w  #-1,%d0
        move.w  %d0,V_PEND(%a5)
2:      move.w  V_K(%a5),V_OLDK(%a5)
9:      rts

| Scroll when the camera has moved two lines, then draw Pit (and the status) for the next frame and
| set the screen address, which the shifter takes at the next VBL.
show:
        cmp.w   #3,V_STAGE(%a5)
        beq     fort_show_far                       | the fortress: two buffers in turn (fortress.s)
        tst.w   V_W2(%a5)
        bne     w2_show                         | the sideways stages (world2.s)
| An upright stage: the sprites are drawn at the next frame's start (stage_sprites), here only the scroll
| and the status.
        move.w  V_CAM(%a5),%d0
        add.w   #VIEW_TOP,%d0
.ifndef STE
        and.w   #0xFFFE,%d0
.endif
        cmp.w   V_DISP(%a5),%d0
        beq     hud_check
.ifndef STE
        tst.w   V_DEFER(%a5)                    | the new buffer's sprites are drawn at this frame's end
        bne.s   20f                             | (sprite_queue): if they could not be done before the
        move.w  %d0,-(%sp)                      | VBL, the step waits a frame and the buffer shown keeps
        bsr     step_late                       | its whole picture (once: then the step is four lines)
        movem.w (%sp)+,%d0
        beq.s   21f
        move.w  #1,V_DEFER(%a5)
        bra     hud_check
20:     clr.w   V_DEFER(%a5)
21:
.endif
        move.w  V_DISP(%a5),%d6                 | the new lines at the top: two, or four after a step put
        sub.w   %d0,%d6                         | off (2 to 8, else 2)
        cmp.w   #2,%d6
        blt.s   22f
        cmp.w   #8,%d6
        ble.s   23f
22:     moveq   #2,%d6
23:     move.w  %d6,V_PENDN(%a5)
        move.w  %d0,V_DISP(%a5)                 | into the buffers not on screen, the one on screen later
        moveq   #3,%d7
1:      cmp.w   V_K(%a5),%d7
        beq.s   2f
        move.w  V_PENDN(%a5),%d6
        subq.w  #1,%d6
3:      move.w  V_DISP(%a5),%d0
        add.w   %d6,%d0
        move.w  %d7,%d1
        move.w  %d6,-(%sp)
        bsr     render_line
        move.w  (%sp)+,%d6
        dbra    %d6,3b
2:      dbra    %d7,1b
        move.w  V_K(%a5),V_PEND(%a5)
        move.w  V_DISP(%a5),V_PENDW(%a5)
        move.w  V_DISP(%a5),%d0
        bsr     disp_k
        move.w  V_K(%a5),%d1                    | the next buffer: its sprites in the other save area
        lea     V_AREA(%a5),%a0                 | than the one still to be taken off
        move.b  0(%a0,%d1.w),%d1
        eor.b   #1,%d1
        move.b  %d1,0(%a0,%d0.w)
        move.w  %d0,V_K(%a5)
        move.w  %d0,%d1
        move.w  V_DISP(%a5),%d0
        bsr     window
        move.l  %a0,-(%sp)
        bsr     draw_hud
        move.l  (%sp)+,%a0
        bra     set_base
.ifndef STE
| Z clear when this frame's end is too late to draw all the sprites into the next buffer before the VBL
| (sprite_queue): the beam already past window line 120 (tried: an estimate from the sprites' lines
| put off too many steps and left whole frames without sprites; this one gave a clean ride on 1-2's
| platforms, where the platform, a Monoeye or half of Pit went missing every other frame). After a VBL
| already: Z set (a whole frame's time).
step_late:
        move.w  V_LASTVBL(%a5),%d1
        cmp.w   V_VBL(%a5),%d1
        bne.s   8f
        moveq   #0,%d0
        move.b  0xffff8205.w,%d0
        swap    %d0
        move.b  0xffff8207.w,%d0
        lsl.w   #8,%d0
        move.b  0xffff8209.w,%d0
        sub.l   V_WIN(%a5),%d0
        bpl.s   1f
        moveq   #0,%d0
1:      divu    #LINE,%d0
        cmp.w   #120,%d0
        bls.s   8f
        moveq   #1,%d0
        rts
8:      moveq   #0,%d0
        rts
.endif
hud_check:
        move.w  V_HEARTS(%a5),%d0               | same buffer: hearts or health changed: the status again
        cmp.w   V_HUDVAL(%a5),%d0               | (in the margin: no sprite there)
        bne.s   7f
        moveq   #0,%d0
        move.b  V_HEALTH+1(%a5),%d0
        cmp.w   V_HUDHP(%a5),%d0
        beq.s   6f
7:
        move.w  V_K(%a5),%d1
        move.w  V_DISP(%a5),%d0
        bsr     window
        move.l  %a0,-(%sp)
        lea     HUD_TOP*LINE(%a0),%a0
        bsr     clear_hud
        move.l  (%sp)+,%a0
        bra     draw_hud
6:      rts
.ifdef PROF4
| d0 = the window line the shifter is on now (0 above the window, 200 below it, 300 after a new VBL)
beam_line:
        moveq   #0,%d0
        move.w  V_LASTVBL(%a5),%d1
        cmp.w   V_VBL(%a5),%d1
        beq.s   3f
        move.w  #300,%d0                        | (late: a VBL has come; draw the rest at once)
        rts
3:
        move.b  0xffff8205.w,%d0
        swap    %d0
        move.b  0xffff8207.w,%d0
        lsl.w   #8,%d0
        move.b  0xffff8209.w,%d0
        sub.l   V_WIN(%a5),%d0
        bpl.s   1f
        moveq   #0,%d0
        rts
1:      cmp.l   #200*LINE,%d0
        bcs.s   2f
        move.w  #200,%d0
        rts
2:      divu    #LINE,%d0
9:      rts


.endif

| ---- sprites: the arrows and Pit ------------------------------------------------------------------
| Put back what the sprites covered in buffer d0, last drawn first.
restore_sprites:
        cmp.w   #1,V_PRIS(%a5)
        beq     fort_restore_far                    | (fortress.s)
        bcs.s   5f
        bsr     clean_src                       | (an upright stage: sprites put back from a clean buffer)
5:      move.l  %a3,-(%sp)
        lea     V_AREA(%a5),%a2                 | buffer d0's area
        move.b  0(%a2,%d0.w),%d0
        and.w   #1,%d0
        lea     V_ORD(%a5),%a3                  | its slots in the order drawn (draw_sprite)
        beq.s   0f
        lea     ORDSIZE(%a3),%a3
0:      move.w  (%a3),%d3
        clr.w   (%a3)+
        moveq   #0,%d1                          | d1: the lines put back (how much there is to draw)
        cmp.w   #4*SLOTS,%d3                    | (the list full: it may lack some, so every slot)
        bcc.s   4f
        move.w  %d0,-(%sp)
        add.w   %d3,%a3
        lsr.w   #2,%d3
        bra.s   2f
1:      move.l  -(%a3),%a2
        bsr.s   rs_one
2:      dbra    %d3,1b
        move.w  (%sp)+,%d0
        cmp.w   #2,V_PRIS(%a5)                  | (an upright stage: then every slot, for those drawn
        beq.s   4f                              | there, which are not in the list: rs_clean)
        move.l  (%sp)+,%a3
        rts
4:      mulu    #SLOTS*SLOT,%d0
        move.l  V_SAVEP(%a5),%a2
        lea     SLOTS*SLOT(%a2),%a2
        add.l   %d0,%a2                         | (over 32 KB: a long add)
        moveq   #SLOTS-1,%d3
3:      lea     -SLOT(%a2),%a2
        bsr.s   rs_one
        dbra    %d3,3b
        move.l  (%sp)+,%a3
        rts
rs_one: move.w  (%a2),%d2                       | a2 = a slot: put its lines back
        beq.s   3f
        bmi.s   rs_clean
.ifdef PROFD
        far     prof8_r,%a4
        add.w   %d2,(%a4)
.endif
        clr.w   (%a2)
        move.l  2(%a2),%a1
        lea     6(%a2),%a0
        bclr    #14,%d2                         | (one word wide: 8 bytes a line)
        bne.s   4f
        add.w   %d2,%d1
        subq.w  #1,%d2
2:      move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        lea     LINE-16(%a1),%a1
        dbra    %d2,2b
3:      rts
4:      add.w   %d2,%d1
        subq.w  #1,%d2
5:      move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        lea     LINE-8(%a1),%a1
        dbra    %d2,5b
        rts
| A slot drawn in an upright stage (bit 15 of its lines; ds_now) holds no lines: the four buffers have the
| same picture, so they come from one without sprites, at the same world lines (clean_src). Outside the
| stage's frame (V_PRIS not 2) the picture has been drawn again: the slot is only emptied.
rs_clean:
        clr.w   (%a2)
        cmp.w   #2,V_PRIS(%a5)
        bne.s   3b
        move.l  2(%a2),%a1
        move.w  6(%a2),%d0                      | its ring line in this buffer, then in the source
        add.w   V_DPH(%a5),%d0
        move.l  V_DLT(%a5),%d4
1:      cmp.w   #RING,%d0
        bcs.s   4f
        sub.w   #RING,%d0
        sub.l   #RING*LINE,%d4
        bra.s   1b
4:      lea     0(%a1,%d4.l),%a0
        bclr    #14,%d2                         | (one word wide)
        beq.s   6f
        and.w   #0x7FFF,%d2
        add.w   %d2,%d1
        subq.w  #1,%d2
5:      move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        lea     LINE-8(%a0),%a0
        lea     LINE-8(%a1),%a1
        dbra    %d2,5b
        rts
6:      and.w   #0x7FFF,%d2
        add.w   %d2,%d1
        subq.w  #1,%d2
2:      move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        lea     LINE-16(%a0),%a0
        lea     LINE-16(%a1),%a1
        dbra    %d2,2b
        rts
| d0 = the buffer to put back: the source is one with no sprites (not it, not V_K) and all its lines (not
| V_PEND). Buffer k holds world line w at ring line (w + V_BOFF[k] - 2k) mod 200: V_DPH is the source's
| ring line less this one's (mod 200), V_DLT the bytes from a ring line here to the same ring line there.
| Keeps d0, d7.
clean_src:
        movem.l %d0/%d7,-(%sp)
        moveq   #-1,%d1
1:      addq.w  #1,%d1
        cmp.w   %d0,%d1
        beq.s   1b
        cmp.w   V_K(%a5),%d1
        beq.s   1b
        cmp.w   V_PEND(%a5),%d1
        beq.s   1b
        lea     V_BOFF(%a5),%a0                 | the phases (V_BOFF - 2k)
        move.w  %d1,%d2
        add.w   %d2,%d2
        move.w  0(%a0,%d2.w),%d2
        sub.w   %d1,%d2
        sub.w   %d1,%d2
        move.w  %d0,%d3
        add.w   %d3,%d3
        move.w  0(%a0,%d3.w),%d3
        sub.w   %d0,%d3
        sub.w   %d0,%d3
        sub.w   %d3,%d2
        bpl.s   2f
3:      add.w   #RING,%d2
        bmi.s   3b
2:      cmp.w   #RING,%d2
        bcs.s   4f
        sub.w   #RING,%d2
        bra.s   2b
4:      move.w  %d2,V_DPH(%a5)
        mulu    #LINE,%d2
        sub.w   %d0,%d1                         | + (source - this) buffers
        muls    #BUFSIZE/2,%d1
        add.l   %d1,%d1
        add.l   %d1,%d2
        move.l  %d2,V_DLT(%a5)
        movem.l (%sp)+,%d0/%d7
        rts

| Draw the sprites draw_sprite has kept (V_SORT), the top band of the picture first, ahead of the beam.
| Within a band the one asked for first (Pit) is drawn last, in front. In an upright stage with the old
| sprites to take off (V_ON), the bands the beam would reach before they are done (ds_split) are left
| for ds_late, after the logic, when the beam has gone past them: they show a frame later, but whole.
| (Drawn ahead of the beam, Monoeyes high in the picture were shown cut or missing.)
ds_flush:
        tst.w   V_SORT(%a5)
        beq     9f
        clr.w   V_SORT(%a5)
        clr.w   V_QN(%a5)
        clr.w   V_LATE(%a5)
        moveq   #0,%d7
        cmp.w   #2,V_PRIS(%a5)
        bne.s   0f
        tst.w   V_ON(%a5)
        beq.s   0f
        bsr     ds_split
0:      move.w  %d7,V_LATE(%a5)
        moveq   #25,%d6
        bsr     ds_pass
        tst.w   V_LATE(%a5)                     | (ds_late still takes old ones off)
        bne.s   9f
        clr.w   V_ON(%a5)
9:      rts

| After the frame's logic and the scroll: the bands ds_flush left, once the beam has gone past them (it
| mostly has by then: a crowded frame's work takes longer than the beam takes to come down a hundred
| lines). If the camera has
| moved, the buffer shown now goes at the VBL (sprite_queue draws the next one at once): only the old
| ones are taken off.
ds_late:
        move.w  V_LATE(%a5),%d7
        beq     9f
        move.w  #2,V_PRIS(%a5)
        move.w  V_OLDK(%a5),%d0                 | (the buffer shown, with the old ones)
        bsr     clean_src
        cmp.w   V_K(%a5),%d0
        bne.s   5f                              | (the camera moved: only the old ones off, at once)
        bsr     sprite_win
        move.w  V_LASTVBL(%a5),%d1              | (wait until each of them is either far enough below the
4:      cmp.w   V_VBL(%a5),%d1                  | beam that the drawing gets there first, or behind it)
        bne.s   5f
        moveq   #0,%d6
        move.b  0xffff8205.w,%d6
        swap    %d6
        move.b  0xffff8207.w,%d6
        lsl.w   #8,%d6
        move.b  0xffff8209.w,%d6
        sub.l   V_WIN(%a5),%d6
        bpl.s   6f
        moveq   #0,%d6
6:      divu    #LINE,%d6
        move.w  %d1,-(%sp)
        bsr     late_ok
        movem.w (%sp)+,%d1                      | (keeps the flags)
        bne.s   4b
5:      move.w  V_OLDK(%a5),%d0
        cmp.w   V_K(%a5),%d0
        beq.s   8f
        moveq   #0,%d7                          | (moved: only the old ones off)
1:      move.l  V_OHL(%a5),%a3
        add.w   %d7,%a3
        bsr     old_list
        addq.w  #1,%d7
        cmp.w   V_LATE(%a5),%d7
        bne.s   1b
        bra.s   3f
8:      moveq   #0,%d7
        move.w  V_LATE(%a5),%d6
        bsr     ds_pass
3:      clr.w   V_LATE(%a5)
        clr.w   V_ON(%a5)
        clr.w   V_PRIS(%a5)
9:      rts

| Z set when ds_late can start with the beam on window line d6 (above the window: 0): in ds_pass's order,
| each old one taken off and new one drawn is either still below the beam when the drawing has done it
| (the work before and its own counted in full: a line drawn one line, one taken off a quarter, two more
| a picture) or behind the beam already when the drawing gets there (the work before counted short:
| three quarters, an eighth). (A fixed wait to line 128 was not enough: with empty bands above, the
| drawing caught up with the beam and the sprites low in the picture went missing for many frames in a
| row; waiting for the lowest one cost many frames.)
late_ok:
        moveq   #0,%d5                          | d5: the work so far in full, d4: counted short
        moveq   #0,%d4
        move.w  V_LATE(%a5),%d7
        moveq   #3,%d1                          | the first four bands' old ones
1:      cmp.w   %d7,%d1
        bcc.s   2f
        bsr.s   lo_old
        bne.s   9f
2:      dbra    %d1,1b
        moveq   #0,%d0
3:      move.w  %d0,%d1                         | the old ones four bands down
        addq.w  #4,%d1
        cmp.w   %d7,%d1
        bcc.s   4f
        bsr.s   lo_old
        bne.s   9f
4:      lea     V_QH(%a5),%a1                   | this band's new ones
        moveq   #0,%d3
        move.b  0(%a1,%d0.w),%d3
5:      beq.s   6f
        lsl.w   #4,%d3
        lea     V_Q-16(%a5),%a0
        add.w   %d3,%a0
        move.w  8(%a0),%d2                      | lines
        move.w  6(%a0),%d1                      | top
        move.w  %d2,%d3                         | behind: bottom <= beam + work short?
        add.w   %d1,%d3
        sub.w   %d6,%d3
        cmp.w   %d4,%d3
        ble.s   7f
        add.w   %d2,%d5                         | else ahead: top > beam + work in full, its own too
        move.w  %d2,%d3
        lsr.w   #2,%d3
        add.w   %d3,%d5
        addq.w  #2,%d5
        move.w  %d1,%d3
        sub.w   %d6,%d3
        cmp.w   %d5,%d3
        bgt.s   8f
        moveq   #1,%d0                          | (neither: not yet)
        rts
7:      add.w   %d2,%d5
        move.w  %d2,%d3
        lsr.w   #2,%d3
        add.w   %d3,%d5
        addq.w  #2,%d5
8:      move.w  %d2,%d3
        lsr.w   #2,%d3
        sub.w   %d3,%d2
        add.w   %d2,%d4
        moveq   #0,%d3
        move.b  11(%a0),%d3
        bra.s   5b
6:      addq.w  #1,%d0
        cmp.w   %d7,%d0
        bcs.s   3b
        moveq   #0,%d0
9:      rts

| late_ok: the old ones of band d1 (V_OHL); Z clear when one is neither
lo_old:
        movem.l %d0/%d1,-(%sp)
        move.l  V_OHL(%a5),%a3
        moveq   #0,%d3
        move.b  0(%a3,%d1.w),%d3
        lsl.w   #3,%d1                          | d1: the band's top line
1:      tst.w   %d3
        beq.s   8f
        subq.w  #1,%d3
        add.w   %d3,%d3
        lea     slot_offs(%pc),%a2
        move.w  0(%a2,%d3.w),%d3
        move.l  V_OAB(%a5),%a2
        add.w   %d3,%a2
        moveq   #0,%d3
        move.b  8(%a2),%d3
        move.w  (%a2),%d2
        bpl.s   1b                              | (taken off already)
        and.w   #0x3FFF,%d2
        move.w  %d1,%d0                         | behind: band's top + 8 + lines <= beam + work short?
        addq.w  #8,%d0
        add.w   %d2,%d0
        sub.w   %d6,%d0
        cmp.w   %d4,%d0
        ble.s   2f
        move.w  %d2,%d0                         | else ahead: its top > beam + work in full
        lsr.w   #2,%d0
        add.w   %d0,%d5
        addq.w  #2,%d5
        move.w  %d1,%d0
        sub.w   %d6,%d0
        cmp.w   %d5,%d0
        bgt.s   3f
        movem.l (%sp)+,%d0/%d1
        moveq   #1,%d2
        rts
2:      move.w  %d2,%d0
        lsr.w   #2,%d0
        add.w   %d0,%d5
        addq.w  #2,%d5
3:      lsr.w   #3,%d2
        add.w   %d2,%d4
        bra.s   1b
8:      movem.l (%sp)+,%d0/%d1
        moveq   #0,%d2
        rts


| The bands' lists of sprites to draw, empty (a list ds_late did not draw)
qh_clear:
        lea     V_QH(%a5),%a0
        moveq   #0,%d0
        moveq   #5,%d1
1:      move.l  %d0,(%a0)+
        dbra    %d1,1b
        move.b  %d0,(%a0)
        rts

| d7 = the first band to draw now: below every band with sprites that the beam, at its line now plus
| the work before it (in lines: a line drawn about one, the old one taken off about a quarter, and the old
| ones four bands down taken off first), would reach first; then moved down past the lowest line of
| anything above it (the old ones are taken as lying where the new ones are, give or take four lines).
| (sp) holds per band the line below everything above it.
ds_split:
        moveq   #0,%d6                          | d6: the beam's line (the window's, 0 above it), plus the
        move.b  0xffff8205.w,%d6                | work so far
        swap    %d6
        move.b  0xffff8207.w,%d6
        lsl.w   #8,%d6
        move.b  0xffff8209.w,%d6
        sub.l   V_WIN(%a5),%d6
        bpl.s   1f
        moveq   #0,%d6
1:      divu    #LINE,%d6
        addq.w  #8,%d6
        lea     -26(%sp),%sp
        moveq   #0,%d4                          | d4: the line below everything so far
        moveq   #0,%d7
        moveq   #0,%d5
        lea     V_QH(%a5),%a1
2:      move.b  %d4,0(%sp,%d5.w)
        moveq   #0,%d3
        move.b  (%a1)+,%d3
        beq.s   5f                              | (nothing in this band)
3:      lsl.w   #4,%d3
        lea     V_Q-16(%a5),%a0
        add.w   %d3,%a0
        move.w  8(%a0),%d1                      | its lines: drawn, and the old one taken off
        add.w   %d1,%d6
        move.w  %d1,%d2
        lsr.w   #2,%d2
        add.w   %d2,%d6
        addq.w  #2,%d6
        add.w   6(%a0),%d1                      | the line below it, and four for the old one
        addq.w  #4,%d1
        cmp.w   %d4,%d1
        ble.s   4f
        move.w  %d1,%d4
4:      moveq   #0,%d3
        move.b  11(%a0),%d3
        bne.s   3b
        move.w  %d5,%d0
        lsl.w   #3,%d0
        sub.w   #32,%d0
        cmp.w   %d0,%d6
        blt.s   5f                              | (ahead of the beam)
        move.w  %d5,%d7
        addq.w  #1,%d7
5:      addq.w  #1,%d5
        cmp.w   #25,%d5
        bne.s   2b
        move.b  %d4,0(%sp,%d5.w)
8:      tst.w   %d7                             | past the lowest line of all above band d7
        beq.s   9f
        moveq   #0,%d0
        move.b  0(%sp,%d7.w),%d0
        addq.w  #7,%d0
        lsr.w   #3,%d0
        cmp.w   #25,%d0
        bls.s   10f
        moveq   #25,%d0
10:     cmp.w   %d7,%d0
        bls.s   9f
        move.w  %d0,%d7
        bra.s   8b
9:      lea     26(%sp),%sp
        rts

| Draw bands d7 up to d6 (not included) of the kept sprites; the old ones (V_ON) are taken off four bands
| ahead of the drawing, those of band d6 and below not when d6 < 25 (they were another pass's)
ds_pass:
        move.l  %a6,-(%sp)
        lea     V_QH(%a5),%a6
        move.l  V_OHL(%a5),%d0
        sub.l   %a6,%d0
        move.l  %d0,V_ODLT(%a5)
        move.l  V_OHL(%a5),%a0
        moveq   #32,%d0
        cmp.w   #25,%d6
        bcc.s   0f
        move.w  %d6,%d0
0:      add.w   %d0,%a0
        move.l  %a0,V_OLIM(%a5)
        lea     0(%a6,%d6.w),%a0
        move.l  %a0,-(%sp)                      | the end
        add.w   %d7,%a6
        tst.w   V_ON(%a5)
        beq.s   1f
        moveq   #3,%d7                          | the first four bands' old ones
5:      move.l  %a6,%a3
        add.l   V_ODLT(%a5),%a3
        add.w   %d7,%a3
        cmp.l   V_OLIM(%a5),%a3
        bcc.s   6f
        move.w  %d7,-(%sp)
        bsr     old_list
        move.w  (%sp)+,%d7
6:      dbra    %d7,5b
1:      cmp.l   (%sp),%a6
        bcc     3f
        tst.w   V_ON(%a5)
        beq.s   4f
        move.l  %a6,%a3
        add.l   V_ODLT(%a5),%a3
        addq.w  #4,%a3
        cmp.l   V_OLIM(%a5),%a3
        bcc.s   4f
        tst.b   (%a3)
        beq.s   4f
        bsr     old_list
4:      moveq   #0,%d5
        move.b  (%a6)+,%d5
        beq     1b
        clr.b   -1(%a6)
2:      lsl.w   #4,%d5
        lea     V_Q-16(%a5),%a3
        add.w   %d5,%a3
        move.l  (%a3)+,%a0
        move.w  (%a3)+,%d0
        move.w  (%a3)+,%d3
        move.w  (%a3)+,%d6
        moveq   #0,%d1
        move.b  (%a3)+,%d1
        moveq   #0,%d5
        move.b  (%a3),%d5
        move.w  %d5,-(%sp)
        bsr     ds_now
        move.w  (%sp)+,%d5
        bne     2b
        bra     1b
3:      addq.l  #4,%sp
        move.l  (%sp)+,%a6
        rts

| Take off the old sprites in the band list at a3 (V_OHA), each from the clean buffer (V_DPH, V_DLT):
| as rs_clean, without its tests.
old_list:
        moveq   #0,%d6
        move.b  (%a3),%d6
        clr.b   (%a3)
1:      tst.w   %d6
        beq     9f
        subq.w  #1,%d6
        add.w   %d6,%d6
        lea     slot_offs(%pc),%a2
        move.w  0(%a2,%d6.w),%d6
        move.l  V_OAB(%a5),%a2
        add.w   %d6,%a2
        moveq   #0,%d6
        move.b  8(%a2),%d6                      | the next in its band
        move.w  (%a2),%d2
        bpl     1b                              | (taken off already)
        clr.w   (%a2)
        move.l  2(%a2),%a1
        move.w  6(%a2),%d0                      | its ring line here, then in the source
        add.w   V_DPH(%a5),%d0
        move.l  V_DLT(%a5),%d4
2:      cmp.w   #RING,%d0
        bcs.s   3f
        sub.w   #RING,%d0
        sub.l   #RING*LINE,%d4
        bra.s   2b
3:      lea     0(%a1,%d4.l),%a0
        bclr    #14,%d2
        beq.s   5f
        and.w   #0x7FFF,%d2
        subq.w  #1,%d2
4:      move.l  (%a0)+,(%a1)+                   | (one word wide)
        move.l  (%a0)+,(%a1)+
        lea     LINE-8(%a0),%a0
        lea     LINE-8(%a1),%a1
        dbra    %d2,4b
        bra     1b
5:      and.w   #0x7FFF,%d2
        subq.w  #1,%d2
6:      move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        move.l  (%a0)+,(%a1)+
        lea     LINE-16(%a0),%a0
        lea     LINE-16(%a1),%a1
        dbra    %d2,6b
        bra     1b
9:      rts

| An upright stage, at the frame's start (the VBL has just come): take off the sprites of buffer V_K and draw
| them where the last frame's logic left them, from the top of the picture down, ahead of the beam. The four
| buffers hold one picture, so what a sprite covered comes from a buffer with no sprites (rs_clean), in any
| order: each old one is taken off just before the drawing reaches its band. With the camera still, the
| new ones go into the other save area; after it moved, V_K is a buffer with none yet.
stage_sprites:
        cmp.w   #3,V_SORT(%a5)                  | (drawn at the last frame's end: sprite_queue)
        bne.s   5f
        clr.w   V_SORT(%a5)
        rts
5:      clr.w   V_ON(%a5)
        move.w  V_K(%a5),%d0
        tst.w   V_W2(%a5)                       | a sideways stage: the buffers' pictures differ, so what
        beq.s   0f                              | the sprites covered is kept: all put back first
        cmp.w   V_OLDK(%a5),%d0
        bne     6f
        bsr     restore_sprites
        bra     6f
0:      move.w  #2,V_PRIS(%a5)
        lea     V_AREA(%a5),%a0
        moveq   #1,%d1
        and.b   0(%a0,%d0.w),%d1                | buffer V_K's area
        cmp.w   V_OLDK(%a5),%d0
        bne.s   8f                              | (the camera moved: V_K has no sprites yet)
        move.w  %d1,%d2
        mulu    #ORDSIZE,%d2
        lea     V_ORD(%a5),%a1
        tst.w   0(%a1,%d2.w)                    | (slots with their lines, from the stage's first picture:
        beq.s   1f                              | all taken off now, in order)
        bsr     restore_sprites
        bra.s   7f
1:      move.w  %d1,%d2                         | its sprites, listed by band as they were drawn
        mulu    #SLOTS*SLOT,%d2
        move.l  V_SAVEP(%a5),%a3
        add.l   %d2,%a3
        move.l  %a3,V_OAB(%a5)
        lea     V_OHA(%a5),%a3
        tst.w   %d1
        beq.s   2f
        lea     32(%a3),%a3
2:      move.l  %a3,V_OHL(%a5)
        move.w  #1,V_ON(%a5)
        bsr     clean_src
7:      move.w  V_K(%a5),%d0                    | the new ones into the other area
        lea     V_AREA(%a5),%a0
        bchg    #0,0(%a0,%d0.w)
        moveq   #1,%d1
        and.b   0(%a0,%d0.w),%d1
8:      lea     V_OHA(%a5),%a3                  | its lists, empty
        tst.w   %d1
        beq.s   9f
        lea     32(%a3),%a3
9:      move.l  %a3,V_OHP(%a5)
        moveq   #0,%d1
        moveq   #7,%d2
3:      move.l  %d1,(%a3)+
        dbra    %d2,3b
6:      pmark 5
        cmp.w   #2,V_SORT(%a5)                  | (listed at the last frame's end: sprite_queue)
        bne.s   5f
        move.w  #1,V_SORT(%a5)
        bsr     sprite_win
        bra.s   4f
5:      move.w  #1,V_SORT(%a5)
        clr.w   V_QN(%a5)
        bsr     qh_clear
        bsr     draw_sprites
4:      pmark 6
        pbeg
        bsr     ds_flush
        pend 7
        pmark 7
        clr.w   V_PRIS(%a5)
        rts

| At a frame's end (the upright and sideways stages, the sky): the sprites of the next picture listed
| for ds_flush (V_SORT 2), so that the next frame's start goes straight to the drawing. Listing them took
| up to 14,000 cycles there, and the beam overtook the drawing of sprites high in the picture: they
| were shown cut or missing.
| After the camera has moved in an upright stage the next buffer is not on screen until the VBL: its
| sprites are drawn into it at once, and the next frame's start leaves them (V_SORT 3).
sprite_queue:
        cmp.w   #3,V_STAGE(%a5)                 | (the fortress draws its own way)
        beq.s   9f
        tst.w   V_W2(%a5)
        bne.s   1f
        tst.b   V_SKYMODE(%a5)
        bne.s   1f
        move.w  V_K(%a5),%d0
        cmp.w   V_OLDK(%a5),%d0
        beq.s   1f
        bsr     stage_sprites
        move.w  #3,V_SORT(%a5)
        bra.s   8f
1:      move.w  #2,V_SORT(%a5)
        clr.w   V_QN(%a5)
        bsr     qh_clear
        bsr     draw_sprites
8:
9:      rts
| V_WIN (and V_WINR in an upright stage) for buffer V_K, as draw_sprites sets them
sprite_win:
        move.w  V_K(%a5),%d1
        move.w  V_DISP(%a5),%d0
        bsr     window
        move.l  %a0,V_WIN(%a5)
        cmp.w   #2,V_PRIS(%a5)
        bne.s   9f
        bsr     winr
9:      rts

| V_WIN, V_WINR: buffer V_K's window and the ring line it starts at
winr:
        move.w  V_K(%a5),%d1
        move.w  V_DISP(%a5),%d0
        bsr     window
        move.l  %a0,V_WIN(%a5)
        move.l  %a0,%d0
        sub.l   V_BUF(%a5),%d0
        move.w  V_K(%a5),%d1
        mulu    #BUFSIZE/2,%d1
        sub.l   %d1,%d0
        sub.l   %d1,%d0
        divu    #LINE,%d0
        move.w  %d0,V_WINR(%a5)
        rts

| Draw the arrows and Pit into buffer V_K at its window.
draw_sprites:
.ifdef PROF1
        rts
.endif
        move.w  V_K(%a5),%d1
        move.w  V_DISP(%a5),%d0
        bsr     window
        move.l  %a0,V_WIN(%a5)
        cmp.w   #2,V_PRIS(%a5)                  | (an upright stage: the window's first ring line)
        bne.s   0f
        bsr     winr
0:      cmp.w   #3,V_STAGE(%a5)                 | (the fortress's swords: behind him)
        bne.s   0f
        cmp.w   #0x50,V_FKIND(%a5)
        bcs.s   0f
        cmp.w   #0x60,V_FKIND(%a5)
        bcc.s   0f
        bsr     draw_swords_far
0:      cmp.w   #3,V_STAGE(%a5)                 | (the boss's room: all of it behind him)
        bne.s   0f
        cmp.w   #0xF0,V_FKIND(%a5)
        bcs.s   0f
        bsr     draw_boss_far
0:      pbeg
        bsr     draw_pit
        pend 0                                  | first, so the time between taking him off and putting him
        moveq   #0,%d7                          | back is short (the beam may be on the screen): arrows 2, 3
        tst.w   V_HAM(%a5)                      | (the hammer in hand: no first arrow; fortmore.s draws it)
        beq.s   1f
        moveq   #1,%d7
1:      move.w  %d7,%d0
        lsl.w   #2,%d0
        lea     V_ARR(%a5,%d0.w),%a2
        move.b  1(%a2),%d0                      | flags: bit 7 flying
        bpl.s   3f
        and.w   #0x0E,%d0
        moveq   #0,%d1                          | up
        cmp.w   #4,%d0
        bne.s   2f
        moveq   #1,%d1                          | right
2:      cmp.w   #0x0C,%d0
        bne.s   4f
        moveq   #2,%d1                          | left
4:      mulu    #80,%d1
        far     stage_table,%a0
        add.l   #arrow_gfx-stage_table,%a0
        add.w   %d1,%a0
        moveq   #0,%d3                          | ST line: y + 1 - VIEW_TOP + lag
        move.b  (%a2),%d3
        addq.w  #1,%d3
        bsr     nes_row
        moveq   #0,%d0
        move.b  3(%a2),%d0
        moveq   #8,%d6
        move.w  %d7,%d1
        add.w   #0x82,%d1                       | (8 pixels wide)
        movem.l %d7,-(%sp)
        bsr     draw_sprite
        movem.l (%sp)+,%d7
3:      addq.w  #1,%d7
        cmp.w   #2,%d7
        bne.s   1b
        bsr     draw_flames                     | slots 15-17
        bsr     draw_crystals                   | slots 38, 39
        cmp.w   #3,V_STAGE(%a5)
        bne.s   draw_stage_sprites
        bsr     draw_fmore_far                  | the fortress: the map, the hammer
        cmp.w   #0x16,V_FLAY(%a5)
        beq     draw_shop_far                   | its shop: the keeper and the items (slots 4-7)
        bra     draw_fort_far                       | its enemies: slots 26-33
draw_stage_sprites:
        tst.b   V_SKYMODE(%a5)
        beq.s   4f
        bsr     draw_sky_far
        bra     draw_sprites_return
4:
        pbeg
        bsr     draw_flock                      | slots 18-25
        pend 1
        pbeg
        bsr     draw_walkers                    | slots 4-11
        pend 2
        bsr     draw_jumper                     | slots 12-14, 34-36
        pbeg
        bsr     draw_shot                       | slot 37
        pend 4
        pbeg
        bsr     draw_group2                     | slots 26-33
        pend 5
        pbeg
        bsr     draw_item                       | slot 40
        pend 6
        rts

| The fire arrows' flames (slots 15, 16): pose by the turn ($D893); with the fire arrows working and the first
| flame not flying, a flame beside Pit (slot 17, $D797: by the frame, above him while up is held, else at
| y - 8 and 10 pixels to the side he faces; none while the pose's tile and arrow_wait share a bit)
draw_flames:
        moveq   #0,%d7
1:      move.w  %d7,%d0
        lsl.w   #2,%d0
        lea     V_FLM(%a5),%a2
        add.w   %d0,%a2
        tst.b   1(%a2)
        bpl.s   2f
        moveq   #0,%d0
        move.b  2(%a2),%d0
        lsr.b   #6,%d0
        moveq   #0,%d3
        move.b  (%a2),%d3
        move.b  3(%a2),%d4
        moveq   #15,%d1
        add.w   %d7,%d1
        bsr.s   8f
2:      addq.w  #1,%d7
        cmp.w   #2,%d7
        bne.s   1b
        btst    #0,V_WON(%a5)
        beq     9f
        tst.b   V_FLM+1(%a5)
        bmi.s   9f
        move.w  V_FC(%a5),%d0
        lsr.w   #2,%d0
        and.w   #3,%d0
        lea     flame_tiles(%pc),%a0
        move.b  0(%a0,%d0.w),%d1
        and.b   V_AW+1(%a5),%d1
        bne.s   9f
        moveq   #0,%d3
        move.b  PY(%a5),%d3
        move.b  PX(%a5),%d4
        btst    #HELD_U,V_HELD+1(%a5)
        beq.s   3f
        tst.b   V_WON(%a5)
        bmi.s   3f
        sub.w   #0x18,%d3
        bra.s   5f
3:      subq.w  #8,%d3
        add.b   #10,%d4
        tst.b   XS(%a5)
        bpl.s   5f
        sub.b   #20,%d4
5:      moveq   #17,%d1
8:      mulu    #80,%d0                         | picture d0 at NES (d3, d4), slot d1
        far     stage_table,%a0
        add.l   #flame_gfx-stage_table,%a0
        add.w   %d0,%a0
7:      addq.w  #1,%d3
        bsr     nes_row
        moveq   #0,%d0
        move.b  %d4,%d0
        moveq   #8,%d6
        or.w    #0x80,%d1                       | (8 pixels wide)
        movem.l %d7,-(%sp)
        bsr     draw_sprite
        movem.l (%sp)+,%d7
9:
draw_sprites_return:
        rts
| the crystals (slots 38, 39; $D93D: tile $99)
draw_crystals:
        moveq   #0,%d7
1:      move.w  %d7,%d0
        lsl.w   #2,%d0
        lea     V_CRY(%a5),%a2
        add.w   %d0,%a2
        tst.b   1(%a2)
        bpl.s   2f
        moveq   #0,%d3
        move.b  (%a2),%d3
        move.b  3(%a2),%d4
        moveq   #38,%d1
        add.w   %d7,%d1
        far     stage_table,%a0
        add.l   #crystal_gfx-stage_table,%a0
        bsr.s   7b
2:      addq.w  #1,%d7
        cmp.w   #2,%d7
        bne.s   1b
        rts

flame_tiles:                                    | $D8B7: the four poses' tiles
        .byte   0x3B,0x3A,0x3B,0x3A
        .even

draw_pit:
        far     stage_table,%a0            | Pit's head (the top 8 lines, shifted in the air)
        add.l   #pit_frames-stage_table,%a0
        move.w  V_POSE(%a5),%d0
        mulu    #PIT_LINES*10,%d0
        add.l   %d0,%a0
        moveq   #3,%d0                          | hurt: his palette cycles ($DD16)
        and.w   V_INV(%a5),%d0
        bne.s   1f
        moveq   #7,%d0                          | else his colours by strength ($C3E0: 4 at most)
        and.w   V_STR(%a5),%d0
        beq.s   0f
        cmp.w   #5,%d0
        bcs.s   2f
        moveq   #4,%d0
2:      addq.w  #3,%d0
1:      bsr     pit_recol
0:
        tst.w   V_EGG(%a5)
        bne     draw_egg_far                        | (fortobj.s)
        move.w  V_PY(%a5),%d3
        sub.w   #16,%d3
        bsr     nes_row
        move.w  V_PX(%a5),%d0
        subq.w  #4,%d0
        add.w   V_HSHIFT(%a5),%d0
        and.w   #0xFF,%d0
        moveq   #8,%d6
        moveq   #0,%d1
        move.l  %a0,-(%sp)
        move.w  %d3,-(%sp)
        bsr     draw_sprite
        move.w  (%sp)+,%d3
        move.l  (%sp)+,%a0
        lea     80(%a0),%a0                     | his body
        addq.w  #8,%d3
        move.w  V_PX(%a5),%d0
        subq.w  #4,%d0
        and.w   #0xFF,%d0
        moveq   #PIT_LINES-8,%d6
        moveq   #1,%d1
        bra     draw_sprite

        .include "recol.s"                      | pit_recol (made by tools/make_w1.py)

| ds_now for Pit in an upright stage: drawn only where the background is the NES's backdrop (ST colour
| 0), so the bushes, pillars and the rest of the stage's picture stand in front of him, as on the NES,
| whose Pit has the sprites' priority bit set. The backdrop is read from a buffer with no sprites
| (clean_src for V_K: when the camera has moved V_PEND is the old one) at the same world line. a0 picture, a1 first line, d2 its ring line, d5 shift,
| d6 lines, d7 group.
bh_draw:
        move.w  %d2,%d0                         | the key: his first line in the world (bh_hit)
        sub.w   V_WINR(%a5),%d0
        add.w   V_DISP(%a5),%d0
        bsr     bh_hit
        subq.w  #1,%d1
        beq.s   bh_kept                         | (the masks as last time)
        bpl     ds_plain                        | (nothing in front of him, as last time)
        move.l  %a6,-(%sp)
        move.l  V_DLT(%a5),-(%sp)               | (V_DPH and V_DLT are old_list's: kept)
        move.w  V_DPH(%a5),-(%sp)
        move.w  V_K(%a5),%d0                    | a buffer not V_K, V_PEND or (still: = V_K) V_OLDK
        movem.l %d2-%d6/%a0-%a1,-(%sp)
        bsr     clean_src
        movem.l (%sp)+,%d2-%d6/%a0-%a1
        add.w   V_DPH(%a5),%d2                  | the source's ring line, and the bytes there from here
        move.l  V_DLT(%a5),%d1
5:      cmp.w   #RING,%d2
        bcs.s   6f
        sub.w   #RING,%d2
        sub.l   #RING*LINE,%d1
        bra.s   5b
6:      lea     0(%a1,%d1.l),%a6
        move.w  (%sp)+,V_DPH(%a5)
        move.l  (%sp)+,V_DLT(%a5)
bh_filled:
        bsr     bh_fill
        subq.w  #1,%d1
        beq.s   bh_loop
        move.l  (%sp)+,%a6                      | (nothing in front of him)
        bra     ds_plain
bh_kept:
        move.l  %a6,-(%sp)
        move.l  %a4,%a6
bh_loop:                                        | (a6 on the stack, a6 the masks of his lines: bh_fill)
        lea     8(%a1),%a2                      | second group, or a scratch place at the right edge
        move.w  #LINE-8,%a4
        cmp.w   #15,%d7
        bne.s   7f
        lea     V_SCR(%a5),%a2
        move.w  #-8,%a4
7:      subq.w  #1,%d6
        tst.w   %d5
        beq     bh_one
        cmp.w   #8,%d5
        bhi     bh_left
8:      moveq   #0,%d0                          | d0: drawn there (rotated as ds_now's: the first
        move.w  (%a0)+,%d0                      | group low, what spills into the second high), not
        ror.l   %d5,%d0                         | where the background has colour
        and.l   (%a6)+,%d0
        move.l  %d0,%d3                         | d3: kept (first low), d4: kept in the second
        not.l   %d3
        swap    %d3
        move.w  %d3,%d4
        swap    %d3
        .rept   3                               | planes 0-2
        moveq   #0,%d1
        move.w  (%a0)+,%d1
        ror.l   %d5,%d1
        and.l   %d0,%d1
        and.w   %d3,(%a1)
        or.w    %d1,(%a1)+
        swap    %d1
        and.w   %d4,(%a2)
        or.w    %d1,(%a2)+
        .endr
        addq.w  #2,%a0                          | plane 3 (sprites use colours 0-7)
        and.w   %d3,(%a1)+
        and.w   %d4,(%a2)+
        lea     LINE-8(%a1),%a1
        add.w   %a4,%a2
        dbra    %d6,8b
        move.l  (%sp)+,%a6
        rts
bh_one:                                         | not shifted: the first word only (half the time)
        move.w  (%a0)+,%d0
        move.l  (%a6)+,%d3
        and.w   %d3,%d0
        move.w  %d0,%d3
        not.w   %d3
        .rept   3
        move.w  (%a0)+,%d1
        and.w   %d0,%d1
        and.w   %d3,(%a1)
        or.w    %d1,(%a1)+
        .endr
        addq.w  #2,%a0
        and.w   %d3,(%a1)+
        lea     LINE-8(%a1),%a1
        dbra    %d6,bh_one
        move.l  (%sp)+,%a6
        rts
bh_left:                                        | shifts 9-15 as 7-1 to the left (fewer cycles): the first
        neg.w   %d5                             | group high, the second low, the masks swapped to match
        add.w   #16,%d5
8:      moveq   #0,%d0
        move.w  (%a0)+,%d0
        lsl.l   %d5,%d0
        move.l  (%a6)+,%d3
        swap    %d3
        and.l   %d3,%d0
        move.l  %d0,%d3                         | d4: kept in the second, d3: kept in the first
        not.l   %d3
        move.w  %d3,%d4
        swap    %d3
        .rept   3
        moveq   #0,%d1
        move.w  (%a0)+,%d1
        lsl.l   %d5,%d1
        and.l   %d0,%d1
        and.w   %d4,(%a2)
        or.w    %d1,(%a2)+
        swap    %d1
        and.w   %d3,(%a1)
        or.w    %d1,(%a1)+
        .endr
        addq.w  #2,%a0
        and.w   %d4,(%a2)+
        and.w   %d3,(%a1)+
        lea     LINE-8(%a1),%a1
        add.w   %a4,%a2
        dbra    %d6,8b
        move.l  (%sp)+,%a6
        rts

| the masks kept for Pit (bh_hit, bh_fill) forgotten: the picture under him changes (a new stage, a room)
bh_forget:
        clr.l   V_BHKEY+4(%a5)
        clr.l   V_BHKEY+12(%a5)
        lea     V_BHT(%a5),%a0
        moveq   #31,%d0
0:      move.l  #-1,(%a0)+
        dbra    %d0,0b
        rts
| bh_draw, bh_room: what is known for slot d4 with key d0 (his first line), d6 lines, group d7? d1: 0
| nothing, 1 his lines' masks at a4, 2 nothing in front of him (the plain drawing). Uses a2.
bh_hit:
        moveq   #1,%d1
        and.b   %d4,%d1
        lea     V_BHKEY(%a5),%a2
        lsl.w   #3,%d1
        add.w   %d1,%a2
        move.l  %a2,V_BHKP(%a5)
        move.w  %d0,V_BHKL(%a5)
        moveq   #31,%d1
        and.w   %d0,%d1
        lsl.w   #2,%d1
        lea     V_BHM(%a5),%a4
        add.w   %d1,%a4
        moveq   #0,%d1
        cmp.w   (%a2),%d0
        bne.s   9f
        cmp.w   2(%a2),%d6
        bne.s   9f
        cmp.w   4(%a2),%d7
        bne.s   9f
        move.w  6(%a2),%d1
9:      rts
| bh_fill: his lines' masks for bh_hit's key, d6 lines, group d7, from the clean copy at a6. The background at
| a place does not change, so each line's mask is kept (V_BHM at line & 31, tagged in V_BHT, both twice: a
| picture reads them straight on) and only lines not seen before are read: Pit standing or walking along a
| block reads none, and jumping only the lines he reaches. d1: 1 the masks at a6, 2 none with colour (the
| plain drawing); kept for the key (bh_key). Uses d0-d3, a2, a4.
bh_fill:
        movem.l %d4-%d7/%a3,-(%sp)
        move.w  V_BHKL(%a5),%d0
        moveq   #31,%d1
        and.w   %d0,%d1
        and.w   #0x0FFF,%d0
        ror.w   #4,%d7
        or.w    %d7,%d0                         | d0: the first line's tag
        lea     V_BHT(%a5),%a3
        add.w   %d1,%a3
        add.w   %d1,%a3
        lea     V_BHM(%a5),%a4
        moveq   #32,%d7
        sub.w   %d1,%d7                         | d7: lines to the first copy's end
        lsl.w   #2,%d1
        add.w   %d1,%a4
        move.l  %a4,-(%sp)
        move.l  %a6,%a2
        moveq   #-1,%d4                         | d4: all the masks ANDed
        move.w  %d6,%d1
        subq.w  #1,%d1
        move.w  #128,%d5                        | d5, d6: the other copy, after the first, then before
        moveq   #64,%d6
1:      cmp.w   (%a3),%d0
        beq.s   3f
        move.l  8(%a2),%d3                      | the background that is not the backdrop: the second
        or.l    12(%a2),%d3                     | group's planes ORed together high, the first's low
        move.w  %d3,%d2
        swap    %d3
        or.w    %d2,%d3
        swap    %d3
        move.l  (%a2),%d2
        or.l    4(%a2),%d2
        move.w  %d2,%d3
        swap    %d2
        or.w    %d2,%d3
        not.l   %d3
        move.w  %d0,(%a3)
        move.w  %d0,0(%a3,%d6.w)
        move.l  %d3,(%a4)
        move.l  %d3,0(%a4,%d5.w)
3:      and.l   (%a4)+,%d4
        addq.w  #2,%a3
        addq.w  #1,%d0
        lea     LINE(%a2),%a2
        subq.w  #1,%d7
        bne.s   4f
        neg.w   %d5
        neg.w   %d6
4:      dbra    %d1,1b
        move.l  (%sp)+,%a6
        moveq   #1,%d1
        not.l   %d4
        bne.s   5f
        moveq   #2,%d1
5:      movem.l (%sp)+,%d4-%d7/%a3
| bh_hit's key kept with what is known (d1). Uses a2.
bh_key:
        move.l  V_BHKP(%a5),%a2
        move.w  V_BHKL(%a5),(%a2)+
        move.w  %d6,(%a2)+
        move.w  %d7,(%a2)+
        move.w  %d1,(%a2)
        rts

| ds_now for Pit in a chamber of World 1 or 3 (the NES's $0722 bit 7 there, as in the upright stages; not in
| World 2's rooms or the fortress): the backdrop read from buffer 1 at the same place, which holds the room
| without sprites. Registers as bh_draw's, d2 the window line.
bh_room:
        move.w  %d2,%d0                         | (the key: the window line; bh_forget as the room starts
        bsr     bh_hit                          | and ends)
        subq.w  #1,%d1
        beq     bh_kept
        bpl     ds_plain
        move.l  %a6,-(%sp)
        move.l  %a1,%a6
        sub.l   V_WIN(%a5),%a6
        add.l   V_PWIN(%a5),%a6
        bra     bh_filled


| d3 = NES screen line -> ST line in the window (the view starts at NES line 32; lag of the display)
nes_row:
        sub.w   #VIEW_TOP,%d3
        add.w   V_CAM(%a5),%d3
        add.w   #VIEW_TOP,%d3
        sub.w   V_DISP(%a5),%d3
        rts

| Draw a 16-pixel-wide masked picture: a0 = lines of (mask, 4 planes), d6 = lines, d3 = first ST line
| (may be off the screen), d0 = x in the playfield (0-255), d1 = save slot, + $80 for a picture whose right
| 8 pixels are empty. Saves what it covers.
draw_sprite:
        tst.w   V_SORT(%a5)
        beq     ds_now
        move.w  V_QN(%a5),%d2                   | kept for ds_flush (when there is room)
        cmp.w   #SLOTS,%d2
        bcs.s   0f
        cmp.w   #2,V_SORT(%a5)                  | (listed at a frame's end: nothing set up to draw it)
        bne     ds_now
        rts
0:
        addq.w  #1,V_QN(%a5)
        move.w  %d2,%d4
        lsl.w   #4,%d4
        lea     V_Q(%a5),%a3
        add.w   %d4,%a3
        move.l  %a0,(%a3)+
        move.w  %d0,(%a3)+
        move.w  %d3,(%a3)+
        move.w  %d6,(%a3)+
        move.b  %d1,(%a3)+
        move.w  %d3,%d4                         | its band: before the others of that band
        bpl.s   1f
        moveq   #0,%d4
1:      lsr.w   #3,%d4
        cmp.w   #24,%d4
        bls.s   2f
        moveq   #24,%d4
2:      lea     V_QH(%a5),%a2
        add.w   %d4,%a2
        move.b  (%a2),(%a3)
        addq.w  #1,%d2
        move.b  %d2,(%a2)
        rts
.ifdef PROFD
ds_now: move.w  %sr,-(%sp)
        clr.w   -(%sp)
        move.b  0xfffffa1f.w,1(%sp)
        bsr.s   ds_now0
        moveq   #0,%d2
        move.b  0xfffffa1f.w,%d2
        neg.w   %d2
        add.w   (%sp)+,%d2
        and.w   #255,%d2
        far     prof8_d,%a4
        add.w   %d2,(%a4)
        move.w  (%sp)+,%sr
        rts
.endif
slot_offs:                                      | a slot's place in its area
        .set    slotn,0
        .rept   SLOTS
        .word   slotn*SLOT
        .set    slotn,slotn+1
        .endr
.ifdef PROFD
ds_now0:
.else
ds_now:
.endif
        moveq   #0x7F,%d2                       | the save slot of buffer V_K: its area, then the slot
        and.w   %d1,%d2                         | (d4 keeps bit 7: a picture 8 pixels wide)
        move.w  %d1,%d4
        move.w  V_K(%a5),%d1
        lea     V_AREA(%a5),%a3
        move.l  V_SAVEP(%a5),%a2
        btst    #0,0(%a3,%d1.w)
        beq.s   0f
        add.l   #SLOTS*SLOT,%a2
0:      add.w   %d2,%d2
        move.w  slot_offs(%pc,%d2.w),%d2
        lea     0(%a2,%d2.w),%a3
        add.w   V_SLOFF(%a5),%a3
        clr.w   (%a3)
        add.w   V_XOFF(%a5),%d0                 | (a sideways stage: the picture is up to a pixel behind
        cmp.w   #256,%d0                        | the camera)
        bcc     9f
        tst.w   (%a0)                           | empty lines at the top (mask 0): left out
        bne.s   12f
11:     lea     10(%a0),%a0
        addq.w  #1,%d3
        subq.w  #1,%d6
        ble     9f
        tst.w   (%a0)
        beq.s   11b
12:     move.w  %d6,%d1                         | and at the bottom
        lsl.w   #2,%d1
        add.w   %d6,%d1
        add.w   %d1,%d1
        lea     -10(%a0,%d1.w),%a2
        tst.w   (%a2)
        bne.s   14f
13:     subq.w  #1,%d6
        lea     -10(%a2),%a2
        tst.w   (%a2)
        beq.s   13b
14:
        move.w  V_CLIPT(%a5),%d1                | clip to the picture's lines (0-199; 4-195 sideways)
        sub.w   %d3,%d1
        ble.s   1f
        sub.w   %d1,%d6
        add.w   %d1,%d3
        mulu    #10,%d1
        add.w   %d1,%a0
1:      move.w  %d3,%d1
        add.w   %d6,%d1
        sub.w   V_CLIPB(%a5),%d1
        ble.s   2f
        sub.w   %d1,%d6
2:      tst.w   %d6
        ble     9f
        move.w  %d0,%d5
        and.w   #15,%d5                         | shift
        lsr.w   #4,%d0
        move.w  %d0,%d7                         | group 0-15
        lsl.w   #3,%d0
        move.w  %d3,%d2                         | (the window line, for an upright stage's slot)
        mulu    #LINE,%d3
        move.l  V_WIN(%a5),%a1
        add.l   %d3,%a1
        lea     PF(%a1,%d0.w),%a1               | first line, first group
.ifdef PROFD
        far     prof8_n,%a4
        addq.w  #1,(%a4)+
        add.w   %d6,(%a4)
.endif
        move.w  %d6,(%a3)+                      | save what is under it
        move.l  %a1,(%a3)+
        tst.w   V_PRIS(%a5)                     | (the fortress: only where; a clean copy puts it back)
        beq.s   33f
        cmp.w   #2,V_PRIS(%a5)
        bne     31f
        or.w    #0x8000,-6(%a3)                 | an upright stage: the ring line, no lines (rs_clean),
        move.l  V_OHP(%a5),%a4                  | no list of the order (restore_sprites goes through
        move.w  %d2,%d0                         | every slot), into its band's list (stage_sprites)
        lsr.w   #3,%d0
        add.w   %d0,%a4
        move.b  (%a4),2(%a3)
        moveq   #0x7F,%d0
        and.b   %d4,%d0
        addq.b  #1,%d0
        move.b  %d0,(%a4)
        add.w   V_WINR(%a5),%d2
        move.w  %d2,(%a3)
        tst.w   %d5                             | (bit 14: one word wide, as drawn below)
        beq.s   34f
        cmp.w   #8,%d5
        bhi.s   31f
        tst.b   %d4
        bpl.s   31f
34:     or.w    #0x4000,-6(%a3)
        bra.s   31f
33:
        move.w  V_K(%a5),%d0                    | the slot into its area's list of slots in the order
        lea     V_AREA(%a5),%a2                 | drawn: restore_sprites goes back through it
        lea     V_ORD(%a5),%a4
        btst    #0,0(%a2,%d0.w)
        beq.s   30f
        lea     ORDSIZE(%a4),%a4
30:     move.w  (%a4),%d0
        cmp.w   #4*SLOTS,%d0
        bcc.s   32f
        addq.w  #4,(%a4)
        lea     -6(%a3),%a2
        move.l  %a2,2(%a4,%d0.w)
32:     move.l  %a1,%a2
        move.w  %d6,%d0
        subq.w  #1,%d0
        tst.w   %d5                             | (one word wide, as drawn below: 8 bytes a line, bit 14)
        beq.s   35f
        cmp.w   #8,%d5
        bhi.s   3f
        tst.b   %d4
        bpl.s   3f
35:     or.w    #0x4000,-6(%a3)
36:     move.l  (%a2)+,(%a3)+
        move.l  (%a2)+,(%a3)+
        lea     LINE-8(%a2),%a2
        dbra    %d0,36b
        bra.s   31f
3:      move.l  (%a2)+,(%a3)+
        move.l  (%a2)+,(%a3)+
        move.l  (%a2)+,(%a3)+
        move.l  (%a2)+,(%a3)+
        lea     LINE-16(%a2),%a2
        dbra    %d0,3b
31:
.ifdef NOBH
        bra     ds_plain                        | (a check build: Pit always in front, to time the difference)
.endif
        cmp.w   #2,V_PRIS(%a5)                  | an upright stage: Pit (slots 0, 1) is behind the background,
        bne.s   38f                             | as on the NES (his sprites' priority bit, $20)
        moveq   #0x7E,%d0
        and.b   %d4,%d0
        beq     bh_draw
        bra.s   37f
38:     tst.w   V_RBHON(%a5)                    | a chamber of World 1 or 3: the same against buffer 1,
        beq.s   37f                             | the room's clean copy
        moveq   #0x7E,%d0
        and.b   %d4,%d0
        beq     bh_room
37:
ds_plain:
.ifdef BLIT
        bra     blit_draw                       | (a blitter: the picture drawn by it)
.endif
        lea     8(%a1),%a2                      | second group, or a scratch place at the right edge
        move.w  #LINE-8,%a4
        cmp.w   #15,%d7
        bne.s   4f
        lea     V_SCR(%a5),%a2
        move.w  #-8,%a4
4:      subq.w  #1,%d6
        cmp.w   #8,%d5                          | shifts 9-15 as 7-1 to the left (fewer cycles)
        bhi     6f
        tst.w   %d5                             | (not shifted: the first word only)
        beq     8f
        tst.b   %d4                             | 8 pixels wide and not past the first word: that word
        bmi     8f                              | only (half the time)
5:      moveq   #0,%d0                          | mask: 1 = keep the background
        move.w  (%a0)+,%d0
        ror.l   %d5,%d0                         | (rotated: the first word low, what spills into the
        not.l   %d0                             | second high)
        swap    %d0
        move.w  %d0,%d4
        swap    %d0
| the planes, unrolled
        moveq   #0,%d1
        move.w  (%a0)+,%d1
        ror.l   %d5,%d1
        and.w   %d0,(%a1)
        or.w    %d1,(%a1)+
        swap    %d1
        and.w   %d4,(%a2)
        or.w    %d1,(%a2)+
        moveq   #0,%d1
        move.w  (%a0)+,%d1
        ror.l   %d5,%d1
        and.w   %d0,(%a1)
        or.w    %d1,(%a1)+
        swap    %d1
        and.w   %d4,(%a2)
        or.w    %d1,(%a2)+
        moveq   #0,%d1
        move.w  (%a0)+,%d1
        ror.l   %d5,%d1
        and.w   %d0,(%a1)
        or.w    %d1,(%a1)+
        swap    %d1
        and.w   %d4,(%a2)
        or.w    %d1,(%a2)+
        addq.w  #2,%a0                          | plane 3: sprites use colours 0-7, so it is
        and.w   %d4,(%a2)+                      | only cleared under the mask
        and.w   %d0,(%a1)+
        lea     LINE-8(%a1),%a1
        add.w   %a4,%a2
        dbra    %d6,5b
        rts
6:      neg.w   %d5
        add.w   #16,%d5
7:      moveq   #0,%d0
        move.w  (%a0)+,%d0
        lsl.l   %d5,%d0
        not.l   %d0
        move.w  %d0,%d4
        swap    %d0
        moveq   #0,%d1
        move.w  (%a0)+,%d1
        lsl.l   %d5,%d1                         | (the same: w << (16 - shift))
        and.w   %d4,(%a2)
        or.w    %d1,(%a2)+
        swap    %d1
        and.w   %d0,(%a1)
        or.w    %d1,(%a1)+
        moveq   #0,%d1
        move.w  (%a0)+,%d1
        lsl.l   %d5,%d1                         | (the same: w << (16 - shift))
        and.w   %d4,(%a2)
        or.w    %d1,(%a2)+
        swap    %d1
        and.w   %d0,(%a1)
        or.w    %d1,(%a1)+
        moveq   #0,%d1
        move.w  (%a0)+,%d1
        lsl.l   %d5,%d1                         | (the same: w << (16 - shift))
        and.w   %d4,(%a2)
        or.w    %d1,(%a2)+
        swap    %d1
        and.w   %d0,(%a1)
        or.w    %d1,(%a1)+
        addq.w  #2,%a0                          | plane 3: sprites use colours 0-7, so it is
        and.w   %d4,(%a2)+                      | only cleared under the mask
        and.w   %d0,(%a1)+
        lea     LINE-8(%a1),%a1
        add.w   %a4,%a2
        dbra    %d6,7b
9:      rts
.ifdef BLIT
| The blitter (a Mega ST's, an STE's) draws a picture: a0 its lines (mask, four planes: 10 bytes a line),
| a1 the first line's first group, d5 the shift, d6 the lines, d4 bit 7 an 8-pixel picture, d7 the group.
| Each plane: the mask's place cleared (!S AND D), then planes 0-2 ORed in (plane 3 stays clear: the
| sprites use colours 0-7); the source is one word a line, shifted by the skew into one or two words
| (the second without a read of its own, NFSR), cut by the end masks. HOG mode: the CPU waits.
blit_draw:
        lea     0xffff8a20.w,%a2
        clr.w   (%a2)+                          | 8A20 source x step (one read a line)
        move.w  #10,(%a2)+                      | 8A22 source y step
        addq.w  #4,%a2
        moveq   #-1,%d0
        lsr.w   %d5,%d0
        move.w  %d0,(%a2)+                      | 8A28 end mask 1: the bits of this word
        move.w  #-1,(%a2)+                      | 8A2A
        not.w   %d0
        move.w  %d0,(%a2)+                      | 8A2C end mask 3: what spills into the second
        move.w  #8,(%a2)+                       | 8A2E destination x step: the same plane's next word
        move.b  #2,0xffff8a3a.w                 | HOP: the source only
        move.w  %d5,%d0                         | one word or two
        beq.s   1f                              | (not shifted)
        cmp.w   #15,%d7
        beq.s   1f                              | (the right edge: the margin stays as it is)
        tst.b   %d4
        bpl.s   2f
        cmp.w   #8,%d5
        bhi.s   2f
1:      move.w  #LINE,(%a2)+                    | 8A30: one word a line
        addq.w  #4,%a2
        move.w  #1,(%a2)                        | 8A36
        bra.s   3f
2:      move.w  #LINE-8,(%a2)+                  | 8A30: two words a line
        addq.w  #4,%a2
        move.w  #2,(%a2)                        | 8A36
        or.b    #0x40,%d0                       | NFSR
3:      move.b  %d0,0xffff8a3d.w                | skew
        lea     0xffff8a24.w,%a2                | the source
        lea     0xffff8a32.w,%a4                | the destination
        moveq   #3,%d1                          | four planes: the mask's place cleared
        move.l  %a1,%d0
4:      move.l  %a0,(%a2)
        move.l  %d0,(%a4)
        move.w  %d6,0xffff8a38.w
        move.b  #4,0xffff8a3b.w                 | !S AND D
        move.b  #0xC0,0xffff8a3c.w              | go, HOG
        addq.l  #2,%d0
        dbra    %d1,4b
        addq.w  #2,%a0                          | planes 0-2 ORed in
        moveq   #2,%d1
        move.l  %a1,%d0
5:      move.l  %a0,(%a2)
        move.l  %d0,(%a4)
        move.w  %d6,0xffff8a38.w
        move.b  #7,0xffff8a3b.w                 | S OR D
        move.b  #0xC0,0xffff8a3c.w
        addq.w  #2,%a0
        addq.l  #2,%d0
        dbra    %d1,5b
        rts
.endif
8:      move.w  (%a0)+,%d0                      | the first word only
        lsr.w   %d5,%d0
        not.w   %d0
        move.w  (%a0)+,%d1
        lsr.w   %d5,%d1
        and.w   %d0,(%a1)
        or.w    %d1,(%a1)+
        move.w  (%a0)+,%d1
        lsr.w   %d5,%d1
        and.w   %d0,(%a1)
        or.w    %d1,(%a1)+
        move.w  (%a0)+,%d1
        lsr.w   %d5,%d1
        and.w   %d0,(%a1)
        or.w    %d1,(%a1)+
        addq.w  #2,%a0
        and.w   %d0,(%a1)+
        lea     LINE-8(%a1),%a1
        dbra    %d6,8b
        rts

| ---- the status display, left margin ----------------------------------------------------------
| The heart and the hearts counter (000 for now) on lines 8-15, the health bar on lines 20-23.
HUD_TOP = 8
draw_hud:
        lea     HUD_TOP*LINE(%a0),%a0
        move.w  V_K(%a5),%d0
        lsl.w   #2,%d0
        lea     V_HUDA(%a5),%a1
        move.l  %a0,0(%a1,%d0.w)
        move.w  V_HEARTS(%a5),%d0               | three digits
        move.w  %d0,V_HUDVAL(%a5)
        ext.l   %d0
        divu    #100,%d0
        move.w  %d0,%d5                         | hundreds
        swap    %d0
        ext.l   %d0
        divu    #10,%d0
        move.w  %d0,%d6                         | tens
        swap    %d0
        move.w  %d0,%d7                         | ones
        far     stage_table,%a1
        add.l   #hud_gfx-stage_table,%a1                | 12 characters of 8 lines * 10 bytes
        lea     HUD_HEART*80(%a1),%a2           | group 0: heart | hundreds
        mulu    #80,%d5
        lea     0(%a1,%d5.w),%a3
        bsr     hud_pair
        lea     8(%a0),%a0                      | group 1: tens | ones
        mulu    #80,%d6
        lea     0(%a1,%d6.w),%a2
        mulu    #80,%d7
        lea     0(%a1,%d7.w),%a3
        bsr     hud_pair
        lea     (8*LINE-8)(%a0),%a0             | the health bar under the heart ($EDAC): health_bars + 1
        move.w  V_BARS(%a5),%d6                 | cells of 8 (5 at most), health above them cut back; full
        cmp.w   #4,%d6                          | cells $80, the one health ends in $80 + (7 - health & 7),
        bls.s   1f                              | the rest $87. Four cells a row, the fifth below.
        moveq   #4,%d6
1:      moveq   #0,%d0
        move.b  V_HEALTH+1(%a5),%d0
        move.w  %d6,%d1
        addq.w  #1,%d1
        lsl.w   #3,%d1
        cmp.w   %d1,%d0
        bcs.s   2f
        move.w  %d1,%d0
        subq.w  #1,%d0
        move.b  %d0,V_HEALTH+1(%a5)
2:      move.w  %d0,V_HUDHP(%a5)
        lea     hud_cells(%pc),%a2                  | the cells' tile numbers, then pairs of pictures
        moveq   #0,%d1
3:      move.w  %d1,%d2
        lsl.w   #3,%d2
        moveq   #HUD_BOX+7,%d3                  | empty
        cmp.w   %d6,%d1
        bls.s   4f
        moveq   #-1,%d3                         | no cell
        bra.s   5f
4:      move.w  %d0,%d4
        sub.w   %d2,%d4
        bcs.s   5f
        moveq   #HUD_BOX,%d3                    | full
        cmp.w   #8,%d4
        bcc.s   5f
        not.w   %d4
        and.w   #7,%d4
        moveq   #HUD_BOX,%d3
        add.w   %d4,%d3
5:      move.b  %d3,(%a2)+
        addq.w  #1,%d1
        cmp.w   #6,%d1
        bne.s   3b
        lea     hud_cells(%pc),%a4                  | cells 0-1, 2-3 on one row, 4 on the next
        bsr.s   cell_pair
        lea     8(%a0),%a0
        bsr.s   cell_pair
        lea     (8*LINE-8)(%a0),%a0
cell_pair:
        moveq   #0,%d0
        move.b  (%a4)+,%d0
        lea     hud_blank(%pc),%a2
        bmi.s   1f
        mulu    #80,%d0
        lea     0(%a1,%d0.w),%a2
1:      moveq   #0,%d0
        move.b  (%a4)+,%d0
        lea     hud_blank(%pc),%a3
        bmi.s   2f
        mulu    #80,%d0
        lea     0(%a1,%d0.w),%a3
2:      move.l  %a4,-(%sp)
        bsr.s   hud_pair
        move.l  (%sp)+,%a4
        rts

        .data
hud_cells:      .space  6
        .text

| Two 8-pixel characters into one 16-pixel group: a2 left, a3 right (8 lines of mask + 4 planes); a0 kept
hud_pair:
        move.l  %a0,%a4
        moveq   #7,%d3
1:      moveq   #3,%d4
        lea     2(%a2),%a5
        lea     2(%a3),%a6
2:      move.w  (%a5)+,%d0
        move.w  (%a6)+,%d1
        lsr.w   #8,%d1
        or.w    %d1,%d0
        move.w  %d0,(%a4)+
        dbra    %d4,2b
        lea     10(%a2),%a2
        lea     10(%a3),%a3
        lea     LINE-8(%a4),%a4
        dbra    %d3,1b
        lea     vars(%pc),%a5                   | (a5 was borrowed)
        rts
hud_blank:
        .space  80

clear_hud:                                      | keeps d4-d7
        moveq   #0,%d0
        moveq   #23,%d3
1:      move.l  %d0,(%a0)
        move.l  %d0,4(%a0)
        move.l  %d0,8(%a0)
        move.l  %d0,12(%a0)
        lea     LINE(%a0),%a0
        dbra    %d3,1b
        rts

        .include "pit.s"
        .include "enemies.s"
        .include "jumper.s"
        .include "flock.s"
        .include "group2.s"
        .include "w3enemy.s"                    | (World 3's own kinds)
        .include "popup.s"
        .include "password.s"
        .include "score.s"
| ---- what the game asks of the sound engine (sound.s) ------------------------------------------------
| $C331: all still, taken by the engine before anything else is asked
snd_stop:
        snd     0,0x01
        bra     wait_vbl
| $CBA8: the music of where Pit is. A stage: its world's (World 1: song $01); a chamber ($3A 1-15): the
| enemies' chamber and the training room have a tune, the others and the score corridor none; the
| fortress ($3A $10 and up): the boss's room has its tune, the room it starts in the fortress's, and the
| other rooms leave what plays.
stage_music:
        tst.b   V_SKYMODE(%a5)
        beq.w   5f
        snd     5,0x08
        rts
5:
        cmp.w   #3,V_STAGE(%a5)
        beq.s   3f
        move.w  V_DOOR(%a5),%d0
        bne.s   1f
        cmp.w   #4,V_STAGE(%a5)                 | ($CBCB: by world_kind)
        bcs.s   0f
        snd     5,0x02
        rts
0:      tst.w   V_W3(%a5)
        beq.s   4f
        snd     5,0x04
        rts
4:      snd     5,0x01
        rts
1:      cmp.w   #0x22,%d0
        beq.s   2f
        cmp.w   #0x23,%d0
        beq.s   2f
        snd     0,0x01
        rts
2:      snd     5,0x20
        rts
3:      move.w  V_FBOSSRM(%a5),%d0              | ($CBC8: the boss's room of each fortress)
        cmp.w   V_ROOM(%a5),%d0
        beq.s   2b
        cmp.w   #0x1B,V_ROOM(%a5)
        bne.s   4f
        snd     5,0x40
4:      rts
| a stage or the fortress begins ($C093, then $808B or $9152)
stage_sound:
.ifndef TEST
        bsr.w   snd_stop
        bra.s   stage_music
.else
        rts
.endif
draw_boss_far:                                  | (stubs in the middle of the code: the first code does not
        fcall   draw_boss                       | reach the last with a 16-bit branch)
        rts
chamber_far:
        bra     chamber
draw_fmore_far:
        bra     draw_fmore
draw_swords_far:
        bra     draw_swords
draw_shop_far:
        bra     draw_shop
nes_row_far:                                    | (and the other way, for the last code)
        bra     nes_row
pw_text_far:
        bra     pw_text
stage_done_far:
        bra     stage_done
corridor_far:
        bra     corridor
bh_forget_far:
        bra     bh_forget
stage_no_far:
        bra     stage_no
frame_end_far:
        bra     frame_end
draw_sprite_far:
        bra     draw_sprite
fort_frame_far:
        bra     fort_frame
open_doors_far:
        bra     open_doors
wait_frame_far:
        bra     wait_frame
set_colours_far:
        bra     set_colours
read_pad_far:
        bra     read_pad
random_far:
        bra     random
arrow_far:
        bra     arrow
draw_fort_far:
        bra     draw_fort
draw_egg_far:
        bra     draw_egg
window_far:
        bra     window
ham_swing_far:
        bra     ham_swing
render_line_far:
        bra     render_line
set_base_far:
        bra     set_base
touch_pit_far:
        bra     touch_pit
draw_group_far:
        bra     draw_group
sky_enemies_far:
        bra     sky_enemies
draw_sky_far:
        bra     draw_sky
wait_vbl_far:
        bra     wait_vbl
stage_objects_far:
        bra     stage_objects
esamples_far:
        bra     esamples
step_pos_far:
        bra     step_pos
fort_start_far:
        bra     fort_start
hit_arrows_far:
        bra     hit_arrows
arrow_hit_far:
        bra     arrow_hit
fort_show_far:
        bra     fort_show
restore_sprites_far:
        bra     restore_sprites
draw_sprites_far:
        bra     draw_sprites
move_obj_far:
        bra     move_obj
stage_view_far:
        bra     stage_view
pause_far:
        bra     pause
fort_restore_far:
        bra     fort_restore
weapons_frame_far:
        bra     weapons_frame
title_far:
        bra     title
draw_hud_far:
        bra     draw_hud
pit_update_far:
        bra     pit_update
heart_taken_far:
        bra     heart_taken
ham_hit_far:
        bra     ham_hit
clear_hud_far:
        bra     clear_hud
crystals_far:
        bra     crystals
arrows_far:
        bra     arrows
hurt_pit_far:
        bra     hurt_pit
walker_far:
        bra     walker
dying_noscroll_far:
        bra     dying_noscroll
hit_all_far:
        bra     hit_all
leave_far:
        bra     leave
pack_get_far:
        bra     pack_get
all_black_far:
        bra     all_black
dying_far:
        bra     dying
score_kill_far:
        bra     score_kill
hammer_form_far:
        bra     hammer_form
arrow_power_far:
        bra     arrow_power
steer_right_far:
        bra     steer_right
steer_left_far:
        bra     steer_left
w2h_hop_far:
        bra     w2h_hop
.ifdef DISKDATA
w2_enemies_far:                                 | (World 2's enemies are an overlay: out of the frame's reach)
        bra     w2_enemies
sample_at_far:
        bra     sample_at
.else
w2_enemies_far = w2_enemies
sample_at_far = sample_at
.endif
w2_sample_far:
        bra     w2_sample
g_gone_far:
        bra     g_gone
points_far:
        bra     points
add3_far:
        bra     add3
skill_hurt_far:
        bra     skill_hurt
health_out_far:
        bra     health_out
.ifndef TEST
ending_far:
        bra     ending
game_clear_far:
        bra     game_clear
restart_far:
        bra     restart_stage
.endif
        .include "lz.s"                         | (in the middle: called from both ends of the code)
        .include "disk.s"                       | (the packs: files on the disk, or in the program)
        .section .text.ovls,"ax"
ovls_start:
        .text
        .include "world2.s"                     | (in the middle too: it calls both ways)
        .include "w2enemy.s"                    | (World 2's enemies)
        .section .text.ovls,"ax"
        .include "skyenemy.s"                   | (the sky world's enemies)
.ifndef TEST
        .section .text.ovls,"ax"
        .include "ending.s"                     | (area 9: the ending; not in the test build)
        .even
.endif
        .text
        .include "item.s"                      | (the stage's item, the harp's hammers)
.ifdef TEST
        .include "test.s"
.endif
        .include "sound.s"
        .include "corridor.s"
        .include "chamber.s"
        .include "shop.s"
        .include "pause.s"
        .include "title.s"
        .include "fortress.s"
| The fortress's enemies, its other things and its bosses are an overlay: in the play build they are linked
| at ovl_area (link_ovl.ld) and read from DATA\OVLF.DAT when a fortress starts (ovl_load), sharing that
| space with the sky world's code; elsewhere they are in the program as any code (link.ld).
        .section .text.ovlf,"ax"
ovlf_start:
        .include "fortobj.s"
        .include "fortmore.s"
        .include "fortboss.s"
        .even
        .text

| The read-only tables are reached through a6 = table_anchor (the `ltab` macro, as in the Zelda port);
| tools/check_reach.py checks every ltab symbol after the link.
        .section .rodata
        .globl  table_anchor
table_anchor:
        .long   0
