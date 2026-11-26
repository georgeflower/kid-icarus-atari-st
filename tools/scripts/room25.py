# the shop: wait for the words, walk left off the step, jump into the third item (the feather, 390 hearts)
def pad(f):
    if 280 <= f < 324: return 0x02
    if 324 <= f < 349: return 0x80
    return 0
