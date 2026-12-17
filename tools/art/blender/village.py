"""Settlement meshes. Build in metres, then return to each layout item's local units."""
import json
import math
import os
import sys
from pathlib import Path

sys.path.insert(0, os.path.dirname(__file__))
from environment import K, block, shaft, stone, sheet, mesh, export, rand, rng, rubble

data = Path(K.ROOT) / 'godot/data'
items = json.loads((data / 'village.json').read_text(encoding='utf8'))['items']
bounds = json.loads((data / 'colliders.json').read_text(encoding='utf8'))['models']
# Eave, roof rise, limewash, weathered split shingles, chimney side.
houses = [
    (2.32, 1.16, (.98, .8, .61), (.55, .48, .4), -1),
    (2.53, 1.52, (1.2, 1.08, .87), (.71, .45, .29), 1),
    (2.68, 1.35, (.82, .84, .8), (.46, .52, .58), -1),
    (2.24, 1.35, (1.15, .86, .64), (.66, .48, .37), 1),
    (2.48, 1.1, (.93, 1, .94), (.5, .54, .5), 1),
    (2.34, 1.59, (1.12, 1.03, .83), (.72, .55, .44), -1)
]


def timber(pos, size, tone=.75, rot=(0, 0, 0)):
    block(pos, size, 'wood', tone, 0, rot)


def window(x, z, y, side, burnt):
    # Side openings use recessed dark glass, lintel, projecting sill and shutters.
    a = side
    timber((x, y, z), (.061, .83, .74), .11)
    if not burnt:
        block((x+a*.035, y, z), (.024, .648, .552), 'hearth', rand(.57, 1), 0)
    for dy in [-.39, .39]:
        timber((x+a*.062, y+dy, z), (.184, .085, .886))
    for dz in [-.33, 0, .33]:
        timber((x+a*.067, y, z+dz), (.084, .743, .063), .47)
    timber((x+a*.065, y+.044, z), (.069, .05, .7), .49)
    for sign in [-1, 1]:
        if burnt and sign == 1:
            continue
        timber((x+a*.074, y, z+sign*.525), (.055, .7, .292), .38 if burnt else .88,
               (sign*(17 if burnt else 2), 0, 0))


def roof(w, front, back, h, rise, tint, broken, index):
    run = w+.22
    angle = math.degrees(math.atan2(rise, run))
    slope = math.hypot(rise, run)
    peak = h+rise
    for side in [-1, 1]:
        # Leave the fire anchors exposed through a broken centre bay.
        end = front+.17 if not broken else back+(front-back)*(.22+.06*(index%3))
        start = back-.17
        length = end-start
        for row in range(7):
            t = (row+.5)/7
            count = max(2, round(length/1.02)+(row%2))
            for j in range(count):
                if broken and j == count-1 and (row+index+side)%3 == 0:
                    continue
                z = start+length*(j+.5)/count
                gain = rand(.76, 1.13) * (.38 if broken else 1)
                color = tuple(v*gain for v in tint)
                timber((side*run*t, peak-rise*t+.042, z),
                       (slope/7+.055, .071, length/count+.004), color,
                       (rand(-.3, .3), 0, -side*(angle+5)))
        for z in [start, end]:
            timber((side*run*.5, peak-rise*.5-.063, z), (slope+.1, .146, .135),
                   .26 if broken else .84, (0, 0, -side*angle))
        timber((side*run, h-.03, (start+end)/2), (.105, .148, length+.1), .43)
        if broken:
            # Seat the surviving rafter on the front post, including tall gables.
            pitch = angle+7
            rise_at_center = .34*w*math.tan(math.radians(pitch))
            timber((side*w*.66, h+rise_at_center, front), (1.55, .109, .148), .22,
                   (0, 0, -side*pitch))
        # Small shed dormers interrupt the long roof and the shallow eastern roof.
        if not broken and index in (0, 4):
            for z in ([-1.32, 1.36] if index == 0 else [.59]):
                x = side*run*.79
                y = h+rise*.49
                timber((x, y, z), (.145, .664, .914), .37)
                block((x+side*.08, y, z), (.04, .35, .62), 'hearth', .55, 0)
                for dz in [-.332, 0, .332]:
                    timber((x+side*.115, y, z+dz), (.055, .412, .048))
                for dz in [-.425, .425]:
                    timber((x-side*.356, y, z+dz), (.695, .613, .074), .52)
                timber((x-side*.352, y+.381, z), (1.222, .108, 1.063), tint, (0, 0, -side*14))
    timber((0, peak+.068, (start+end)/2), (.189, .14, length+.18), .48)


