#!/bin/sh
# Every comparison with the NES, one line each: tools/all_tests.sh ext/KidIcarus.nes etos512k.img
# (the states in build/ are made by tools/make_*_state.py; see AGENTS.md; w1_room24g.pkl with --skill 10000;
# the fortress's: tools/make_fort_states.py; World 2's: w2_N.pkl with nesrun.py --input tools/scripts/to_2_N.txt
# --save, w2_2ice.pkl, w2_2b.pkl and w2_3b.pkl with tools/make_w2_state.py ROM 2 2880 / 2 3040 / 3 950; f2_start.pkl
# by make_w1.py, f2_r2e.pkl by make_fort_states.py; s8_start.pkl with nesrun.py --input tools/scripts/to_sky.txt --save,
# sky_loop.pkl with tools/make_sky_loop_state.py)
ROM=$1; TOS=$2
T="python3 tools/pit_test.py $ROM"
run() { printf '%-10s ' "$1"; shift; "$@" --tos "$TOS" 2>&1 | grep -E "frames compared|lost|is missing" | tail -1; }
for s in pit_walk pit_climb pit_more pit_shoot pit_enemies; do run $s $T tools/scripts/$s.txt; done
run pit_fall  $T tools/scripts/pit_fall.txt --start 34,100
run pit_kill  $T tools/scripts/pit_kill.txt --start 110,60
run harp      $T tools/scripts/pit_enemies.txt --start 110,60 --poke 3E=FF
run pit_heart $T tools/scripts/pit_heart.txt --start 110,60
run jumper    $T tools/scripts/jumper.txt --state build/w1_jumper.pkl
run flock     $T tools/scripts/flock.txt --state build/w1_flock.pkl --frames 540
run jumper2   $T tools/scripts/jumper2.txt --state build/w1_jumper2.pkl
run crawler   $T tools/scripts/crawler.txt --state build/w1_crawler.pkl
run hopper    $T tools/scripts/hopper.txt --state build/w1_hopper.pkl --frames 100
run platform  $T tools/scripts/platform.txt --state build/w1_platform.pkl --frames 190
run feather   $T tools/scripts/feather.txt --state build/w1_hopper.pkl --poke 150=1 --frames 350
run bow       $T tools/scripts/bow.txt --start 110,60 --poke 13F=1,A6=27,AA=3
run fire      $T tools/scripts/pit_kill.txt --start 110,60 --poke 13E=1,A6=27,AA=3
run crystals  $T tools/scripts/pit_kill.txt --start 110,60 --poke 140=1,A6=31,AA=3
run weapons   $T tools/scripts/jumper.txt --state build/w1_jumper.pkl --poke 13E=1,13F=1,140=1,A6=31,AA=3
run w2_walk   $T tools/scripts/w2_walk.txt --state build/w2_1.pkl
run w2_pop    $T tools/scripts/w2_pop.txt --state build/w2_1.pkl --poke 7C1=18,7C9=18,7D1=18,7D9=18
run w2_hop    $T tools/scripts/w2_hop.txt --state build/w2_1.pkl --poke 760=9A,761=50,763=F7,770=9A,771=50,773=F7,780=9A,781=50,783=F7,790=9A,791=50,793=F7
run w2_rock   $T tools/scripts/w2_rock.txt --state build/w2_1.pkl --poke 760=9A,761=20,763=F7,770=9A,771=20,773=F7,780=9A,781=20,783=F7,790=9A,791=20,793=F7
run w2_frog   $T tools/scripts/w2_walk.txt --state build/w2_1.pkl --poke 760=9A,761=28,763=F7,770=9A,771=28,773=F7,780=9A,781=28,783=F7,790=9A,791=28,793=F7
run w2_fly    $T tools/scripts/w2_fly.txt --state build/w2_1.pkl --poke 15=03,760=9A,761=40,763=F7,770=9A,771=40,773=F7,780=9A,781=40,783=F7,790=9A,791=40,793=F7
run w2_thief  $T tools/scripts/w2_walk.txt --state build/w2_1.pkl --poke 13E=1,13F=1,760=9A,761=38,763=F7,770=9A,771=38,773=F7,780=9A,781=38,783=F7,790=9A,791=38,793=F7
run w2_tall   $T tools/scripts/w2_hop.txt --state build/w2_1.pkl --poke 7C1=48,7C9=48,7D1=48,7D9=48
run w2_plat   $T tools/scripts/w2_plat.txt --state build/w2_1.pkl --poke 760=80,761=78,762=C0,763=58
run w2_harp   $T tools/scripts/w2_harp.txt --state build/w2_1.pkl --poke 751=80,A1=00
run w2_ice    $T tools/scripts/w2_ice.txt --state build/w2_2ice.pkl
run w2_22b    $T tools/scripts/w2_22b.txt --state build/w2_2b.pkl --poke A6=1F,AA=3
run w2_lava   $T tools/scripts/w2_lava.txt --state build/w2_3.pkl --poke A6=1F,AA=3
run w2_ride   $T tools/scripts/w2_ride.txt --state build/w2_3b.pkl --poke A6=1F,AA=3
run w3_walk  $T tools/scripts/w3_walk.txt --state build/w3_1.pkl
run w3_58    $T tools/scripts/w3_58.txt --state build/w3_1b.pkl
run w3_38    $T tools/scripts/w3_38.txt --state build/w3_1c.pkl
run w3_60    $T tools/scripts/w3_60.txt --state build/w3_1d.pkl
run w3_40    $T tools/scripts/w3_stand.txt --state build/w3_2s4.pkl
run w3_50    $T tools/scripts/w3_stand.txt --state build/w3_2s10.pkl
run w3_jump  $T tools/scripts/w3_jump.txt --state build/w3_2j.pkl --poke 7C1=69
run fort_walk $T tools/scripts/fort_walk.txt --state build/f1_start.pkl
run fort_down $T tools/scripts/fort_down.txt --state build/f1_r1d.pkl
run fort_up   $T tools/scripts/fort_up.txt --state build/f1_r25.pkl
run fort_fly  $T tools/scripts/fort_fly.txt --state build/f1_r1c.pkl
run fort_shoot $T tools/scripts/fort_shoot.txt --state build/f1_r1d.pkl
run fort_wiz  $T tools/scripts/fort_wiz.txt --state build/f1_r0b.pkl
run fort_wiz2 $T tools/scripts/fort_wiz2.txt --state build/f1_r0b.pkl --poke 728=7F,152=5
run fort_hosp $T tools/scripts/fort_hosp.txt --state build/f1_r16.pkl
run fort_swords $T tools/scripts/fort_swords.txt --state build/f1_r0a.pkl
run fort_hammer $T tools/scripts/fort_hammer.txt --state build/f1_r1d.pkl --poke 14F=3,728=7F
run fort_boss $T tools/scripts/fort_boss.txt --state build/f1_r37.pkl
run fort_boss2 $T tools/scripts/fort_boss2.txt --state build/f1_r37.pkl --poke 156=3,6B=12
run fort_boss_end $T tools/scripts/fort_boss_end.txt --state build/f1_r37.pkl --poke 6B=1
run fort_shop $T tools/scripts/fort_shop.txt --state build/f1_r04.pkl --poke 14A=FF
run fort2_walk $T tools/scripts/fort2_walk.txt --state build/f2_start.pkl
run fort2_boss $T tools/scripts/fort2_boss.txt --state build/f2_r2e.pkl --poke A6=27,AA=3
run fort2_end $T tools/scripts/fort2_boss_end.txt --state build/f2_r2e.pkl --poke A6=27,AA=3,6B=1
run fort3_walk $T tools/scripts/fort2_walk.txt --state build/f3_start.pkl
run fort3_boss $T tools/scripts/fort3_boss.txt --state build/f3_r07.pkl --poke A6=27,AA=4
run fort3_end $T tools/scripts/fort3_boss_end.txt --state build/f3_r07.pkl --poke A6=27,AA=4,6B=1
run sky_flight $T tools/scripts/sky_flight.txt --state build/s8_start.pkl --sky-motion
run sky_enemies $T tools/scripts/sky_flight.txt --state build/s8_start.pkl --sky-enemies
run sky_loop49 $T tools/scripts/sky_loop.txt --state build/sky_loop.pkl --sky-motion --poke C9=31
run sky_loop50 $T tools/scripts/sky_loop.txt --state build/sky_loop.pkl --sky-motion --poke C9=32
printf '%-10s ' sky_data; python3 tools/sky_test.py $ROM 2>&1 | tail -1
printf '%-10s ' room20; FCADJ=1 python3 tools/room_test.py 20 274 room20 520 1 2>&1 | grep differ
printf '%-10s ' room22; FCADJ=1 CHAMST=0x80 python3 tools/room_test.py 22 4 room22 700 2>&1 | grep differ
printf '%-10s ' room25; FCADJ=1 CHAMST=0x80 HEARTS=500 python3 tools/room_test.py 25 5 room25 700 2>&1 | grep differ
printf '%-10s ' room26; FCADJ=1 CHAMST=0x80 HEARTS=500 python3 tools/room_test.py 26 5 room26 700 2>&1 | grep differ
printf '%-10s ' w3room25; FCADJ=1 CHAMST=0x80 HEARTS=500 STATE=build/w3_room25.pkl python3 tools/room_test.py 25 5 room25 700 2>&1 | grep differ
printf '%-10s ' credit; CARD=1 FCADJ=1 CHAMST=0x80 HEARTS=100 python3 tools/room_test.py 26 5 room26 700 2>&1 | grep differ
printf '%-10s ' room23; HEALTH=40 FCADJ=1 CHAMST=0x80 python3 tools/room_test.py 23 5 room23 2700 2>&1 | grep differ
printf '%-10s ' room24; FCADJ=1 CHAMST=0x80 python3 tools/room_test.py 24 5 room24 500 2>&1 | grep differ
printf '%-10s ' gift; STATE=build/w1_room24g.pkl FCADJ=1 CHAMST=0x80 python3 tools/room_test.py 24 5 room24 600 2>&1 | grep differ
printf '%-10s ' room27; HEALTH=30 FCADJ=1 CHAMST=0x80 python3 tools/room_test.py 27 5 room27 820 2>&1 | grep differ
