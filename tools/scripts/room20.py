# the treasure chamber: walk left, drop, walk right a little, shoot every 24 frames, then walk right and left
# the pad for frame f of the room (from build/w1_room20.pkl); the same on both
def pad(f):
    if f < 40: return 0x02                 # walk left, drop to the floor
    if f < 70: return 0
    if f < 90: return 0x01                 # walk right a little
    if 100 <= f < 400 and (f - 100) % 24 == 0: return 0x40   # fire
    if 400 <= f < 520: return 0x01         # walk right to what came out
    if 520 <= f < 700: return 0x02
    return 0
