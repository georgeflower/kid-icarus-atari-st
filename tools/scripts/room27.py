# door $27's room (build/w1_room27.pkl; in World 1 it is the training room's, with harming blocks in its two
# holes): Pit walks left into the hole and stands in it (a health less every 32 frames), shoots, jumps out,
# walks back, jumps over the other hole onto the step and goes out through the door
def pad(f):
    if 60 <= f < 250: return 0x02
    if 300 <= f < 306: return 0x40
    if 450 <= f < 466: return 0x81
    if 466 <= f < 616: return 0x01
    if 616 <= f < 634: return 0x81
    if 634 <= f < 760: return 0x01
    return 0