def chimney(x, z, top, broken):
    base = top-1.53
    block((x, base+.68, z), (.46, 1.5, .56), 'stone_brick', .72, .024, chip=.016)
    for j in range(2):
        block((x, top-.19+j*.134, z), (.59-j*.09, .136, .68-j*.09),
              'stone_brick', .38 if broken else .82, .016, chip=.021)
    timber((x, top+.024, z), (.344, .036, .408), .046)


def dwelling(i, broken):
    rng.seed(320400+i)
    item = items[i]
    scale = item['scale']
    _, _, hw, hd = bounds[item['model']][0]['box']
    w, d = hw*scale-.076, hd*scale-.068
    h, rise, lime, tiles, handed = houses[i]
    porch = .57 if i in (1, 5) else .09
    front, back = d-porch, -d
    mid = (front+back)/2
    span = front-back
    bays = 4 if i == 0 else 3
    mat = 'stone_brick' if i == 2 else 'plaster'
    # Sunken continuous foot, projecting irregular plinth and a walkable-looking threshold.
    block((0, -.063, mid), (2*w, .67, span), 'stone_brick', .74, .028)
    for side in [-1, 1]:
        for j in range(bays):
            z = back+span*(j+.5)/bays
            block((side*(w-.072), .154, z), (.272, .429, span/bays-.017),
                  'stone_brick', .81, 0, chip=.027)
        for j in range(bays+1):
            z = back+span*j/bays
            tall = h if not broken or j in (0, bays) else h*rand(.37, 1.07)
            timber((side*w, tall/2, z), (.146, tall+.158, .155), .31 if broken else .72)
        for j in range(bays):
            z = back+span*(j+.5)/bays
            height = h if not broken or j == 0 else h*rand(.28, .78)
            dye = tuple(v*(.46 if broken else 1) for v in lime)
            block((side*(w-.095), (height+.244)*.5, z), (.185, height-.236, span/bays-.017),
                  mat, dye, 0, chip=.043 if broken else .007)
            timber((side*w, height, z), (.152, .118, span/bays+.062), .25 if broken else .63)
            if height > 1.95 and (j+i)%2 == 0:
                window(side*(w+.012), z, 1.34, side, broken)
            elif height > 1.35:
                length = math.hypot(height-.51, span/bays-.15)
                angle = math.degrees(math.atan2(height-.51, span/bays-.15))
                timber((side*w, (height+.37)/2, z), (.099, .11, length), .44,
                       ((-1)**j*angle, 0, 0))
            if not broken and i in (0, 3, 4):
                for y in [.52, .68, .84]:
                    timber((side*w, y, z), (.082, .146, span/bays-.03), rand(.45, .94))
    for sign, z in [(-1, back), (1, front)]:
        tall = h if sign < 0 or not broken else h*.51
        if sign < 0:
            block((0, (h+.25)/2, z), (w*2, h-.25, .146), mat, lime, 0)
        else:
            for side in [-1, 1]:
                block((side*(w+.46)/2, (tall+.25)/2, z), (w-.46, tall-.25, .147),
                      mat, lime if not broken else .45, 0)
        if not broken or sign < 0:
            sheet([[(-.024, h+rise-.089, z), (.024, h+rise-.089, z)],
                   [(-w, h-.015, z), (w, h-.015, z)]], mat, lime)
            timber((0, h, z+sign*.079), (2*w+.17, .161, .151))
            timber((0, h+rise*.457, z+sign*.053), (.104, rise*.93, .122))
            for side in [-1, 1]:
                timber((side*w*.38, h+rise*.271, z+sign*.066),
                       (math.hypot(.7*w, rise*.51), .097, .091), .52,
                       (0, 0, -side*math.degrees(math.atan2(rise*.51, .7*w))))
    for side in [-1, 1]:
        timber((side*.495, .996, front+.061), (.129, 2.07, .179), .36 if broken else .72)
    if not broken:
        block((0, (h+1.95)*.5, front), (.991, h-1.95, .155), mat, lime, 0)
        for j in range(6):
            timber(((j-2.5)*.148, 1.066, front+.028), (.145, 1.81, .11), rand(.51, .87))
        for y in [.4, 1.68]:
            timber((0, y, front+.105), (.91, .103, .069), .34)
        timber((0, 1.05, front+.11), (1.42, .083, .055), .48, (0, 0, 57))
        timber((0, 2, front+.09), (1.29, .165, .187))
        for side in [-1, 1]:
            block((side*.926, 1.39, front+.085), (.423, .684, .04), 'hearth', .82, 0)
            for x in [-.23, 0, .23]:
                timber((side*.926+x, 1.39, front+.126), (.055, .78, .084))
            for y in [1.03, 1.75]:
                timber((side*.926, y, front+.138), (.59, .088, .145))
        if porch > .3:
            for side in [-1, 1]:
                timber((side*.82, 1.018, d), (.115, 2.19, .117))
            for j in range(5):
                timber(((j-2)*.414, 2.126, d-.237), (.408, .093, .879), .69, (13, 0, 0))
    else:
        timber((0, 1.79, front+.092), (1.37, .134, .187), .18, (0, 0, 18))
        for j in range(6):
            timber((rand(-.59, .59), .42+j*.093, rand(-.8, 1.1)),
                   (.145, .143, rand(1.51, 2.87)), .17, (rand(-19, 21), j*49, 0))
        rubble(.57, front, 4)
        rubble(-.62, front-.19, 4)
    stone((0, .053, front+.18), (1.18, .204, .486))
    roof(w, front, back, h, rise, tiles, broken, i)
    chimney(handed*w*.49, back+.738, h+rise+(.14 if broken else .55), broken)
    export('house_%d%s' % (i, '_ruin' if broken else ''), scale, 4200)


