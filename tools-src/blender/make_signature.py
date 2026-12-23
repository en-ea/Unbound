"""The "Signature" character style (signature.glb): soft rounded shapes with crisp edges, a bigger head,
layered expressive eyes, hair that hugs the skull, and a small set of outfits that each have their own
outline. Same skeleton, colour slots and mesh naming as make_hero.py, whose helpers it borrows.
The game lists the choices in character_look.gd (SIG_PARTS); keep the two in step.

Run: tools/blender/blender.exe --background --python tools-src/blender/make_signature.py
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.append(HERE)
source = open(os.path.join(HERE, "make_hero.py"), encoding="utf-8").read().split("arm = rk.load_rig(RIG)")[0]
exec(compile(source, "make_hero.py", "exec"))      # its helpers, reading the head size set below

OUT = os.path.join(ROOT, "game", "assets", "characters", "signature.glb")
HC, HR, JAW = V((0.0, -0.012, 1.735)), V((0.168, 0.162, 0.176)), 0.34
Z = HC.z
COLORS.update({"White": (0.97, 0.96, 0.94), "Lip": (0.62, 0.27, 0.25), "Trim": (0.93, 0.72, 0.32), "Steel": (0.66, 0.69, 0.74),
               "Straw": (0.86, 0.7, 0.42), "Fur": (0.86, 0.8, 0.7), "FoxRed": (0.8, 0.2, 0.16), "Dark": (0.13, 0.11, 0.13), "Stubble": (0.6, 0.45, 0.36)})
TAU = math.tau
X = V((1, 0, 0))
UP = V((0, 0, 1))


# --- shape helpers ---------------------------------------------------------------------------------

def smooth01(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def direction(yaw, pitch):
    y, p = math.radians(yaw), math.radians(pitch)
    return V((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p)))


def skull(d, lift):
    """Point on the head in direction `d`, `lift` off the surface (follows the narrowing jaw)."""
    p = HC + V((d.x * (HR.x + lift), d.y * (HR.y + lift), d.z * (HR.z + lift)))
    p.x *= head_radius_x(min(p.z, Z)) / HR.x
    return p


def strand(bm, a, b, width, lift=(0.012, 0.03, 0.02), thick=0.02, tip=0.15, drop=None, steps=6, seg=6):
    """A lock of hair lying along the skull from direction a to b (yaw, pitch), `drop` = extra points it hangs through."""
    da, db = direction(*a), direction(*b)
    pts, radii = [], []
    for i in range(steps + 1):
        t = i / steps
        l = lift[0] + (lift[1] - lift[0]) * min(t * 2, 1) if t < 0.5 else lift[1] + (lift[2] - lift[1]) * (t * 2 - 1)
        pts.append(skull(da.lerp(db, t).normalized(), l))
        radii.append(t)
    for d in drop or []:
        pts.append(V(d))
        radii.append(None)
    n = len(pts) - 1
    out = []
    for i in range(n + 1):
        t = i / n
        w = (0.55 + 0.45 * smooth01(0, 0.3, t)) * (1.0 if t < 0.55 else 1.0 - (1.0 - tip) * smooth01(0.55, 1.0, t))
        out.append((width * w * 0.5, thick * max(w, 0.3)))
    side = (pts[1] - pts[0]).cross(pts[min(2, n)] - HC)
    rk.tube(bm, pts, out, ref=side.normalized() if side.length > 1e-5 else X, seg=seg)


def scalp(bm, front=0.075, side=0.0, back=-0.1, lift=0.012):
    def keep(p):
        t = abs(math.atan2(p.x, -(p.y - HC.y))) / math.pi
        line = front + (side - front) * smooth01(0.18, 0.42, t) if t < 0.5 else side + (back - side) * smooth01(0.5, 0.75, t)
        return p.z - Z > line
    rk.blob(bm, HC, (HR.x + lift, HR.y + lift, HR.z + lift), 28, 20, keep=keep)


def drape(bm, rows, seg=20, folds=0, thick=0.012, turn=0.0):
    """Cloth hanging round the body: rows of (z, rx, ry, centre y, half-gap at the front in degrees, fold depth)."""
    open_front = any(r[4] > 0 for r in rows)
    grid = []
    for z, rx, ry, cy, gap, fold in rows:
        row = []
        for k in range(seg + (1 if open_front else 0)):
            a = math.radians(-90 + gap + (360 - 2 * gap) * k / seg + turn)
            r = 1.0 + fold * math.cos(folds * a)
            row.append(bm.verts.new(V((math.cos(a) * rx * r, cy + math.sin(a) * ry * r, z(a) if callable(z) else z))))
        grid.append(row)
    n = len(grid[0])
    made = []
    for r0, r1 in zip(grid, grid[1:]):
        for k in range(n if not open_front else n - 1):
            made.append(bm.faces.new((r0[k], r0[(k + 1) % n], r1[(k + 1) % n], r1[k])))
    for f in made:
        f.normal_update()
        c = f.calc_center_median()
        if f.normal.dot(V((c.x, c.y - 0.018, 0))) < 0:
            f.normal_flip()
    if thick:
        bmesh.ops.solidify(bm, geom=made, thickness=thick)


def panel(bm, pts, thick=0.012):
    """A flat cloth panel from rows of points [[left..right], ...], front side first."""
    grid = [[bm.verts.new(V(p)) for p in row] for row in pts]
    made = [bm.faces.new((a[k], a[k + 1], b[k + 1], b[k])) for a, b in zip(grid, grid[1:]) for k in range(len(a) - 1)]
    for f in made:
        f.normal_update()
    bmesh.ops.solidify(bm, geom=made, thickness=thick)


def lathe(bm, rings, seg=24, centre=(0.0, 0.0), closed_top=True, warp=None):
    """Rings of (radius, z) turned round an upright axis; warp(angle, i) -> (radius factor, z offset)."""
    grid = []
    for i, (r, z) in enumerate(rings):
        row = []
        for k in range(seg):
            a = k * TAU / seg
            f, dz = warp(a, i) if warp else (1.0, 0.0)
            row.append(bm.verts.new(V((centre[0] + math.cos(a) * r * f, centre[1] + math.sin(a) * r * f * 0.97, z + dz))))
        grid.append(row)
    for r0, r1 in zip(grid, grid[1:]):
        for k in range(seg):
            bm.faces.new((r0[k], r0[(k + 1) % seg], r1[(k + 1) % seg], r1[k]))
    if closed_top:
        bm.faces.new(grid[-1])


def hoop(bm, z, rx, ry, h, t, cy=0.018, seg=22):
    rk.tube(bm, rk.ring_path(V((0, cy, z)), rx, ry, seg), [(h, t)] * seg, ref=UP, seg=6, closed=True)


# --- weights -----------------------------------------------------------------------------------------

def hem_weights(p):
    """Below the belt cloth follows both legs, blending across the middle, so long hems don't tear."""
    if p.z > 1.0:
        return rk.weights_by_distance(["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "clavicle_l", "clavicle_r"])(p)
    leg = min(0.97, (1.0 - p.z) * 4.0)
    left = smooth01(-0.075, 0.075, p.x)
    return {"pelvis": 1 - leg, "thigh_l": leg * left, "thigh_r": leg * (1 - left)}


def sleeve_weights(side):
    return rk.weights_by_distance([f"clavicle_{side}", f"upperarm_{side}", f"lowerarm_{side}"], top=2)


# --- faces ---------------------------------------------------------------------------------------------

EX, EZ = 0.064, Z - 0.012
# half width, height above, height below, tilt (outer corner up), how square the lid is
EYE_SHAPES = {"round": (0.033, 0.036, 0.034, 0.002, 0.5), "soft": (0.036, 0.029, 0.026, 0.004, 0.6),
              "sharp": (0.038, 0.02, 0.02, 0.011, 0.8), "sleepy": (0.035, 0.012, 0.026, -0.003, 0.5),
              "bright": (0.036, 0.042, 0.036, 0.006, 0.5)}


def lids(shape, t):
    """Top and bottom of the eye opening at t (-1 inner corner .. 1 outer)."""
    w, up, down, tilt, sq = EYE_SHAPES[shape]
    c = max(0.0, 1 - t * t) ** sq
    return up * c + tilt * t, -down * c + tilt * t


def eye_fill(bm, shape, s, rx=None, rz=None, cz=0.0, out=DECAL, n=9):
    """The eye opening (no rx), or an ellipse clipped to it (iris, pupil)."""
    w = EYE_SHAPES[shape][0]
    half = min(rx or w, w)
    top, bottom = [], []
    for i in range(n + 1):
        t = -1 + 2 * i / n
        dx = t * half
        hi, lo = lids(shape, dx / w)
        if rx:
            c = rz * math.sqrt(max(0.0, 1 - t * t))
            hi, lo = min(hi, cz + c), max(lo, cz - c)
            if hi < lo:
                hi = lo = (hi + lo) / 2
        top.append(bm.verts.new(on_head(s * (EX + dx), EZ + hi, out)[0]))
        bottom.append(bm.verts.new(on_head(s * (EX + dx), EZ + lo, out)[0]))
    mid = [bm.verts.new(on_head(s * (EX - half + 2 * half * i / n), EZ + cz * 0.5 + (lids(shape, (-1 + 2 * i / n) * half / w)[0] + lids(shape, (-1 + 2 * i / n) * half / w)[1]) * 0.1, out)[0]) for i in range(n + 1)]
    for i in range(n):
        for a, b in ((top, mid), (mid, bottom)):
            q = [a[i], a[i + 1], b[i + 1], b[i]]
            if (q[0].co - q[3].co).length + (q[1].co - q[2].co).length > 1e-5:
                bm.faces.new(q)


def ribbon(bm, pts, widths, out):
    """A line on the face whose width changes along it."""
    left, right = [], []
    for i, (x, z) in enumerate(pts):
        p, n = on_head(x, z, out)
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
        side = n.cross((on_head(*b, out)[0] - on_head(*a, out)[0]).normalized()).normalized() * widths[i] * 0.5
        left.append(bm.verts.new(p + side))
        right.append(bm.verts.new(p - side))
    for i in range(len(pts) - 1):
        bm.faces.new((left[i], left[i + 1], right[i + 1], right[i]))


def lash(bm, shape, s, weight=1.0):
    w = EYE_SHAPES[shape][0]
    ts = [-1 + 2 * i / 8 for i in range(9)]
    pts = [(s * (EX + t * w), EZ + lids(shape, t)[0] + 0.002) for t in ts] + [(s * (EX + w * 1.22), EZ + lids(shape, 1)[0] + 0.007)]
    ribbon(bm, pts, [0.004] + [0.0075 * weight + 0.0035 * (i / 8) for i in range(1, 9)] + [0.002], DECAL + 0.008)


def closed_eye(bm, s):
    pts = arc(s * EX, EZ - 0.008, 0.034, 0.02, 9)
    ribbon(bm, pts, [0.004] + [0.011] * 7 + [0.004], DECAL + 0.004)


BZ = Z + 0.052
BROW_SHAPES = {   # points from the inner end out: (x, height), then widths
    "soft": ([(0.03, 0.0), (0.05, 0.008), (0.075, 0.009), (0.1, -0.002)], (0.012, 0.016, 0.014, 0.004)),
    "straight": ([(0.03, 0.0), (0.055, 0.001), (0.08, 0.001), (0.102, -0.003)], (0.015, 0.017, 0.015, 0.006)),
    "keen": ([(0.026, -0.012), (0.05, -0.001), (0.078, 0.013), (0.104, 0.012)], (0.012, 0.018, 0.016, 0.003)),
    "bold": ([(0.026, -0.003), (0.05, 0.006), (0.078, 0.007), (0.104, -0.004)], (0.022, 0.027, 0.023, 0.009)),
}
MZ = Z - 0.092


def nose(bm, length, width, out):
    rk.tube(bm, [on_head(0, Z - 0.012, -0.012)[0], on_head(0, Z - 0.03, out * 0.45)[0], on_head(0, Z - 0.03 - length, out)[0], on_head(0, Z - 0.043 - length, -0.004)[0]],
            [(width * 0.5, 0.01), (width * 0.62, 0.012), (width, 0.012), (width * 0.7, 0.006)], ref=X, seg=8)


# --- hair ---------------------------------------------------------------------------------------------------

def fringe_row(bm, pairs, width, end=6, lift=(0.012, 0.032, 0.03), tip=0.12):
    for y0, y1 in pairs:
        strand(bm, (y0, 64), (y1, end), width, lift, 0.017, tip)


def tousled(bm):
    scalp(bm, 0.09, -0.02, -0.1)
    for yaw, low, lift in ((60, 4, .05), (92, -12, .045), (125, -22, .05), (155, -30, .05), (180, -32, .05), (205, -30, .05), (235, -22, .05), (268, -12, .045), (300, 4, .05)):
        strand(bm, (yaw - 20, 78), (yaw, low), 0.115, (0.015, 0.045, lift), 0.026, 0.1)
    for yaw, p in ((20, 48), (75, 44), (130, 40), (180, 42), (230, 40), (285, 44), (340, 48)):    # the upper layer kicks out
        strand(bm, (yaw + 30, 86), (yaw, p), 0.105, (0.02, 0.05, 0.085), 0.026, 0.08)
    fringe_row(bm, ((-30, -44), (-8, -22), (14, 2), (30, 26), (44, 46)), 0.082, 13, (0.02, 0.05, 0.034))


def parted(bm):
    scalp(bm, 0.085, -0.03, -0.11)
    for y1, p1, w in ((38, 15, .1), (60, 4, .1), (84, -8, .1), (108, -20, .1)):                      # over to the left, off a parting
        strand(bm, (-22, 60), (y1, p1), w, (0.014, 0.05, 0.028), 0.024, 0.25, steps=8)
    for y1, p1 in ((-52, 14), (-74, 0), (-98, -16)):
        strand(bm, (-26, 60), (y1, p1), 0.09, (0.014, 0.034, 0.024), 0.02, 0.25)
    for yaw in (128, 154, 180, 206, 232):
        strand(bm, (yaw * 0.6 + 60, 80), (yaw, -30), 0.115, (0.02, 0.04, 0.02), 0.022, 0.4)
    strand(bm, (-20, 62), (16, 22), 0.085, (0.014, 0.055, 0.036), 0.022, 0.1)


def swept(bm):
    scalp(bm, 0.095, 0.02, -0.1, 0.008)
    for yaw in (-48, -30, -12, 6, 24, 42, 58):                                                           # combed straight back over the top
        far = 180 + (yaw * -0.55)
        a, b = direction(yaw, 34), direction(far, 12)
        pts = [skull((a.lerp(direction(yaw * 0.3 + 0.01, 89), t * 2) if t < 0.5 else direction(yaw * 0.3, 89).lerp(b, t * 2 - 1)).normalized(), l)
               for t, l in ((0, .004), (.1, .03), (.22, .042), (.36, .044), (.5, .04), (.66, .034), (.82, .03), (1, .022))]
        rk.tube(bm, pts, [(0.024, 0.012), (0.036, 0.02), (0.042, 0.023), (0.044, 0.024), (0.044, 0.024), (0.042, 0.022), (0.036, 0.018), (0.01, 0.006)], ref=X, seg=8)


def hang(bm, yaws, low, width, reach, tip=0.3, flare=0.0):
    """Locks from the crown over the side of the head and straight down to height `low`."""
    for yaw in yaws:
        d = direction(yaw, 0)
        x, y = d.x * (HR.x + reach), HC.y + d.y * (HR.y + reach)
        drop = [(x * (1 + flare * k), HC.y + (y - HC.y) * (1 + flare * k), Z - 0.06 + (low - Z + 0.06) * k) for k in (0.0, 0.35, 0.7, 1.0)]
        strand(bm, (yaw * 0.6 + (72 if yaw > 0 else -72) if abs(yaw) > 120 else yaw * 0.9, 80), (yaw, 14), width, (0.014, 0.036, reach), 0.021, tip, drop)


def bob(bm):
    scalp(bm, 0.085, -0.08, -0.12)
    hang(bm, (62, 88, 114, 140, 166, 190, 216, 242, 268, 298), Z - 0.165, 0.105, 0.03, 0.62, 0.04)
    fringe_row(bm, ((-40, -48), (-22, -27), (-6, -8), (8, 9), (24, 28), (42, 48)), 0.074, 10, (0.02, 0.044, 0.03), 0.6)


def flowing(bm):
    scalp(bm, 0.085, -0.08, -0.12)
    hang(bm, (118, 142, 166, 190, 214, 240), 1.27, 0.12, 0.034, 0.25, 0.06)
    for s in (1, -1):                                       # two long locks framing the face
        strand(bm, (s * 6, 70), (s * 62, 4), 0.095, (0.014, 0.046, 0.03), 0.022, 0.12, [(s * 0.158, -0.055, Z - 0.14), (s * 0.15, -0.095, Z - 0.27), (s * 0.13, -0.115, Z - 0.36)])
        strand(bm, (s * 8, 74), (s * 88, -6), 0.11, (0.014, 0.046, 0.03), 0.022, 0.2, [(s * 0.185, 0.0, Z - 0.16), (s * 0.175, 0.01, Z - 0.29)])
    strand(bm, (4, 66), (-30, 17), 0.075, (0.014, 0.052, 0.032), 0.02, 0.1)
    strand(bm, (4, 66), (30, 17), 0.075, (0.014, 0.052, 0.032), 0.02, 0.1)


def pulled_back(bm, to=(180, 30), low=-22):
    scalp(bm, 0.09, -0.01, -0.09, 0.01)
    for yaw in (28, 58, 92, 128, 160, -160, -128, -92, -58, -28):
        strand(bm, (yaw, 26 if abs(yaw) < 70 else low + 8), to, 0.095, (0.006, 0.026, 0.02), 0.016, 0.6)
    fringe_row(bm, ((8, 36), (-6, -34)), 0.062, 8, (0.012, 0.045, 0.032), 0.08)


def ponytail(bm):
    pulled_back(bm, (180, 42))
    root = V((0, HC.y + 0.15, Z + 0.135))
    rk.tube(bm, [root, root + V((0, 0.06, 0.035)), root + V((0, 0.125, -0.02)), root + V((0, 0.15, -0.16)), root + V((0, 0.12, -0.32)), root + V((0, 0.15, -0.42))],
            [(0.035, 0.035), (0.062, 0.05), (0.08, 0.06), (0.078, 0.055), (0.05, 0.036), (0.004, 0.004)], ref=X, seg=8)


def braids(bm):
    scalp(bm, 0.085, -0.03, -0.1)
    for s in (1, -1):
        for y, p in ((40, 14), (66, -2), (92, -14), (122, -22), (152, -28)):
            strand(bm, (s * 4, 74), (s * y, p), 0.1, (0.012, 0.034, 0.02), 0.02, 0.4)
        for i in range(8):
            z = Z - 0.115 - i * 0.045
            rk.blob(bm, V((s * (0.15 - 0.006 * i), -0.085 - 0.01 * min(i, 4) + (0.006 if i % 2 else -0.006), z)), (0.036 - 0.0015 * i, 0.03, 0.033), 8, 6)
        rk.tube(bm, [V((s * 0.105, -0.125, Z - 0.46)), V((s * 0.1, -0.127, Z - 0.53))], [(0.028, 0.024), (0.004, 0.004)], seg=7)
    strand(bm, (0, 70), (-24, 16), 0.075, (0.014, 0.05, 0.034), 0.02, 0.1)
    strand(bm, (0, 70), (24, 16), 0.075, (0.014, 0.05, 0.034), 0.02, 0.1)


def curls(bm):
    scalp(bm, 0.08, -0.03, -0.1, 0.02)
    for pitch, count, r in ((-14, 9, 0.052), (14, 11, 0.058), (42, 9, 0.062), (68, 5, 0.064)):
        for k in range(count):
            yaw = k * 360 / count + pitch
            yaw = (yaw + 180) % 360 - 180
            if abs(yaw) < (74 if pitch < 0 else 44 if pitch < 30 else 0):
                continue
            rk.blob(bm, skull(direction(yaw, pitch), 0.03), (r, r, r * 0.92), 9, 7)
    for yaw, p in ((-34, 33), (-11, 37), (12, 36), (35, 32)):
        rk.blob(bm, skull(direction(yaw, p), 0.034), (0.046, 0.042, 0.042), 9, 7)


def topknot(bm):
    pulled_back(bm, (180, 78), -28)
    k = V((0, 0.03, Z + 0.215))
    rk.blob(bm, k, (0.062, 0.06, 0.05), 12, 8)
    for a in range(5):
        d = V((math.cos(a * TAU / 5 + 0.4), math.sin(a * TAU / 5 + 0.4), 0))
        rk.tube(bm, [k + d * 0.02, k + d * 0.05 + UP * 0.045, k + d * 0.095 + UP * 0.05], [(0.024, 0.016), (0.022, 0.014), (0.003, 0.003)], ref=d.cross(UP), seg=6)


def cropped(bm):
    scalp(bm, 0.085, -0.02, -0.1, 0.007)


HAIR = {"tousled": tousled, "parted": parted, "swept": swept, "bob": bob, "flowing": flowing, "ponytail": ponytail,
        "braids": braids, "curls": curls, "topknot": topknot, "cropped": cropped}


def beard_shell(bm, low_lift, top=-0.055, chin=0.0):
    def keep(p):
        yaw = abs(math.degrees(math.atan2(p.x, -(p.y - HC.y))))
        line = top + (0.05 * smooth01(45, 80, yaw))                        # climbs to the sideburns
        if yaw < 26 and p.z > MZ - 0.014 and low_lift > 0.006:
            return p.z > MZ + 0.017 and p.z < Z + top                   # the mouth stays clear, a moustache over it
        return p.z < Z + line and yaw < 96
    geom_start = len(bm.verts)
    rk.blob(bm, HC, (HR.x + low_lift, HR.y + low_lift, HR.z + low_lift + chin), 36, 26, keep=keep)
    for v in list(bm.verts)[geom_start:]:
        v.co.x *= head_radius_x(max(v.co.z, HC.z - HR.z)) / HR.x


def full_beard(bm):
    beard_shell(bm, 0.02, -0.052, 0.012)
    for x, l in ((-0.06, 0.07), (-0.03, 0.1), (0.0, 0.125), (0.03, 0.1), (0.06, 0.07)):
        a = on_head(x, Z - 0.13, 0.008)[0]
        rk.tube(bm, [a, a + V((-x * 0.1, -0.014, -l * 0.5)), a + V((-x * 0.45, -0.004, -l))], [(0.03, 0.02), (0.028, 0.018), (0.004, 0.004)], ref=X, seg=7)
    moustache(bm)


def moustache(bm):
    for s in (1, -1):
        pts = [on_head(s * x, Z + z, 0.012)[0] for x, z in ((0.004, -0.068), (0.026, -0.07), (0.05, -0.084), (0.068, -0.078))]
        rk.tube(bm, pts, [(0.011, 0.009), (0.013, 0.01), (0.009, 0.007), (0.002, 0.002)], ref=UP, seg=7)


# --- clothes ---------------------------------------------------------------------------------------------------

def body_rows(grow, bottom, extra=()):
    rows = list(extra) + [(z, rx + grow, ry + grow, 0.018, 0, 0) for z, rx, ry in SHIRT[:-1]]
    return [r for r in rows if r[0] >= bottom]


ARM_Z, ARM_Y = 1.441, 0.066


def arm_tube(bm, s, stations, seg=10, caps=True):
    rk.tube(bm, [V((s * x, ARM_Y, ARM_Z + (dz[0] if dz else 0))) for x, r, *dz in stations],
            [(r, r) for x, r, *dz in stations], ref=UP, seg=seg, caps=caps)


def collar(bm, z, r, height, flare=0.03, gap=34):
    drape(bm, [(z, r, r * 0.86, 0.012, gap, 0), (z + height * 0.6, r + flare * 0.5, r * 0.86 + flare * 0.5, 0.02, gap + 6, 0), (z + height, r + flare, r * 0.86 + flare, 0.03, gap + 14, 0)], 18, thick=0.014)


def build_clothes(part, side_part):
    fw = rk.weights_by_distance(["spine_03", "neck_01", "clavicle_l", "clavicle_r"])
    pel = rk.weights_by_distance(["pelvis", "spine_01"])

    def belt(name, mat="Leather", z=1.0, grow=0.03, h=0.024):
        part(name, mat, pel, lambda bm: hoop(bm, z, 0.182 + grow, 0.142 + grow, h, 0.012))
        part(name + "_buckle", "Trim", pel, lambda bm: (rk.blob(bm, V((0, 0.018 - 0.142 - grow - 0.012, z)), (0.034, 0.012, 0.03), 8, 4)))

    # Trench: the wanderer's long coat. Tall collar, short cape over the shoulders, tails that split and flare.
    part("H_top_trench", "Main", hem_weights, lambda bm: (
        drape(bm, [(0.4, 0.33, 0.27, 0.05, 30, 0.05), (0.6, 0.285, 0.235, 0.04, 25, 0.04), (0.82, 0.238, 0.192, 0.025, 17, 0.015), (1.0, 0.205, 0.163, 0.018, 10, 0),
                   (1.12, 0.2, 0.158, 0.018, 12, 0), (1.28, 0.222, 0.17, 0.018, 18, 0), (1.42, 0.226, 0.164, 0.018, 24, 0), (1.5, 0.15, 0.125, 0.014, 32, 0)], 28, 7)))
    part("H_top_trench_cape", "Main", fw, lambda bm: drape(bm, [(1.23, 0.305, 0.225, 0.03, 24, 0.03), (1.34, 0.285, 0.2, 0.024, 24, 0.012), (1.45, 0.215, 0.165, 0.018, 28, 0), (1.52, 0.128, 0.115, 0.012, 36, 0)], 26, 9))
    part("H_top_trench_edge", "Trim", fw, lambda bm: drape(bm, [(1.224, 0.309, 0.229, 0.03, 24, 0.03), (1.243, 0.307, 0.227, 0.03, 24, 0.03)], 26, 9, 0.015))
    part("H_top_trench_collar", "Main", fw, lambda bm: collar(bm, 1.49, 0.126, 0.13, 0.05, 40))
    part("H_top_trench_shirt", "Cloth", hem_weights, lambda bm: drape(bm, body_rows(0.004, 0.9), 16, thick=0) )
    part("H_top_trench_buttons", "Trim", fw, lambda bm: [rk.blob(bm, V((s * 0.062, -0.158 + 0.012 * (z < 1.15), z)), (0.013, 0.008, 0.013), 8, 5) for s in (1, -1) for z in (1.19, 1.1)])
    belt("H_top_trench_belt", z=1.02)
    side_part("H_top_trench_sleeve", "Main", sleeve_weights, lambda bm, s: arm_tube(bm, s, ((0.16, 0.06), (0.22, 0.072), (0.3, 0.074), (0.46, 0.066), (0.62, 0.07), (0.7, 0.076))))
    side_part("H_top_trench_cuff", "Accent", sleeve_weights, lambda bm, s: arm_tube(bm, s, ((0.635, 0.083), (0.715, 0.088))))

    # Ranger: a fitted tunic with a leather harness and a big cowl lying round the neck.
    part("H_top_ranger", "Main", hem_weights, lambda bm: drape(bm, [(0.74, 0.248, 0.205, 0.022, 0, 0.05), (0.88, 0.212, 0.172, 0.018, 0, 0.02)] + body_rows(0.02, 1.0), 24, 6))
    part("H_top_ranger_hem", "Trim", hem_weights, lambda bm: drape(bm, [(0.736, 0.253, 0.21, 0.022, 0, 0.05), (0.758, 0.249, 0.206, 0.022, 0, 0.047)], 24, 6, 0.012))
    part("H_top_ranger_cowl", "Accent", fw, lambda bm: (hoop(bm, 1.505, 0.15, 0.125, 0.05, 0.042, 0.016), hoop(bm, 1.56, 0.118, 0.105, 0.035, 0.03, 0.03),
         panel(bm, [[(-0.15, -0.13, 1.47), (-0.05, -0.17, 1.46), (0.05, -0.17, 1.46), (0.15, -0.13, 1.47)], [(-0.07, -0.168, 1.38), (-0.02, -0.18, 1.37), (0.02, -0.18, 1.37), (0.07, -0.168, 1.38)], [(-0.006, -0.175, 1.29), (-0.002, -0.175, 1.285), (0.002, -0.175, 1.285), (0.006, -0.175, 1.29)]])))
    part("H_top_ranger_strap", "Leather", hem_weights, lambda bm: [
        rk.tube(bm, [V((0.165, y * 0.13 + 0.018, 1.44)), V((0.06, y * 0.182 + 0.018, 1.3)), V((-0.07, y * 0.168 + 0.018, 1.14)), V((-0.185, y * 0.08 + 0.018, 1.03))], [(0.024, 0.009)] * 4, ref=V((1, 0, 1)), seg=6) for y in (1, -1)])
    belt("H_top_ranger_belt")
    part("H_top_ranger_pouch", "Leather", rk.fixed("pelvis"), lambda bm: rk.blob(bm, V((-0.215, -0.03, 0.925)), (0.042, 0.055, 0.062), 10, 7))
    side_part("H_top_ranger_sleeve", "Cloth", sleeve_weights, lambda bm, s: arm_tube(bm, s, ((0.15, 0.078), (0.3, 0.07), (0.46, 0.062), (0.56, 0.066))))
    side_part("H_top_ranger_bracer", "Leather", sleeve_weights, lambda bm, s: (arm_tube(bm, s, ((0.54, 0.064), (0.62, 0.068), (0.72, 0.06)))))
    side_part("H_top_ranger_cap", "Main", sleeve_weights, lambda bm, s: arm_tube(bm, s, ((0.15, 0.09), (0.24, 0.088), (0.3, 0.092))))

    # Plate: a knight's cuirass with a ridge, layered shoulders and a cloth tabard.
    part("H_top_plate", "Steel", hem_weights, lambda bm: (
        drape(bm, [(1.0, 0.2, 0.162, 0.018, 0, 0), (1.12, 0.198, 0.16, 0.016, 0, 0), (1.27, 0.232, 0.19, 0.01, 0, 0), (1.38, 0.232, 0.182, 0.012, 0, 0), (1.47, 0.18, 0.14, 0.016, 0, 0), (1.53, 0.108, 0.1, 0.012, 0, 0)], 20),
        hoop(bm, 1.545, 0.105, 0.098, 0.03, 0.014, 0.01)))
    part("H_top_plate_trim", "Trim", hem_weights, lambda bm: (hoop(bm, 1.575, 0.108, 0.101, 0.008, 0.016, 0.01),
        rk.tube(bm, [V((0, -0.128, 1.47)), V((0, -0.178, 1.36)), V((0, -0.186, 1.26)), V((0, -0.15, 1.1))], [(0.009, 0.008)] * 4, seg=6)))
    part("H_top_plate_tabard", "Main", hem_weights, lambda bm: [panel(bm, [[(x * w, y * (d - abs(x) * 0.05) + 0.018, z - (0.05 * (1 - abs(x)) if z < 0.6 else 0)) for x in (-1, -0.5, 0, 0.5, 1)] for z, w, d in
         ((1.0, 0.11, 0.178), (0.82, 0.12, 0.205), (0.52, 0.13, 0.24))][::(1 if y < 0 else -1)]) for y in (-1, 1)])
    part("H_top_plate_tassets", "Steel", hem_weights, lambda bm: [rk.tube(bm, [V((s * 0.195, 0.015, 1.0)), V((s * 0.225, 0.012, 0.9)), V((s * 0.24, 0.01, 0.79))], [(0.1, 0.022), (0.118, 0.024), (0.085, 0.014)], ref=V((0, 1, 0)), seg=8) for s in (1, -1)])
    belt("H_top_plate_belt", grow=0.028)
    side_part("H_top_plate_arm", "Cloth", sleeve_weights, lambda bm, s: arm_tube(bm, s, ((0.15, 0.074), (0.3, 0.068), (0.5, 0.06))))
    side_part("H_top_plate_shoulder", "Steel", sleeve_weights, lambda bm, s: (
        rk.blob(bm, V((s * 0.215, 0.05, 1.475)), (0.105, 0.115, 0.075), 14, 9, keep=lambda p: p.z > 1.44),
        rk.blob(bm, V((s * 0.275, 0.056, 1.445)), (0.09, 0.106, 0.075), 14, 9, keep=lambda p: p.z > 1.415)))
    side_part("H_top_plate_gauntlet", "Steel", sleeve_weights, lambda bm, s: (arm_tube(bm, s, ((0.5, 0.074), (0.58, 0.07), (0.72, 0.062))), arm_tube(bm, s, ((0.485, 0.084), (0.52, 0.08)))))

    # Ronin: crossed robe, wide sleeves, a broad sash with a knot.
    part("H_top_ronin", "Main", hem_weights, lambda bm: drape(bm, [(0.74, 0.268, 0.224, 0.022, 0, 0.03), (0.86, 0.236, 0.192, 0.018, 0, 0.01), (1.0, 0.196, 0.156, 0.018, 0, 0)] + [(1.12, 0.195, 0.155, 0.018, 0, 0), (1.28, 0.22, 0.168, 0.018, 0, 0), (1.42, 0.226, 0.162, 0.018, 0, 0), (1.5, 0.145, 0.118, 0.016, 0, 0)], 24, 5))
    part("H_top_ronin_lapel", "Cloth", hem_weights, lambda bm: (
        rk.tube(bm, [V((0.1, 0.09, 1.525)), V((0.115, -0.03, 1.525)), V((0.075, -0.128, 1.45)), V((0.0, -0.172, 1.3)), V((-0.085, -0.16, 1.13))], [(0.03, 0.014)] * 5, ref=V((1, 0, 0.4)), seg=6),
        rk.tube(bm, [V((-0.1, 0.09, 1.525)), V((-0.115, -0.03, 1.525)), V((-0.075, -0.124, 1.45)), V((-0.012, -0.16, 1.325))], [(0.03, 0.014)] * 4, ref=V((-1, 0, 0.4)), seg=6),
        rk.tube(bm, [V((0.1, 0.09, 1.525)), V((0, 0.13, 1.53)), V((-0.1, 0.09, 1.525))], [(0.03, 0.014)] * 3, ref=UP, seg=6)))
    part("H_top_ronin_sash", "Accent", pel, lambda bm: (drape(bm, [(0.965, 0.212, 0.172, 0.018, 0, 0), (1.03, 0.216, 0.176, 0.018, 0, 0), (1.095, 0.21, 0.17, 0.018, 0, 0)], 22, thick=0.016),
        rk.blob(bm, V((0.1, -0.158, 1.03)), (0.036, 0.024, 0.034), 10, 7),
        rk.tube(bm, [V((0.1, -0.165, 1.02)), V((0.125, -0.19, 0.88)), V((0.12, -0.2, 0.74))], [(0.026, 0.008), (0.034, 0.008), (0.036, 0.007)], ref=X, seg=6),
        rk.tube(bm, [V((0.09, -0.168, 1.02)), V((0.075, -0.198, 0.9)), V((0.07, -0.208, 0.8))], [(0.024, 0.008), (0.03, 0.008), (0.032, 0.007)], ref=X, seg=6)))
    part("H_top_ronin_cord", "Trim", pel, lambda bm: hoop(bm, 1.03, 0.222, 0.182, 0.008, 0.008))
    side_part("H_top_ronin_sleeve", "Main", sleeve_weights, lambda bm, s: rk.tube(bm, [V((s * x, ARM_Y + 0.0, ARM_Z - d)) for x, d in ((0.15, 0), (0.32, 0.012), (0.48, 0.032), (0.62, 0.05))],
        [(0.084, 0.082), (0.094, 0.084), (0.122, 0.082), (0.146, 0.078)], ref=UP, seg=12))
    side_part("H_top_ronin_wrap", "Cloth", sleeve_weights, lambda bm, s: arm_tube(bm, s, ((0.6, 0.05), (0.75, 0.047))))

    # Mage: a full robe to the ankles, a star-hemmed mantle and a gold centre band.
    part("H_top_mage", "Main", hem_weights, lambda bm: drape(bm, [(0.13, 0.335, 0.3, 0.03, 0, 0.05), (0.4, 0.29, 0.25, 0.026, 0, 0.04), (0.75, 0.232, 0.192, 0.02, 0, 0.015)] + body_rows(0.016, 1.0), 28, 7))
    part("H_top_mage_hem", "Trim", hem_weights, lambda bm: drape(bm, [(0.125, 0.341, 0.306, 0.03, 0, 0.05), (0.175, 0.334, 0.299, 0.0295, 0, 0.05)], 28, 7, 0.014))
    part("H_top_mage_band", "Accent", hem_weights, lambda bm: panel(bm, [[(x * w, -d, z) for x in (-1, 0, 1)] for z, w, d in ((1.36, 0.05, 0.158), (1.2, 0.05, 0.158), (1.02, 0.05, 0.15), (0.75, 0.058, 0.186), (0.42, 0.068, 0.24), (0.19, 0.074, 0.282))]))
    part("H_top_mage_mantle", "Accent", fw, lambda bm: drape(bm, [(lambda a: 1.2 - 0.055 * math.cos(8 * (a + math.pi / 2)), 0.31, 0.225, 0.025, 0, 0), (1.33, 0.288, 0.2, 0.022, 0, 0), (1.45, 0.215, 0.165, 0.018, 0, 0), (1.53, 0.12, 0.108, 0.012, 0, 0)], 32))
    part("H_top_mage_mantle2", "Trim", fw, lambda bm: (hoop(bm, 1.53, 0.128, 0.116, 0.022, 0.016, 0.012), rk.blob(bm, V((0, -0.155, 1.475)), (0.03, 0.016, 0.036), 8, 6)))
    belt("H_top_mage_belt", "Trim", h=0.018, grow=0.02)
    side_part("H_top_mage_sleeve", "Main", sleeve_weights, lambda bm, s: rk.tube(bm, [V((s * x, ARM_Y, ARM_Z - d)) for x, d in ((0.15, 0), (0.34, 0.004), (0.52, 0.03), (0.68, 0.062))],
        [(0.082, 0.08), (0.076, 0.074), (0.108, 0.084), (0.15, 0.092)], ref=UP, seg=12))
    side_part("H_top_mage_cuff", "Trim", sleeve_weights, lambda bm, s: rk.tube(bm, [V((s * x, ARM_Y, ARM_Z - d)) for x, d in ((0.67, 0.06), (0.695, 0.064))], [(0.152, 0.095), (0.156, 0.097)], ref=UP, seg=12))

    # Artisan: rolled sleeves, a fitted waistcoat, a knotted neckerchief.
    part("H_top_artisan", "Cloth", hem_weights, lambda bm: drape(bm, [(0.9, 0.2, 0.162, 0.018, 0, 0)] + body_rows(0.006, 1.0), 20))
    part("H_top_artisan_vest", "Main", hem_weights, lambda bm: drape(bm, [(0.93, 0.222, 0.178, 0.018, 12, 0), (1.02, 0.202, 0.16, 0.018, 5, 0), (1.14, 0.196, 0.154, 0.018, 5, 0), (1.28, 0.217, 0.166, 0.018, 13, 0), (1.42, 0.214, 0.158, 0.018, 28, 0), (1.49, 0.16, 0.13, 0.018, 38, 0)], 24))
    part("H_top_artisan_buttons", "Trim", hem_weights, lambda bm: [rk.blob(bm, V((0.03, -0.142 - 0.012 * (z > 1.2), z)), (0.011, 0.009, 0.011), 8, 5) for z in (1.06, 1.14, 1.22)])
    part("H_top_artisan_scarf", "Accent", fw, lambda bm: (hoop(bm, 1.52, 0.118, 0.105, 0.032, 0.028, 0.01), rk.blob(bm, V((0.035, -0.128, 1.5)), (0.03, 0.022, 0.028), 9, 6),
        rk.tube(bm, [V((0.035, -0.135, 1.49)), V((0.055, -0.168, 1.42)), V((0.06, -0.172, 1.34))], [(0.018, 0.008), (0.032, 0.009), (0.036, 0.006)], ref=X, seg=6)))
    belt("H_top_artisan_belt", grow=0.024)
    part("H_top_artisan_pouch", "Leather", rk.fixed("pelvis"), lambda bm: [rk.blob(bm, V((s * 0.2, -0.05, 0.93)), (0.036, 0.05, 0.055), 10, 7) for s in (1, -1)])
    side_part("H_top_artisan_sleeve", "Cloth", sleeve_weights, lambda bm, s: arm_tube(bm, s, ((0.15, 0.082), (0.28, 0.082), (0.4, 0.074))))
    side_part("H_top_artisan_roll", "Cloth", sleeve_weights, lambda bm, s: arm_tube(bm, s, ((0.385, 0.082), (0.41, 0.09), (0.45, 0.09), (0.47, 0.08))))
    side_part("H_top_artisan_arm", "Skin", sleeve_weights, lambda bm, s: arm_tube(bm, s, ((0.42, 0.054), (0.55, 0.052), (0.76, 0.042))))

    # Nomad: a heavy striped poncho, longer at the front and back.
    hem = lambda base: lambda a: base - 0.13 * abs(math.sin(a)) ** 1.5
    ring = lambda base, k: (hem(base), 0.4 - k * 0.055, 0.27 - k * 0.028, 0.02, 0, 0.03 - 0.007 * k)
    poncho = [ring(1.08, 0), ring(1.115, 0.25), ring(1.16, 0.6), ring(1.19, 0.85), (lambda a: 1.3 - 0.07 * abs(math.sin(a)), 0.36, 0.25, 0.024, 0, 0.01), (1.41, 0.295, 0.212, 0.022, 0, 0), (1.5, 0.155, 0.135, 0.015, 0, 0)]
    pw = rk.weights_by_distance(["spine_02", "spine_03", "clavicle_l", "clavicle_r"], top=3)
    part("H_top_nomad", "Main", pw, lambda bm: drape(bm, poncho, 30, 8))
    out = lambda r, g: (r[0], r[1] + g, r[2] + g, r[3], r[4], r[5])
    part("H_top_nomad_stripe", "Accent", pw, lambda bm: drape(bm, [out(poncho[1], 0.006), out(poncho[2], 0.006)], 30, 8, 0.012))
    part("H_top_nomad_edge", "Trim", pw, lambda bm: drape(bm, [out(ring(1.074, 0), 0.006), out(ring(1.09, 0.1), 0.006)], 30, 8, 0.014))
    part("H_top_nomad_neck", "Accent", fw, lambda bm: (hoop(bm, 1.52, 0.135, 0.118, 0.045, 0.036, 0.014), hoop(bm, 1.565, 0.112, 0.1, 0.03, 0.026, 0.012)))
    part("H_top_nomad_shirt", "Cloth", hem_weights, lambda bm: drape(bm, [(0.84, 0.238, 0.196, 0.018, 0, 0.02)] + body_rows(0.012, 0.94), 20, 6))
    belt("H_top_nomad_belt")
    side_part("H_top_nomad_sleeve", "Cloth", sleeve_weights, lambda bm, s: arm_tube(bm, s, ((0.15, 0.056), (0.3, 0.056), (0.44, 0.06), (0.6, 0.064))))
    side_part("H_top_nomad_wrap", "Leather", sleeve_weights, lambda bm, s: arm_tube(bm, s, ((0.58, 0.066), (0.65, 0.062), (0.73, 0.056))))


def build_legs(part, side_part):
    legw = lambda side: rk.weights_by_distance(["pelvis", f"thigh_{side}", f"calf_{side}"], top=2)
    calf = lambda side: rk.weights_by_distance([f"calf_{side}"], top=1)
    foot = lambda side: rk.weights_by_distance([f"calf_{side}", f"foot_{side}", f"ball_{side}"], top=2)
    leg = lambda bm, s, st: rk.tube(bm, [V((s * x, y, z)) for z, x, y, r in st], [(r, r) for z, x, y, r in st], ref=X, seg=12)
    side_part("H_legs_trousers", "Second", legw, lambda bm, s: leg(bm, s, ((1.0, 0.085, 0.01, 0.106), (0.85, 0.092, 0.006, 0.098), (0.68, 0.095, 0.008, 0.088), (0.5, 0.094, 0.01, 0.08), (0.32, 0.092, 0.025, 0.068), (0.12, 0.092, 0.03, 0.062))))
    side_part("H_legs_baggy", "Second", legw, lambda bm, s: leg(bm, s, ((1.0, 0.085, 0.01, 0.115), (0.84, 0.098, 0.004, 0.112), (0.62, 0.11, 0.006, 0.134), (0.48, 0.102, 0.012, 0.128), (0.39, 0.094, 0.02, 0.09), (0.12, 0.092, 0.03, 0.06))))
    side_part("H_legs_hakama", "Second", legw, lambda bm, s: (
        rk.tube(bm, [V((s * x, y, z)) for z, x, y, r in ((1.0, 0.088, 0.012, 0.115), (0.75, 0.105, 0.006, 0.135), (0.5, 0.118, 0.015, 0.152), (0.24, 0.124, 0.03, 0.168))],
                [(0.115, 0.115), (0.13, 0.142), (0.142, 0.168), (0.15, 0.19)], ref=X, seg=12)))
    # Boots: a shaped foot, a tall shaft and a folded cuff.
    def shoe(bm, s, grow=0.0):
        x = s * 0.092
        rk.tube(bm, [V((x, 0.085, 0.075)), V((x, 0.05, 0.075)), V((x, -0.03, 0.074)), V((x * 1.06, -0.13, 0.058)), V((x * 1.08, -0.21, 0.05)), V((x * 1.08, -0.25, 0.045))],
                [(0.03, 0.045), (0.062 + grow, 0.07), (0.07 + grow, 0.07), (0.078 + grow, 0.053), (0.064 + grow, 0.043), (0.03, 0.026)], ref=X, seg=12)

    def sole(bm, s):
        x = s * 0.092
        rk.tube(bm, [V((x, 0.1, 0.014)), V((x, 0.05, 0.014)), V((x, -0.03, 0.014)), V((x * 1.06, -0.13, 0.014)), V((x * 1.08, -0.22, 0.014)), V((x * 1.08, -0.265, 0.014))],
                [(0.04, 0.016), (0.068, 0.016), (0.074, 0.016), (0.084, 0.016), (0.07, 0.016), (0.03, 0.014)], ref=X, seg=8)
    shaft = lambda bm, s, st: rk.tube(bm, [V((s * 0.092, 0.03, z)) for z, r in st], [(r, r * 1.04) for z, r in st], ref=X, seg=12)
    side_part("H_feet_boots", "Leather", foot, lambda bm, s: (shoe(bm, s), shaft(bm, s, ((0.06, 0.066), (0.16, 0.076), (0.3, 0.088), (0.44, 0.1)))))
    side_part("H_feet_boots_cuff", "Leather", calf, lambda bm, s: shaft(bm, s, ((0.375, 0.112), (0.385, 0.119), (0.465, 0.121), (0.475, 0.11))))
    side_part("H_feet_boots_sole", "Dark", foot, sole)
    side_part("H_feet_boots_strap", "Trim", foot, lambda bm, s: rk.blob(bm, V((s * 0.17, 0.02, 0.2)), (0.014, 0.022, 0.018), 8, 5))
    side_part("H_feet_sandals", "Skin", foot, lambda bm, s: (shoe(bm, s, -0.008),))
    side_part("H_feet_sandals_wrap", "Cloth", calf, lambda bm, s: shaft(bm, s, ((0.1, 0.064), (0.2, 0.074), (0.34, 0.086), (0.42, 0.09))))
    side_part("H_feet_sandals_strap", "Leather", foot, lambda bm, s: (
        [rk.tube(bm, [V((s * 0.092 + dx, y, z)) for dx, z in ((-0.078, 0.03), (-0.05, 0.1), (0.0, 0.122), (0.05, 0.1), (0.078, 0.03))], [(0.013, 0.007)] * 5, ref=V((0, 1, 0)), seg=6) for y in (-0.15, -0.05)],
        [shaft(bm, s, ((z, 0.072 + (z - 0.1) * 0.085), (z + 0.022, 0.0745 + (z - 0.1) * 0.085))) for z in (0.17, 0.26, 0.35)]))
    side_part("H_feet_sandals_sole", "Dark", foot, sole)
    side_part("H_feet_greaves", "Steel", foot, lambda bm, s: (shoe(bm, s, 0.004), shaft(bm, s, ((0.06, 0.07), (0.16, 0.08), (0.32, 0.096), (0.46, 0.104)))))
    side_part("H_feet_greaves_knee", "Steel", calf, lambda bm, s: rk.blob(bm, V((s * 0.095, -0.045, 0.5)), (0.082, 0.06, 0.085), 12, 8))
    side_part("H_feet_greaves_trim", "Trim", calf, lambda bm, s: shaft(bm, s, ((0.445, 0.11), (0.465, 0.111))))
    side_part("H_feet_greaves_sole", "Dark", foot, sole)


# --- headwear, face gear, things on the back ------------------------------------------------------------------------

def build_extras(part, side_part):
    hw = rk.fixed("Head")
    fw = rk.weights_by_distance(["spine_03", "neck_01", "clavicle_l", "clavicle_r"])
    back = rk.weights_by_distance(["spine_02", "spine_03"], top=2)
    y0 = HC.y + 0.004
    tilt = lambda k: lambda a, i: (1.0, -k * i_weight(i) * math.sin(a))
    i_weight = lambda i: 1.0

    # Drifter: a wide woven cone, tipped so the face shows under it.
    def cone(bm, dz=0.0, rings=((0.44, 0.045), (0.36, 0.088), (0.25, 0.142), (0.13, 0.205), (0.05, 0.252), (0.012, 0.268))):
        lathe(bm, [(r, Z + 0.035 + h + dz) for r, h in rings], 32, (0, y0), warp=lambda a, i: (1.0, -0.075 * math.sin(a) * rings[i][0] / 0.44))
    part("H_head_drifter", "Straw", hw, lambda bm: (cone(bm), cone(bm, -0.012)))
    part("H_head_drifter_rings", "Leather", hw, lambda bm: [rk.tube(bm, [V((math.cos(a) * r, y0 + math.sin(a) * r * 0.97, Z + 0.035 + h + 0.003 - 0.075 * math.sin(a) * r / 0.44)) for a in [k * TAU / 32 for k in range(32)]],
        [(0.006, 0.006)] * 32, ref=UP, seg=4, closed=True) for r, h in ((0.44, 0.042), (0.3, 0.118), (0.12, 0.212))])
    part("H_head_drifter_cord", "Accent", hw, lambda bm: [rk.tube(bm, [skull(direction(s * 88, 24), 0.03), skull(direction(s * 72, -20), 0.02), skull(direction(s * 30, -58), 0.012), skull(direction(0, -72), 0.012)], [(0.007, 0.007)] * 4, seg=6) for s in (1, -1)])

    # Wayfarer: a broad felt hat, brim dipping front and back, a pinched crown, a band and a feather.
    brim = lambda a, i: (1.0 + 0.05 * abs(math.cos(a)), (0.055 * abs(math.cos(a)) ** 2 - 0.02 * abs(math.sin(a))) * (1 if i in (0, 1) else 0.4 if i == 2 else 0))
    hatz = Z + 0.085
    part("H_head_wayfarer", "Accent", hw, lambda bm: (
        lathe(bm, [(0.2, hatz - 0.012), (0.375, hatz - 0.018), (0.385, hatz - 0.006), (0.29, hatz + 0.012), (0.204, hatz + 0.012), (0.194, hatz + 0.09), (0.176, hatz + 0.155), (0.14, hatz + 0.185), (0.07, hatz + 0.168)], 32, (0, y0),
              warp=lambda a, i: ((1.0 + 0.05 * abs(math.cos(a)), 0.05 * math.cos(a) ** 2 - 0.028 * abs(math.sin(a))) if i in (1, 2) else (1.02, 0.018 * math.cos(a) ** 2) if i == 3 else
                                 (1.0 - (0.13 if i >= 6 else 0.0) * math.cos(a) ** 2 * (0.6 if i == 6 else 1), 0.0)))))
    part("H_head_wayfarer_band", "Leather", hw, lambda bm: hoop(bm, hatz + 0.036, 0.205, 0.199, 0.022, 0.007, y0, 28))
    part("H_head_wayfarer_buckle", "Trim", hw, lambda bm: rk.blob(bm, V((0.1, y0 - 0.178, hatz + 0.036)), (0.02, 0.012, 0.022), 8, 5))
    part("H_head_wayfarer_feather", "White", hw, lambda bm: rk.tube(bm, [V((0.196, y0 + 0.03, hatz + 0.03)), V((0.225, y0 + 0.09, hatz + 0.13)), V((0.225, y0 + 0.17, hatz + 0.21)), V((0.21, y0 + 0.25, hatz + 0.25))],
        [(0.006, 0.004), (0.028, 0.005), (0.026, 0.005), (0.002, 0.002)], ref=V((0, -0.6, 0.8)), seg=6))

    # Witch: a tall crown that folds over, wide soft brim.
    def witch(bm):
        lathe(bm, [(0.2, hatz - 0.014), (0.42, hatz - 0.03), (0.428, hatz - 0.018), (0.3, hatz + 0.01), (0.205, hatz + 0.016)], 32, (0, y0), closed_top=False, warp=lambda a, i: (1.0, (0.022 * math.sin(3 * a) - 0.02 * math.sin(a)) if i in (1, 2) else 0.0))
        rk.tube(bm, [V((0, y0, hatz)), V((0, y0 + 0.005, hatz + 0.1)), V((0.01, y0 + 0.03, hatz + 0.22)), V((0.04, y0 + 0.08, hatz + 0.32)), V((0.1, y0 + 0.15, hatz + 0.375)), V((0.17, y0 + 0.2, hatz + 0.35)), V((0.21, y0 + 0.22, hatz + 0.29))],
                [(0.206, 0.2), (0.176, 0.17), (0.13, 0.126), (0.092, 0.088), (0.062, 0.058), (0.034, 0.032), (0.005, 0.005)], ref=X, seg=18)
    part("H_head_witch", "Main", hw, witch)
    part("H_head_witch_band", "Trim", hw, lambda bm: hoop(bm, hatz + 0.034, 0.206, 0.2, 0.018, 0.007, y0, 28))
    part("H_head_witch_star", "Trim", hw, lambda bm: rk.blob(bm, V((0.205, y0 + 0.222, hatz + 0.265)), (0.024, 0.024, 0.026), 8, 6))

    # Hood: deep, soft, coming to a small point behind, open round the face.
    def hood_shape(bm):
        def keep(p):
            yaw = abs(math.degrees(math.atan2(p.x, -(p.y - HC.y))))
            return not (yaw < 62 and p.z < Z + 0.135 and p.y < HC.y - 0.02) and p.z > Z - 0.19
        rk.blob(bm, HC + V((0, 0.022, 0.012)), (HR.x + 0.045, HR.y + 0.06, HR.z + 0.045), 32, 22, keep=keep)
        for v in bm.verts:                                    # the point at the back
            t = smooth01(0.1, 0.21, v.co.y - HC.y) * smooth01(-0.02, 0.12, v.co.z - Z)
            v.co += V((0, 0.05, 0.02)) * t
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.016)
    part("H_head_hood", "Accent", rk.weights_by_distance(["Head", "neck_01"], top=2), hood_shape)
    part("H_head_hood_collar", "Accent", fw, lambda bm: drape(bm, [(1.4, 0.262, 0.192, 0.02, 0, 0.02), (1.47, 0.215, 0.172, 0.018, 0, 0), (1.54, 0.165, 0.15, 0.016, 0, 0), (1.6, 0.172, 0.165, 0.02, 10, 0)], 24, 7, 0.018))
    part("H_head_hood_clasp", "Trim", fw, lambda bm: rk.blob(bm, V((0, -0.16, 1.495)), (0.028, 0.014, 0.028), 10, 6))

    # Helm: open-faced steel with a brow ridge, cheek guards and a crest of cloth.
    def helm_shape(bm):
        def keep(p):
            yaw = abs(math.degrees(math.atan2(p.x, -(p.y - HC.y))))
            return p.z > Z - 0.13 and not (yaw < 50 and p.z < Z + 0.06) 
        rk.blob(bm, HC + V((0, 0.006, 0.01)), (HR.x + 0.04, HR.y + 0.045, HR.z + 0.045), 32, 22, keep=keep)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.018)
    part("H_head_helm", "Steel", hw, helm_shape)
    part("H_head_helm_trim", "Trim", hw, lambda bm: (
        rk.tube(bm, [skull(direction(y, 20 + 3 * math.cos(math.radians(y * 3))), 0.047) for y in range(-60, 61, 15)], [(0.017, 0.011)] * 9, ref=UP, seg=6),
        rk.tube(bm, [skull(direction(0, 22), 0.05), skull(direction(0, 4), 0.045), skull(direction(0, -8), 0.03)], [(0.014, 0.01), (0.012, 0.01), (0.005, 0.005)], ref=X, seg=6)))
    part("H_head_helm_crest", "Accent", hw, lambda bm: rk.tube(bm, [V((0, y0 - 0.12, Z + 0.19)), V((0, y0 - 0.06, Z + 0.285)), V((0, y0 + 0.05, Z + 0.31)), V((0, y0 + 0.17, Z + 0.24)), V((0, y0 + 0.25, Z + 0.09)), V((0, y0 + 0.26, Z - 0.07))],
        [(0.012, 0.02), (0.026, 0.05), (0.03, 0.06), (0.032, 0.06), (0.03, 0.05), (0.006, 0.01)], ref=X, seg=8))

    # Beret, headband with tails, circlet, fox ears.
    part("H_head_beret", "Accent", hw, lambda bm: (hoop(bm, Z + 0.088, 0.188, 0.182, 0.016, 0.014, y0, 26),
        rk.tube(bm, [V((0.0, y0, Z + 0.09)), V((0.014, y0 + 0.012, Z + 0.125)), V((0.026, y0 + 0.02, Z + 0.165)), V((0.036, y0 + 0.022, Z + 0.2)), V((0.04, y0 + 0.022, Z + 0.216))], [(0.188, 0.182), (0.232, 0.224), (0.226, 0.216), (0.165, 0.158), (0.07, 0.07)], ref=X, seg=22),
        rk.tube(bm, [V((0.04, y0 + 0.022, Z + 0.21)), V((0.046, y0 + 0.022, Z + 0.24))], [(0.012, 0.012), (0.008, 0.008)], seg=6)))
    part("H_head_headband", "Accent", hw, lambda bm: (
        rk.tube(bm, [HC + V((math.cos(a) * (HR.x + 0.03), math.sin(a) * (HR.y + 0.032), 0.077 + 0.008 * math.sin(a))) for a in [k * TAU / 28 for k in range(28)]], [(0.023, 0.009)] * 28, ref=UP, seg=6, closed=True),
        rk.blob(bm, V((0.02, HC.y + 0.2, Z + 0.085)), (0.028, 0.022, 0.026), 9, 6),
        rk.tube(bm, [V((0.02, HC.y + 0.205, Z + 0.08)), V((0.06, HC.y + 0.27, Z + 0.02)), V((0.05, HC.y + 0.33, Z - 0.09)), V((0.08, HC.y + 0.36, Z - 0.2))], [(0.014, 0.006), (0.026, 0.006), (0.028, 0.006), (0.022, 0.004)], ref=X, seg=6),
        rk.tube(bm, [V((0.02, HC.y + 0.205, Z + 0.08)), V((-0.02, HC.y + 0.26, Z - 0.01)), V((-0.01, HC.y + 0.29, Z - 0.12))], [(0.014, 0.006), (0.024, 0.006), (0.022, 0.004)], ref=X, seg=6)))
    part("H_head_circlet", "Trim", hw, lambda bm: (
        rk.tube(bm, [HC + V((math.cos(a) * (HR.x + 0.032), math.sin(a) * (HR.y + 0.034), 0.07 + 0.012 * -math.sin(a))) for a in [k * TAU / 30 for k in range(30)]], [(0.01, 0.007)] * 30, ref=UP, seg=6, closed=True),
        [rk.tube(bm, [HC + V((math.sin(b) * (HR.x + 0.032), -math.cos(b) * (HR.y + 0.034), 0.08)), HC + V((math.sin(b) * (HR.x + 0.03), -math.cos(b) * (HR.y + 0.032), 0.08 + h))], [(0.016, 0.007), (0.003, 0.003)], ref=V((math.cos(b), math.sin(b), 0)), seg=6)
         for b, h in ((0, 0.075), (0.34, 0.05), (-0.34, 0.05), (0.66, 0.035), (-0.66, 0.035))]))
    part("H_head_circlet_gem", "Accent", hw, lambda bm: rk.blob(bm, HC + V((0, -HR.y - 0.045, 0.085)), (0.016, 0.01, 0.02), 8, 6))
    ear = lambda bm, s, k, lift: rk.tube(bm, [skull(direction(s * 34 , 56), 0.0) + V((0, -lift, 0)), skull(direction(s * 36, 52), 0.075 * k) + V((0, -lift, 0.02)), skull(direction(s * 36, 50), 0.16 * k) + V((0, -lift, 0.04))],
        [(0.066 * k, 0.03), (0.05 * k, 0.022), (0.004, 0.004)], ref=X, seg=8)
    part("H_head_foxears", "Hair", hw, lambda bm: [ear(bm, s, 1.0, 0.0) for s in (1, -1)])
    part("H_head_foxears_in", "White", hw, lambda bm: [ear(bm, s, 0.7, 0.024) for s in (1, -1)])

    # --- on the face
    ring_eye = lambda bm, s, r, lift: rk.tube(bm, [on_head(s * (EX + 0.004) + math.cos(a) * r, EZ + math.sin(a) * r, lift)[0] for a in [k * TAU / 18 for k in range(18)]], [(0.0055, 0.0055)] * 18, seg=5, closed=True)
    part("H_extra_glasses", "Trim", hw, lambda bm: ([ring_eye(bm, s, 0.046, 0.03) for s in (1, -1)],
        rk.tube(bm, [on_head(x, EZ + 0.012, 0.034)[0] for x in (-0.024, 0, 0.024)], [(0.005, 0.005)] * 3, seg=5),
        [rk.tube(bm, [on_head(s * 0.112, EZ + 0.008, 0.028)[0], V((s * 0.176, -0.04, EZ + 0.012)), V((s * 0.176, 0.03, EZ + 0.004))], [(0.005, 0.005)] * 3, seg=5) for s in (1, -1)]))
    part("H_extra_eyepatch", "Dark", hw, lambda bm: (
        rk.tube(bm, [on_head(-EX, EZ + 0.002, 0.004)[0], on_head(-EX, EZ + 0.002, 0.026)[0]], [(0.05, 0.046), (0.036, 0.034)], ref=X, seg=14),
        rk.tube(bm, [skull(direction(y, 90 - abs(90 - k) if False else p), 0.036) for k, (y, p) in enumerate(((-24, 6), (0, 26), (40, 30), (90, 18), (150, 4), (200, 0), (262, 0), (318, 2)))], [(0.008, 0.005)] * 8, ref=UP, seg=6)))
    def veil(bm):
        def keep(p):
            yaw = abs(math.degrees(math.atan2(p.x, -(p.y - HC.y))))
            return p.z < Z - 0.038 + 0.03 * smooth01(30, 90, yaw) and yaw < 178 and p.z > Z - 0.172
        rk.blob(bm, HC, (HR.x + 0.02, HR.y + 0.024, HR.z + 0.02), 32, 24, keep=keep)
        for v in bm.verts:
            v.co.x *= (head_radius_x(max(v.co.z, HC.z - HR.z)) / HR.x + 0.05)
    part("H_extra_veil", "Accent", hw, veil, recalc=False, outward=lambda c: c - HC)
    # A white fox mask pushed up on one side of the head.
    m_c = skull(direction(58, 26), 0.05)
    m_n = (direction(58, 14)).normalized()
    m_s = UP.cross(m_n).normalized()
    m_u = m_n.cross(m_s).normalized()
    at = lambda x, z, o=0.0: m_c + m_s * x + m_u * z + m_n * o
    part("H_extra_foxmask", "White", hw, lambda bm: (
        rk.tube(bm, [at(0, 0.0, -0.03), at(0, 0, 0.01), at(0, -0.012, 0.04), at(0, -0.022, 0.075)], [(0.088, 0.1), (0.08, 0.09), (0.045, 0.05), (0.012, 0.012)], ref=m_s, seg=16),
        [rk.tube(bm, [at(s * 0.05, 0.06, -0.01), at(s * 0.064, 0.11, -0.005), at(s * 0.072, 0.155, -0.01)], [(0.034, 0.014), (0.024, 0.01), (0.003, 0.003)], ref=m_s, seg=8) for s in (1, -1)]))
    part("H_extra_foxmask_red", "FoxRed", hw, lambda bm: (
        [rk.tube(bm, [at(s * 0.016, 0.004, 0.044), at(s * 0.036, 0.02, 0.031), at(s * 0.062, 0.036, 0.016)], [(0.004, 0.005), (0.009, 0.005), (0.003, 0.004)], ref=m_u, seg=6) for s in (1, -1)],
        [rk.tube(bm, [at(s * 0.054, 0.075, 0.006), at(s * 0.066, 0.13, 0.004)], [(0.014, 0.006), (0.003, 0.003)], ref=m_s, seg=6) for s in (1, -1)],
        rk.blob(bm, at(0, -0.022, 0.076), (0.013, 0.013, 0.012), 8, 6), rk.blob(bm, at(0, 0.055, 0.028), (0.011, 0.011, 0.015), 8, 6)))

    # --- shoulders and back
    def fur(bm):
        for ring_z, r, rx, ry, n, off in ((1.475, 0.068, 0.2, 0.15, 14, 0.0), (1.53, 0.058, 0.142, 0.122, 11, 0.4)):
            for k in range(n):
                a = (k + off) * TAU / n
                if ring_z < 1.5 and abs(math.cos(a)) < 0.35 and math.sin(a) < 0:
                    continue
                c = V((math.cos(a) * rx, 0.02 + math.sin(a) * ry, ring_z))
                rk.tube(bm, [c, c + V((math.cos(a) * 0.05, math.sin(a) * 0.045, -0.03)), c + V((math.cos(a) * 0.09, math.sin(a) * 0.075, -0.085))], [(r, r * 0.8), (r * 0.85, r * 0.7), (0.005, 0.005)], ref=V((-math.sin(a), math.cos(a), 0)), seg=7)
    part("H_shoulders_fur", "Fur", fw, fur)
    one = rk.weights_by_distance(["clavicle_l", "upperarm_l"], top=2)
    part("H_shoulders_pauldron", "Steel", one, lambda bm: [rk.blob(bm, V((x, 0.055, z)), (w, d, 0.09), 16, 10, keep=lambda p, z=z: p.z > z - 0.02) for x, z, w, d in ((0.215, 1.49, 0.12, 0.135), (0.275, 1.455, 0.11, 0.126), (0.325, 1.42, 0.1, 0.118))])
    part("H_shoulders_pauldron_trim", "Trim", one, lambda bm: rk.tube(bm, [V((0.13, -0.07, 1.5)), V((0.15, -0.04, 1.585)), V((0.155, 0.055, 1.615)), V((0.15, 0.15, 1.585)), V((0.13, 0.18, 1.5))], [(0.022, 0.012)] * 5, ref=X, seg=6))
    part("H_shoulders_pauldron_strap", "Leather", hem_weights, lambda bm: rk.tube(bm, [V((0.14, -0.13, 1.45)), V((0.02, -0.18, 1.33)), V((-0.13, -0.155, 1.2)), V((-0.235, 0.018, 1.15)), V((-0.13, 0.19, 1.2)), V((0.02, 0.21, 1.33)), V((0.14, 0.165, 1.45))], [(0.02, 0.009)] * 7, ref=UP, seg=6))
    capew = rk.weights_by_distance(["spine_03", "spine_02", "spine_01", "pelvis"], top=2)
    def cape_shape(bm):
        rows = []
        for z, half, y, bulge in ((1.52, 0.13, 0.095, 0.03), (1.44, 0.235, 0.1, 0.09), (1.25, 0.27, 0.135, 0.09), (1.0, 0.3, 0.17, 0.085), (0.7, 0.335, 0.215, 0.08), (0.38, 0.37, 0.265, 0.075)):
            low = smooth01(1.45, 0.5, z)
            rows.append([(-half + 2 * half * k / 14, y + bulge * math.sin(math.pi * k / 14) + 0.02 * low * math.cos(k * math.pi / 14 * 7), z - 0.02 * low * (k % 2)) for k in range(15)])
        panel(bm, rows[::-1], 0.014)
    part("H_back_cape", "Accent", capew, cape_shape)
    part("H_back_cape_clasp", "Trim", fw, lambda bm: ([rk.blob(bm, V((s * 0.155, -0.095, 1.47)), (0.026, 0.02, 0.026), 9, 6) for s in (1, -1)],
        rk.tube(bm, [V((-0.155, -0.105, 1.465)), V((0, -0.178, 1.425)), V((0.155, -0.105, 1.465))], [(0.007, 0.007)] * 3, seg=6)))
    # Scarf: a thick loop and two long tails streaming behind.
    part("H_back_scarf", "Accent", fw, lambda bm: (hoop(bm, 1.525, 0.142, 0.13, 0.046, 0.036, 0.014), hoop(bm, 1.57, 0.12, 0.112, 0.034, 0.03, 0.01)))
    part("H_back_scarf_tails", "Accent", capew, lambda bm: [rk.tube(bm, [V((x0, 0.14, 1.53)), V((x0 + dx * 0.4, 0.2, 1.42)), V((x0 + dx * 0.7, 0.24 + b, 1.2)), V((x0 + dx, 0.28 + b, l + 0.14)), V((x0 + dx * 1.3, 0.34 + b, l))],
        [(0.03, 0.014), (0.05, 0.011), (0.058, 0.009), (0.06, 0.008), (0.052, 0.006)], ref=X, seg=8) for x0, dx, b, l in ((0.05, 0.05, 0.0, 0.82), (-0.03, -0.07, 0.02, 0.98))])
    # Pack: a rounded rucksack, a flap, a bedroll on top.
    part("H_back_pack", "Leather", back, lambda bm: (
        rk.tube(bm, [V((0, 0.235, 0.98)), V((0, 0.24, 1.02)), V((0, 0.245, 1.18)), V((0, 0.235, 1.34)), V((0, 0.215, 1.39))], [(0.13, 0.05), (0.165, 0.082), (0.172, 0.09), (0.155, 0.078), (0.11, 0.045)], ref=X, seg=14),
        [rk.blob(bm, V((s * 0.175, 0.235, 1.08)), (0.04, 0.06, 0.075), 10, 7) for s in (1, -1)],
        [rk.tube(bm, [V((s * 0.105, 0.17, 1.4)), V((s * 0.118, 0.06, 1.5)), V((s * 0.125, -0.1, 1.44)), V((s * 0.125, -0.158, 1.3)), V((s * 0.15, -0.115, 1.12)), V((s * 0.17, 0.1, 1.04))], [(0.022, 0.009)] * 6, ref=X, seg=6) for s in (1, -1)]))
    part("H_back_pack_flap", "Cloth", back, lambda bm: rk.tube(bm, [V((0, 0.236, 1.4)), V((0, 0.246, 1.35)), V((0, 0.25, 1.24))], [(0.118, 0.055), (0.165, 0.09), (0.176, 0.098)], ref=X, seg=14))
    part("H_back_pack_roll", "Accent", back, lambda bm: rk.tube(bm, [V((x, 0.235, 1.455)) for x in (-0.23, -0.215, 0.215, 0.23)], [(0.045, 0.045), (0.064, 0.064), (0.064, 0.064), (0.045, 0.045)], ref=UP, seg=12))
    part("H_back_pack_buckles", "Trim", back, lambda bm: ([rk.tube(bm, [V((x, 0.235, 1.455)), V((x + 0.02, 0.235, 1.455))], [(0.069, 0.069)] * 2, ref=UP, seg=12) for x in (-0.13, 0.11)], rk.blob(bm, V((0, 0.348, 1.25)), (0.022, 0.012, 0.026), 8, 5)))


