"""Generate mosque_silence app icon — modern flat style."""
from PIL import Image, ImageDraw
import math, os

SIZE = 1024
BG = (13, 27, 42)        # #0D1B2A  dark navy
TEAL = (0, 191, 166)     # #00BFA6  teal accent
WHITE = (255, 255, 255)
TEAL_DIM = (0, 150, 130)

def make_icon(size=SIZE):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    # ── background circle ────────────────────────────────────────
    pad = size * 0.04
    draw.ellipse([pad, pad, size - pad, size - pad], fill=BG)

    cx = size / 2
    scale = size / 1024

    # ── mosque dome (large central) ───────────────────────────────
    dome_w = size * 0.52
    dome_h = size * 0.30
    dome_x = cx - dome_w / 2
    dome_y = size * 0.28
    # Filled dome arc (180° top half of ellipse)
    draw.pieslice(
        [dome_x, dome_y, dome_x + dome_w, dome_y + dome_h * 2],
        start=180, end=360,
        fill=TEAL,
    )

    # ── dome finial (small crescent + star style tip) ─────────────
    finial_cx = cx
    finial_base_y = dome_y
    # Vertical stem
    stem_w = size * 0.025
    stem_h = size * 0.10
    draw.rectangle(
        [finial_cx - stem_w / 2, finial_base_y - stem_h,
         finial_cx + stem_w / 2, finial_base_y],
        fill=TEAL,
    )
    # Small circle at top of finial
    ball_r = size * 0.030
    draw.ellipse(
        [finial_cx - ball_r, finial_base_y - stem_h - ball_r * 2,
         finial_cx + ball_r, finial_base_y - stem_h],
        fill=WHITE,
    )

    # ── mosque body (rectangle below dome) ────────────────────────
    body_w = size * 0.46
    body_h = size * 0.20
    body_x = cx - body_w / 2
    body_y = dome_y + dome_h - 2 * scale   # overlap dome base
    draw.rectangle(
        [body_x, body_y, body_x + body_w, body_y + body_h],
        fill=TEAL,
    )

    # ── arched doorway ────────────────────────────────────────────
    door_w = size * 0.13
    door_h = size * 0.16
    door_x = cx - door_w / 2
    door_y = body_y + body_h - door_h
    arch_h = door_w / 2   # semicircle arch
    # rectangle lower part
    draw.rectangle(
        [door_x, door_y + arch_h, door_x + door_w, body_y + body_h],
        fill=BG,
    )
    # semicircle arch top
    draw.pieslice(
        [door_x, door_y, door_x + door_w, door_y + arch_h * 2],
        start=180, end=360,
        fill=BG,
    )

    # ── two side minarets ─────────────────────────────────────────
    for side in (-1, 1):
        mx = cx + side * (body_w / 2 - size * 0.01)
        min_w = size * 0.065
        min_h = size * 0.30
        min_top_y = body_y - min_h + body_h
        # shaft
        draw.rectangle(
            [mx - min_w / 2, min_top_y, mx + min_w / 2, body_y + body_h],
            fill=TEAL_DIM,
        )
        # small pointed top
        tip_h = size * 0.06
        draw.polygon(
            [
                (mx - min_w / 2, min_top_y),
                (mx + min_w / 2, min_top_y),
                (mx, min_top_y - tip_h),
            ],
            fill=TEAL,
        )
        # balcony ring
        ring_h = size * 0.018
        ring_y = min_top_y + min_h * 0.40
        draw.rectangle(
            [mx - min_w / 2 - size * 0.01, ring_y,
             mx + min_w / 2 + size * 0.01, ring_y + ring_h],
            fill=WHITE,
        )

    # ── ground line ───────────────────────────────────────────────
    ground_y = body_y + body_h
    line_h = size * 0.012
    draw.rectangle(
        [body_x - size * 0.04, ground_y,
         body_x + body_w + size * 0.04, ground_y + line_h],
        fill=TEAL_DIM,
    )

    # ── subtle crescent moon top-right ────────────────────────────
    cr_cx = cx + size * 0.28
    cr_cy = size * 0.18
    cr_r = size * 0.055
    # outer circle
    draw.ellipse(
        [cr_cx - cr_r, cr_cy - cr_r, cr_cx + cr_r, cr_cy + cr_r],
        fill=WHITE,
    )
    # inner circle offset to create crescent
    off = cr_r * 0.40
    inner_r = cr_r * 0.82
    draw.ellipse(
        [cr_cx - inner_r + off, cr_cy - inner_r,
         cr_cx + inner_r + off, cr_cy + inner_r],
        fill=BG,
    )

    return img


