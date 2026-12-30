"""NOTORYX New Jersey emblem.

The shield, eagle, bands, panels and stripes are the NOTORYX BLACKOUT master
emblem, unchanged. Only the centre differs: the N becomes NJ, drawn in the
same squared caps with 45-degree chamfers.
"""
CX = 628
BOUNDS = (246, 46, 1010, 1188)


def mirror(pts):
    return [(2 * CX - x, y) for x, y in reversed(pts)]


# Master crest without the wedge that starts the N diagonal.
CREST = [
    (246, 172), (440, 172), (486, 218), (566, 218),
    (603, 147), (542, 155), (516, 190), (505, 176), (520, 133),
    (630, 69), (797, 46), (723, 124), (746, 218),
    (770, 218), (816, 172), (1010, 172),
    (1010, 316), (870, 456), (870, 287), (386, 287), (386, 456), (246, 316),
]
BAND_L = [(246, 350), (386, 490), (386, 770), (357, 741), (357, 510), (246, 399)]
INSET_L = [(284, 472), (336, 524), (336, 664), (284, 612)]
LOWER_L = [(278, 646), (336, 704), (336, 740), (390, 794), (390, 930), (253, 793), (253, 671)]
STRIPE_L = [(406, 825), (566, 985), (566, 1052), (602, 1088), (602, 1150), (406, 948)]
SPIKE = [(620, 866), (636, 866), (636, 1150), (628, 1188), (620, 1150)]
# Master N body from the tail feathers down.
TAIL = [(596, 792), (660, 792), (684, 816), (684, 920), (670, 940), (670, 1044), (644, 1070),
        (644, 852), (612, 852), (612, 1070), (586, 1044), (586, 940), (572, 920), (572, 816)]
TAIL_SIMPLE = [(596, 792), (660, 792), (684, 816), (684, 920), (664, 944), (664, 1060),
               (628, 1110), (592, 1060), (592, 944), (572, 920), (572, 816)]


def _box(pts, x, y, w, h):
    return [(x + px * w / 100, y + py * h / 100) for px, py in pts]


_N = [(0, 100), (0, 8), (12, 0), (32, 0), (69, 56), (69, 0), (100, 0),
      (100, 92), (88, 100), (68, 100), (31, 44), (31, 100)]
_J = [(68, 0), (100, 0), (100, 86), (80, 100), (20, 100), (0, 86), (0, 62),
      (32, 62), (32, 78), (68, 78)]
N = _box(_N, 412, 330, 212, 420)
J = _box(_J, 652, 330, 192, 420)

FULL = {
    "crest": CREST, "band_l": BAND_L, "band_r": mirror(BAND_L),
    "inset_l": INSET_L, "inset_r": mirror(INSET_L),
    "lower_l": LOWER_L, "lower_r": mirror(LOWER_L),
    "stripe_l": STRIPE_L, "stripe_r": mirror(STRIPE_L),
    "n": N, "j": J, "tail": TAIL, "spike": SPIKE,
}
SIMPLE = {k: v for k, v in FULL.items() if k not in ("inset_l", "inset_r", "spike")}
SIMPLE["tail"] = TAIL_SIMPLE

GROUPS = {
    "C": ["crest"], "J": ["n", "j"], "T": ["tail", "spike"], "B": ["band_l", "band_r"],
    "P": ["inset_l", "inset_r", "lower_l", "lower_r"], "S": ["stripe_l", "stripe_r"],
}
FROST, GUN, CHAR, MATTE = "#E8E8E8", "#484848", "#242424", "#080808"


def path(pts):
    return "M" + " L".join(f"{x:.2f},{y:.2f}" for x, y in pts) + " Z"


def emblem(size, h, lit, simple=False, mono=None):
    """The emblem, h tall, centred on a size x size canvas."""
    x0, y0, x1, y1 = BOUNDS
    s = h / (y1 - y0)
    parts = SIMPLE if simple else FULL
    on = {k for g in lit for k in GROUPS[g]}
    if mono:
        inner = f'<path fill="{mono}" d="{" ".join(map(path, parts.values()))}"/>'
    else:
        inner = "".join(
            f'<path fill="{c}" d="{" ".join(path(p) for k, p in parts.items() if (k in on) == want)}"/>'
            for want, c in ((False, GUN), (True, FROST)))
    tx, ty = (size - (x1 - x0) * s) / 2, (size - h) / 2
    return f'<g transform="translate({tx:.2f},{ty:.2f}) scale({s:.5f}) translate({-x0},{-y0})">{inner}</g>'