def build_signature(arm):
    parts = []
    hw = rk.fixed("Head")

    def part(name, mat, weights, builder, sharp=38, **kw):
        o = rk.build_part(arm, name, mat, weights, builder, smooth=True, shade_var=kw.pop("shade_var", 0.0), **kw)
        o.data.set_sharp_from_angle(angle=math.radians(sharp))
        parts.append(o)

    def side_part(name, mat, weights, builder, **kw):
        for s, side in ((1, "l"), (-1, "r")):
            part(f"{name}_{side}", mat, weights(side), lambda bm, s=s: builder(bm, s), **kw)

    def head_shape(bm):
        rk.blob(bm, HC, HR, 32, 22)
        for v in bm.verts:
            v.co.x *= head_radius_x(v.co.z) / HR.x
    part("H_base_head", "Skin", hw, head_shape)
    part("H_base_neck", "Skin", rk.weights_by_distance(["spine_03", "neck_01", "Head"]), lambda bm: rk.tube(bm, [V((0, 0.012, 1.44)), V((0, 0.008, 1.52)), V((0, 0.0, 1.64))], [(0.075, 0.066), (0.055, 0.053), (0.052, 0.052)], seg=12))
    side_part("H_base_hand", "Skin", lambda side: rk.fixed(f"hand_{side}"), lambda bm, s: (
        rk.tube(bm, [V((s * x, 0.066, z)) for x, z in ((0.72, 1.441), (0.77, 1.441), (0.82, 1.438), (0.865, 1.43), (0.885, 1.426))], [(0.04, 0.036), (0.054, 0.036), (0.056, 0.036), (0.046, 0.032), (0.02, 0.016)], ref=V((0, 1, 0)), seg=12),
        rk.tube(bm, [V((s * 0.765, 0.03, 1.435)), V((s * 0.8, -0.002, 1.43)), V((s * 0.832, -0.008, 1.426))], [(0.022, 0.02), (0.019, 0.018), (0.008, 0.008)], ref=UP, seg=8)))
    for name, shape in (("round", None), ("elf", (0.075, 0.05, 0.075))):
        part(f"H_ears_{name}", "Skin", hw, lambda bm, shape=shape: (
            [rk.blob(bm, V((s * (HR.x - 0.004), 0.004, Z - 0.02)), (0.02, 0.032, 0.042), 10, 8) for s in (1, -1)] if shape is None else
            [rk.tube(bm, [V((s * (HR.x - 0.012), 0.0, Z - 0.03)), V((s * (HR.x + 0.03), 0.018, Z - 0.002)), V((s * (HR.x + shape[2]), shape[1], Z + shape[0]))], [(0.016, 0.034), (0.013, 0.028), (0.003, 0.004)], ref=X, seg=8) for s in (1, -1)]))

    decal = {"recalc": False, "outward": FRONT, "sharp": 180}
    both = lambda fn: (lambda bm: [fn(bm, s) for s in (1, -1)])
    for name in EYE_SHAPES:
        up, down = EYE_SHAPES[name][1:3]
        big = min(0.033, (up + down) * 0.5 * 1.02)
        cz = (up - down) * 0.35
        ir = 0.0235 if name != "bright" else 0.026
        part(f"H_eyes_{name}", "White", hw, both(lambda bm, s, n=name: eye_fill(bm, n, s)), **decal)
        part(f"H_eyes_{name}_iris", "Eyes", hw, both(lambda bm, s, n=name, r=ir, b=big, c=cz: eye_fill(bm, n, s, r, max(b, r * 1.15), c, DECAL + 0.003)), **decal)
        part(f"H_eyes_{name}_pupil", "Face", hw, both(lambda bm, s, n=name, r=ir, b=big, c=cz: eye_fill(bm, n, s, r * 0.55, max(b, r) * 0.6, c, DECAL + 0.005)), **decal)
        part(f"H_eyes_{name}_shine", "Shine", hw, both(lambda bm, s, n=name, c=cz, u=up: decal_ellipse(bm, s * EX + 0.009, EZ + c + min(0.013, u * 0.4), 0.0065, 0.0075, 10, DECAL + 0.0075)), **decal)
        part(f"H_eyes_{name}_lash", "Face", hw, both(lambda bm, s, n=name: lash(bm, n, s, 1.35 if n in ("bright", "sleepy") else 1.0)), **decal)
    part("H_eyes_joyful", "Face", hw, both(closed_eye), **decal)
    for name, (pts, widths) in BROW_SHAPES.items():
        part(f"H_brows_{name}", "Hair", hw, both(lambda bm, s, pts=pts, widths=widths: ribbon(bm, [(s * x, BZ + z) for x, z in pts], widths, DECAL + 0.002)), **decal)
    part("H_mouth_calm", "Lip", hw, lambda bm: ribbon(bm, arc(0, MZ, 0.026, -0.002, 7), [0.003, 0.007, 0.008, 0.008, 0.008, 0.007, 0.003], DECAL), **decal)
    part("H_mouth_smile", "Lip", hw, lambda bm: ribbon(bm, arc(0, MZ + 0.006, 0.034, -0.013, 9), [0.003] + [0.008] * 7 + [0.003], DECAL), **decal)
    part("H_mouth_smirk", "Lip", hw, lambda bm: ribbon(bm, [(-0.026, MZ - 0.001), (-0.01, MZ - 0.004), (0.01, MZ - 0.002), (0.026, MZ + 0.006), (0.036, MZ + 0.015)], [0.003, 0.008, 0.008, 0.007, 0.003], DECAL), **decal)
    def grin(bm, k=1.0, out=DECAL):
        pts = [(-0.036 * k + 0.072 * k * i / 8, MZ + 0.008) for i in range(9)]
        top = [bm.verts.new(on_head(x, z, out)[0]) for x, z in pts]
        low = [bm.verts.new(on_head(x, z - 0.027 * k * (1 - (x / (0.036 * k)) ** 2) - 0.0005, out)[0]) for x, z in pts]
        for i in range(8):
            bm.faces.new((top[i], top[i + 1], low[i + 1], low[i]))
    part("H_mouth_grin", "Lip", hw, grin, **decal)
    part("H_mouth_grin_teeth", "White", hw, lambda bm: ribbon(bm, [(-0.027 + 0.054 * i / 6, MZ + 0.003) for i in range(7)], [0.004, 0.0085, 0.009, 0.009, 0.009, 0.0085, 0.004], DECAL + 0.003), **decal)
    for name, args in {"small": (0.016, 0.013, 0.014), "straight": (0.022, 0.016, 0.022), "broad": (0.018, 0.026, 0.02)}.items():
        part(f"H_nose_{name}", "Skin", hw, lambda bm, a=args: nose(bm, *a), sharp=80)
    part("H_marks_blush", "Blush", hw, both(lambda bm, s: decal_ellipse(bm, s * 0.096, Z - 0.056, 0.024, 0.014, 12)), **decal)
    part("H_marks_freckles", "Marks", hw, both(lambda bm, s: [decal_ellipse(bm, s * x, Z + z, 0.0045, 0.0045, 6) for x, z in ((0.05, -0.058), (0.066, -0.066), (0.082, -0.056), (0.074, -0.05), (0.096, -0.063), (0.036, -0.05))]), **decal)
    part("H_marks_scar", "Marks", hw, lambda bm: (ribbon(bm, [(0.082, Z + 0.075), (0.076, Z + 0.04)], [0.003, 0.007], DECAL + 0.004), ribbon(bm, [(0.07, Z - 0.05), (0.064, Z - 0.07), (0.056, Z - 0.09)], [0.007, 0.008, 0.002], DECAL)), **decal)
    part("H_marks_warpaint", "Marks", hw, both(lambda bm, s: (ribbon(bm, [(s * 0.045, Z - 0.055), (s * 0.08, Z - 0.05), (s * 0.115, Z - 0.036)], [0.01, 0.013, 0.004], DECAL), ribbon(bm, [(s * 0.05, Z - 0.074), (s * 0.08, Z - 0.07), (s * 0.108, Z - 0.058)], [0.008, 0.01, 0.003], DECAL))), **decal)

    # --- hair: the full style, and the cut that fits under a hat
    for name, fn in HAIR.items():
        part(f"H_hair_{name}", "Hair", hair_weights, fn, sharp=50, shade_var=0.05)
        part(f"H_hair_{name}_hat", "Hair", hair_weights, lambda bm, fn=fn: (fn(bm), delete_faces(bm, lambda c: c.z > Z + 0.075 or (c.z > Z + 0.05 and (c - HC).length > HR.x + 0.035))), sharp=50, shade_var=0.05)
        part(f"H_hair_{name}_in", "Hair", hw, lambda bm, fn=fn: (fn(bm), delete_faces(bm, lambda c:       # inside a hood or helm: the fringe only
            c.z > Z + 0.15 or c.z < Z - 0.12 or abs(math.degrees(math.atan2(c.x, -(c.y - HC.y)))) > 74 or math.sqrt((c.x / (HR.x + 0.036)) ** 2 + ((c.y - HC.y) / (HR.y + 0.042)) ** 2 + ((c.z - Z) / (HR.z + 0.036)) ** 2) > 1)), sharp=50, shade_var=0.05)
    away = {"recalc": False, "outward": lambda c: c - HC}
    part("H_beard_stubble", "Stubble", hw, lambda bm: beard_shell(bm, 0.0025, -0.05), **away)
    part("H_beard_short", "Hair", hw, lambda bm: (beard_shell(bm, 0.013), moustache(bm)), **away)
    part("H_beard_full", "Hair", hw, full_beard, **away)
    part("H_beard_moustache", "Hair", hw, moustache)

    build_clothes(part, side_part)
    build_legs(part, side_part)
    build_extras(part, side_part)
    return parts


def signature_group(o):
    if o.name.startswith("H_base_"):
        return "H_base_" + o.data.materials[0].name
    if o.name[-2:] in ("_l", "_r"):
        return o.name[:-2]                 # both sides in one mesh
    return None


arm = rk.load_rig(RIG)
rk.make_materials(COLORS)
parts = rk.join_groups(build_signature(arm), signature_group)
print("SIGNATURE parts", len(parts), "tris", rk.tri_count(parts))
rk.export(arm, parts, OUT)
