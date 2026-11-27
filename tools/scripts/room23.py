# the training room: wait for the words, jump and shoot at whatever comes; at the end walk left and jump
# into the weapon in the middle
def pad(f):
    if f < 290: return 0
    if f < 2250:
        if f % 24 == 0: return 0x40
        if f % 24 == 12: return 0x80
        if 700 <= f < 720: return 0x02
        return 0
    if 2560 <= f < 2577: return 0x02
    if 2582 <= f < 2607: return 0x80
    return 0