def market():
    for name, color in [('green', (.37, .57, .36)), ('red', (.78, .253, .16)), ('ruin', (.29, .23, .171))]:
        burnt = name == 'ruin'
        for x in [-.94, .94]:
            for z in [-.81, .81]:
                h = rand(.63, 1.8) if burnt else 2.04
                timber((x, h/2-.069, z), (.11, h+.17, .117), .27 if burnt else .73)
            if not burnt:
                timber((x, 1.95, 0), (.129, .113, 1.92))
                for side in [-1, 1]:
                    timber((x, 1.73, side*.57), (.089, .088, .591), rot=(-side*44, 0, 0))
        for z in [-.8, .8]:
            for y in [.18, .45, .72]:
                timber((0, y, z), (1.975, .231, .099), .28 if burnt else rand(.57, .89))
        for x in [-.91, .91]:
            timber((x, .426, 0), (.102, .735, 1.58))
        for i in range(6):
            timber((0, .858, (i-2.5)*.29), (2.013, .09, .284), .32 if burnt else .78)
        if burnt:
            timber((0, 1.07, .07), (2.35, .123, .131), .157, (0, 36, -8))
            sheet([[(x, 1.18-.3*z, z) for x in [-.89, -.5, -.28]] for z in [-.7, .3, .96]], tint=color)
        else:
            for z in [-.81, .81]:
                timber((0, 1.95, z), (2.138, .123, .111))
            timber((0, 2.37, 0), (2.167, .118, .117))
            for side in [-1, 1]:
                timber((side*.94, 2.115, 0), (.097, .55, .125))
            for j in range(7):
                x = -1.078+j*.308
                dye = tuple(v*(1 if j%2 else 1.29) for v in color)
                sheet([[(x+u, y-.037*math.sin(j+u/.308), z) for u in [0, .308]]
                       for y, z in [(1.95, -1), (2.45, 0), (2.16, .56), (1.99, 1), (rand(1.72, 1.85), 1.03)]], tint=dye)
            for x in [-.56, .04, .61]:
                timber((x, .948, .41), (.532, .068, .59), .48)
                for dx in [-.269, .269]:
                    timber((x+dx, 1.01, .41), (.037, .16, .63))
                for z in [.11, .71]:
                    timber((x, 1.01, z), (.55, .153, .043))
        export('stall_'+name, 2.6)
    for bench in [True, False]:
        length = 1.98 if bench else .47
        for x in [-.113, .113]:
            timber((x, .486, 0), (.223, .09, length))
            for side in [-1, 1]:
                timber((x, .206, side*(length/2-.093)), (.105, .524, .097), rot=(0, 0, x*32))
        timber((0, .203, 0), (.081, .094, length-.093))
        export('stall_bench' if bench else 'stall_stool', 2.4)


