"""The meadow village's square: market stalls in three cloths, a well and a lantern post. Sunreach's own
models (make_sunreach.py) in the mainland's colours: grey stone, slate, and berry, sky and honey cloth.
Exported to game/assets/props/.

Run: tools/blender/blender.exe --background --python tools-src/blender/make_square.py
"""
import os
import sys
import bpy

sys.path.append(os.path.dirname(__file__))
import rigkit as rk  # noqa: E402
import make_sunreach as sr  # noqa: E402

sr.OUT = os.path.join(sr.ROOT, "game", "assets", "props")
sr.STONE = [(0.62, 0.61, 0.57), (0.7, 0.68, 0.62), (0.76, 0.73, 0.66)]

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rk.make_materials({"Build": (1, 1, 1), "Glow": (1, 1, 1)}, roughness=0.9)
    for name, stripe, cloth in (("stall_berry", (0.78, 0.2, 0.22), (0.24, 0.42, 0.34)),
                                ("stall_sky", (0.25, 0.48, 0.74), (0.62, 0.24, 0.24)),
                                ("stall_honey", (0.95, 0.66, 0.2), (0.24, 0.36, 0.56))):
        sr.TERRA = stripe
        sr.TEAL = cloth
        sr.single(name, sr.market_stall)()
    sr.TERRA = (0.3, 0.4, 0.55)
    sr.single("village_well", sr.well)()
    sr.single("village_lantern", sr.lantern_post)()
