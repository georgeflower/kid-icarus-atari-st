#!/bin/sh
# The ST's sound engine against the NES's, every request: tools/sound_tests.sh ext/KidIcarus.nes etos512k.img
# (each line of tools/sound_test.py's that is not all zeros is shown; about ten minutes)
ROM=$1; TOS=$2
fail=0
t() { o=$(python3 tools/sound_test.py "$ROM" "$TOS" "$@" 2>&1 | tail -1); case "$o" in *": 0 differ in the NES's registers, 0 more"*) ;; *) echo "$*: $o"; fail=1;; esac; }
# the effects: the noise's, the first pulse channel's, the triangle's, both pulse channels'
for r in 380=02 380=04 380=08 380=10 380=20 380=40 380=80 381=01 381=02 381=04 381=08 381=10 381=20 381=40 381=80 383=01 383=02 383=08 383=40 383=80 384=01 384=02 384=04 384=08; do t $r 220; done
# the twelve songs
for r in 385=01 385=02 385=04 385=08 385=10 385=20 385=40 385=80 384=10 384=20 384=40 384=80; do t $r 700; done
# effects over songs, a song after an effect, effects over each other
t 385=01 300 40 380=10; t 385=01 300 40 381=80; t 385=02 300 33 384=04; t 385=04 300 50 383=80
t 385=01 300 40 384=08; t 385=20 300 21 381=10; t 384=04 200 10 385=08; t 381=10 200 10 381=04
t 381=04 200 3 381=10; t 381=80 200 10 384=01; t 385=40 300 25 380=80; t 385=01 400 100 384=80
echo "sound tests done, fail=$fail"
exit $fail
