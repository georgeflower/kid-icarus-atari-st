# the enemies' chamber: shoot every 20 frames, a few steps left and right
def pad(f):
    if f % 20 == 0: return 0x40
    if 200 <= f < 215: return 0x02
    if 400 <= f < 430: return 0x01
    return 0