def wheel(x, y, z, radius):
    shaft((x-.116, y, z), (x+.116, y, z), .115)
    for j in range(12):
        a = math.tau*j/12
        dy, dz = radius*math.cos(a), radius*math.sin(a)
        timber((x, y+dy, z+dz), (.114, .087, radius*.55), .54, (j*30, 0, 0))
        if j%2 == 0:
            shaft((x, y, z), (x, y+dy, z+dz), .038, sides=5)


def damage():
    wheel(.768, .466, 0, .43)
    export('cart_wheel', 2.4)
    wheel(-.836, .481, 0, .46)
    for j in range(6):
        timber(((j-2.5)*.267, .434-.041*j, .08), (.26, .119, 2.24), .36, (4, 0, -9))
    for z in [-.94, .94]:
        timber((0, .625, z), (1.62, .372, .124), .37, (0, 0, -10))
    timber((-.768, .861, 0), (.126, .538, 2.126), .28, (3, 0, 0))
    shaft((-.85, .47, 0), (.91, .119, 0), .085)
    export('cart_ruin', 2.4)
    for z in [-1.09, 1.09]:
        shaft((1.04, -.17, z), (1.1, rand(.51, .98), z), .11, .072, tint=.29)
        timber((1.06, .35, z*.58), (.102, .124, 1.29), .32, (-z*19, 0, 0))
    export('fence_broken', 2.6)
    shaft((0, -.14, 0), (.085, 1.57, 0), .101, .07, tint=.25)
    timber((.225, 1.415, 0), (.452, .088, .135), .26, (0, 0, -24))
    export('lamp_post_ruin', 2.3)
    for j in range(3):
        for k in range(10):
            if j == 2 and 1 <= k <= 4:
                continue
            a = (k+.5*(j%2))*math.tau/10
            stone((.69*math.cos(a), .082+j*.236, .69*math.sin(a)), (.31, .247, .426),
                  -math.degrees(a), .59)
    for x in [-.69, .69]:
        timber((x, .701, 0), (.146, 1.61+x*.52, .15), .24)
    timber((0, .78, .01), (1.58, .134, .134), .25, (0, 12, 17))
    export('well_ruin', 2.4)


K.reset()
for index in range(len(houses)):
    for damaged in [False, True]:
        dwelling(index, damaged)
market()
damage()
K.log("village done")