# ── main ──────────────────────────────────────────────────────────
out_dir = os.path.dirname(os.path.abspath(__file__))

# Full icon (for legacy / iOS)
icon = make_icon(SIZE)
icon.save(os.path.join(out_dir, "app_icon.png"))
print("Saved app_icon.png")

# Foreground layer (for adaptive icon — subject on transparent bg)
fg = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
draw_fg = ImageDraw.Draw(fg)

# Re-draw only the mosque artwork on transparent bg
# (same geometry, same colours — background circle omitted)
cx = SIZE / 2
scale = SIZE / 1024

dome_w = SIZE * 0.52
dome_h = SIZE * 0.30
dome_x = cx - dome_w / 2
dome_y = SIZE * 0.28
draw_fg.pieslice([dome_x, dome_y, dome_x + dome_w, dome_y + dome_h * 2],
                 start=180, end=360, fill=TEAL)

finial_cx = cx
finial_base_y = dome_y
stem_w = SIZE * 0.025
stem_h = SIZE * 0.10
draw_fg.rectangle([finial_cx - stem_w/2, finial_base_y - stem_h,
                   finial_cx + stem_w/2, finial_base_y], fill=TEAL)
ball_r = SIZE * 0.030
draw_fg.ellipse([finial_cx - ball_r, finial_base_y - stem_h - ball_r*2,
                 finial_cx + ball_r, finial_base_y - stem_h], fill=WHITE)

body_w = SIZE * 0.46
body_h = SIZE * 0.20
body_x = cx - body_w / 2
body_y = dome_y + dome_h - 2
draw_fg.rectangle([body_x, body_y, body_x + body_w, body_y + body_h], fill=TEAL)

door_w = SIZE * 0.13
door_h = SIZE * 0.16
door_x = cx - door_w / 2
door_y = body_y + body_h - door_h
arch_h = door_w / 2
draw_fg.rectangle([door_x, door_y + arch_h, door_x + door_w, body_y + body_h], fill=(0,0,0,0))
draw_fg.pieslice([door_x, door_y, door_x + door_w, door_y + arch_h*2],
                 start=180, end=360, fill=(0, 0, 0, 0))

for side in (-1, 1):
    mx = cx + side * (body_w/2 - SIZE * 0.01)
    min_w = SIZE * 0.065
    min_h = SIZE * 0.30
    min_top_y = body_y - min_h + body_h
    draw_fg.rectangle([mx - min_w/2, min_top_y, mx + min_w/2, body_y + body_h], fill=TEAL_DIM)
    tip_h = SIZE * 0.06
    draw_fg.polygon([(mx - min_w/2, min_top_y), (mx + min_w/2, min_top_y),
                     (mx, min_top_y - tip_h)], fill=TEAL)
    ring_h = SIZE * 0.018
    ring_y = min_top_y + min_h * 0.40
    draw_fg.rectangle([mx - min_w/2 - SIZE*0.01, ring_y,
                       mx + min_w/2 + SIZE*0.01, ring_y + ring_h], fill=WHITE)

ground_y = body_y + body_h
draw_fg.rectangle([body_x - SIZE*0.04, ground_y,
                   body_x + body_w + SIZE*0.04, ground_y + SIZE*0.012], fill=TEAL_DIM)

cr_cx = cx + SIZE * 0.28
cr_cy = SIZE * 0.18
cr_r = SIZE * 0.055
draw_fg.ellipse([cr_cx - cr_r, cr_cy - cr_r, cr_cx + cr_r, cr_cy + cr_r], fill=WHITE)
off = cr_r * 0.40
inner_r = cr_r * 0.82
draw_fg.ellipse([cr_cx - inner_r + off, cr_cy - inner_r,
                 cr_cx + inner_r + off, cr_cy + inner_r], fill=(0, 0, 0, 0))

fg.save(os.path.join(out_dir, "app_icon_foreground.png"))
print("Saved app_icon_foreground.png")
