"""Draw an original coastal-city loading illustration for the ZORK boot theme."""
import math
import random
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

W, H = 1600, 900
SANS = "/usr/share/fonts/truetype/dejavu/DejaVuSans"
MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono"


def mix(a, b, t):
    return tuple(int(x + (y - x) * t) for x, y in zip(a, b))


def curve(a, b, c, n=18):
    return [((1-t)**2*a[0]+2*(1-t)*t*b[0]+t*t*c[0],
             (1-t)**2*a[1]+2*(1-t)*t*b[1]+t*t*c[1])
            for t in (i/n for i in range(n+1))]


def palm(d, x, y, height, rng):
    top = (x + height*.12, y-height)
    trunk = curve((x, y), (x-height*.05, y-height*.55), top)
    d.line(trunk, fill="#19152d", width=max(4, int(height*.044)), joint="curve")
    d.line(trunk, fill="#644064", width=max(1, int(height*.012)))
    for j in range(9):
        angle = -math.pi + j*math.pi/4.5
        length = height*rng.uniform(.28, .44)
        ex = top[0]+math.cos(angle)*length
        ey = top[1]+math.sin(angle)*length*.42+height*.075
        mid = ((top[0]+ex)/2, min(top[1], ey)-height*.095)
        frond = curve(top, mid, (ex, ey))
        d.line(frond, fill="#211731", width=max(2, int(height*.012)))
        for k in range(3, 17):
            px, py = frond[k]
            spread = height*.052*(1-k/21)
            d.line([(px-spread*.6, py+spread*1.5), (px, py),
                    (px+spread, py+spread*1.8)], fill="#241a36",
                   width=max(1, int(height*.008)))


def skyline(d, rng, baseline, count, low, high, palette, foreground=False):
    x = -30
    while x < W+30:
        width = rng.randint(24, 77) if foreground else rng.randint(20, 58)
        height = rng.randint(low, high)
        y = baseline-height
        color = rng.choice(palette)
        d.rectangle((x, y, x+width, baseline), fill=color, outline="#342040")
        d.polygon([(x+width, y), (x+width+8, y+5),
                   (x+width+8, baseline), (x+width, baseline)], fill="#302039")
        if rng.random() < .55:
            d.rectangle((x+width*.18, y-5, x+width*.78, y), fill=color)
            d.line((x+width*.5, y-5, x+width*.5, y-rng.randint(7, 20)),
                   fill="#463052", width=2)
        for wy in range(y+9, baseline-3, 9 if foreground else 8):
            for wx in range(x+5, x+width-3, 8):
                if rng.random() < .42:
                    light = rng.choice(("#eea078", "#ef738f", "#9e7099", "#ffce89"))
                    d.rectangle((wx, wy, wx+3, wy+2), fill=light)
        if foreground and rng.random() < .5:
            d.line((x+2, y+3, x+width-2, y+3),
                   fill=rng.choice(("#ff6489", "#47d5d0")), width=2)
        x += width+rng.randint(1, 9)


def hotel(d, x, bottom, width, height, title, rng):
    """An illuminated, stepped Art Deco facade in perspective."""
    top = bottom-height
    side = width*.23
    d.polygon([(x,top), (x+width,top), (x+width+side,top+14),
               (x+width+side,bottom), (x,bottom)], fill="#4d3155", outline="#30213f")
    d.polygon([(x+width,top), (x+width+side,top+14),
               (x+width+side,bottom), (x+width,bottom)], fill="#362541")
    d.rectangle((x,top,x+width,bottom), fill="#674268", outline="#38243f", width=2)
    d.rectangle((x+width*.19,top-15,x+width*.80,top), fill="#674268", outline="#38243f")
    d.rectangle((x+width*.33,top-27,x+width*.65,top-15), fill="#674268", outline="#38243f")
    for yy in range(int(top)+12, int(bottom)-7, 13):
        d.line((x+3,yy+8,x+width-3,yy+8), fill="#8d5a79", width=1)
        for xx in range(int(x)+8,int(x+width)-5,12):
            fill = rng.choice(("#f9b28e", "#da7395", "#4c3859", "#e993a0"))
            d.rectangle((xx,yy,xx+5,yy+6), fill=fill, outline="#47314f")
    for yy in (top+2, top+6, bottom-4):
        d.line((x+2,yy,x+width-2,yy), fill="#ff709b", width=2)
    d.line((x+width*.12,top-2,x+width*.87,top-2), fill="#64dacf", width=2)
    font = ImageFont.truetype(MONO+"-Bold.ttf", max(9, int(width*.075)))
    box = d.textbbox((0,0), title, font=font)
    d.text((x+(width-(box[2]-box[0]))/2,bottom-25), title, font=font, fill="#ffe0a4")


def car(d, x, y, size, color):
    # A low, rear-facing car with illuminated tail lamps.
    d.polygon([(x-size*.5,y), (x-size*.42,y-size*.20), (x-size*.24,y-size*.36),
               (x+size*.27,y-size*.36), (x+size*.47,y-size*.17),
               (x+size*.52,y), (x+size*.39,y+size*.09), (x-size*.4,y+size*.09)],
              fill=color, outline="#211a32", width=2)
    d.polygon([(x-size*.27,y-size*.19), (x-size*.17,y-size*.31),
               (x+size*.20,y-size*.31), (x+size*.31,y-size*.19)], fill="#44334e")
    d.line((x-size*.42,y-size*.08,x-size*.12,y-size*.08), fill="#ff6d93", width=3)
    d.line((x+size*.13,y-size*.08,x+size*.43,y-size*.08), fill="#ff6d93", width=3)


def render_loading(out):
    rng = random.Random(26010)
    # Warm horizon, cool upper sky, with a broad atmospheric glow.
    small = Image.new("RGB", (800, 450))
    pix = small.load()
    for y in range(450):
        t = y/450
        if t < .53:
            base = mix((35, 24, 76), (255, 135, 113), t/.53)
        else:
            base = mix((255, 135, 113), (89, 51, 106), min(1, (t-.53)/.47))
        for x in range(800):
            glow = max(0, 1-math.hypot((x-526)/1.3, y-138)/170)**2
            pix[x, y] = mix(base, (255, 199, 128), glow*.72)
    im = small.resize((W, H), Image.Resampling.BICUBIC)
    d = ImageDraw.Draw(im)
    # Sun, wisps of cloud and distant hills.
    d.ellipse((920, 130, 1190, 400), fill="#ffca88")
    for y in range(299, 398, 9):
        dx = math.sqrt(max(0, 135**2-(y-265)**2))
        d.line((1055-dx, y, 1055+dx, y), fill="#f7a278", width=2)
    for _ in range(95):
        x = rng.randrange(-80, W)
        y = rng.randrange(45, 385)
        length = rng.randrange(18, 145)
        color = rng.choice(("#a55383", "#d96c88", "#f4938b", "#7f477e"))
        d.line(curve((x,y), (x+length*.5,y-rng.randrange(2,9)), (x+length,y)),
               fill=color, width=rng.choice((1, 1, 2)))
    hills = [(x, 423+15*math.sin(x*.018)+9*math.sin(x*.039)) for x in range(-10, W+20, 10)]
    d.polygon(hills+[(W,H),(0,H)], fill="#89517d")
    skyline(d, rng, 494, 65, 32, 125, ("#754c76", "#80547e", "#695073"))
    # Water and thin horizontal sunset reflections.
    d.rectangle((0, 489, W, H), fill="#594069")
    for _ in range(1350):
        y = rng.randrange(491, 770)
        x = rng.randrange(W)
        color = rng.choice(("#a35d80", "#7f4b73", "#e48388", "#be6a84"))
        d.line((x, y, x+rng.randrange(2, 35), y), fill=color, width=1)
    skyline(d, rng, 538, 55, 27, 120, ("#483456", "#503658", "#583b60"), True)
    hotel(d, 285, 551, 132, 174, "PALM", rng)
    hotel(d, 1180, 551, 116, 151, "DUSK", rng)
    # Boulevard converges into the skyline. The angled markings give depth.
    vp = (810, 530)
    d.polygon([vp, (1600, 610), (1600, 900), (0, 900), (0, 679)], fill="#362c4a")
    d.polygon([vp, (1600, 671), (1600, 699)], fill="#94617b")
    d.polygon([vp, (0, 688), (0, 701)], fill="#ba7185")
    for x in (-480, -80, 340, 790, 1230, 1700, 2110):
        d.line((vp, (x, 900)), fill="#5a405c", width=2)
    for endx in (360, 760, 1150):
        for j in range(8):
            t1 = .12 + j*.105
            t2 = min(.99, t1+.049)
            p1 = (vp[0]+(endx-vp[0])*t1, vp[1]+370*t1)
            p2 = (vp[0]+(endx-vp[0])*t2, vp[1]+370*t2)
            d.line((p1, p2), fill="#e8a88b", width=max(1, int(5*t1)))
    car(d, 905, 650, 45, "#7d5278")
    car(d, 1080, 743, 100, "#685479")
    # Silhouettes frame the view.
    for x, y, h in ((80,670,410),(230,610,285),(365,576,190),
                    (1510,655,400),(1390,603,280),(1280,565,175)):
        palm(d, x, y, h, rng)
    # Fine ink and pigment flecks across the illustration.
    for _ in range(12000):
        x, y = rng.randrange(W), rng.randrange(H)
        pixel = im.getpixel((x,y))
        delta = rng.choice((-9, -5, 5, 9))
        d.point((x,y), fill=tuple(max(0,min(255,c+delta)) for c in pixel))
    # Dark foreground fade keeps the title and loading indicator legible.
    shade = Image.new("RGBA", (W,H))
    sd = ImageDraw.Draw(shade)
    for y in range(600,H):
        alpha = int(220*((y-600)/300)**1.25)
        sd.line((0,y,W,y), fill=(24,17,39,alpha))
    im = Image.alpha_composite(im.convert("RGBA"), shade)
    d = ImageDraw.Draw(im)
    bold = ImageFont.truetype(SANS+"-Bold.ttf", 100)
    mono = ImageFont.truetype(MONO+".ttf", 24)
    smallfont = ImageFont.truetype(MONO+".ttf", 18)
    d.text((76, 675), "ZORK", font=bold, fill="#241932", stroke_width=5, stroke_fill="#241932")
    d.text((72, 670), "ZORK", font=bold, fill="#fff1df")
    d.text((78, 795), "M A I N L I N E", font=mono, fill="#67e5d0")
    d.text((1190, 775), "CARREGANDO", font=smallfont, fill="#fff1df")
    d.rounded_rectangle((1190, 816, 1515, 822), radius=3, fill="#74516d")
    d.text((78, 45), "ZORK / 26.10", font=smallfont, fill="#ffe5d5")
    im.convert("RGB").save(Path(out)/"loading-scene.png", optimize=True)
    glint = Image.new("RGBA", (72, 8))
    gd = ImageDraw.Draw(glint)
    for x in range(72):
        alpha = int(255*(1-abs(x-35.5)/36)**.65)
        gd.line((x,1,x,6), fill=(103,229,208,alpha))
    glint.save(Path(out)/"loading-glint.png")
    panel = Image.new("RGBA", (600, 140))
    ImageDraw.Draw(panel).rounded_rectangle((1, 1, 598, 138), radius=14,
                                            fill="#241932", outline="#67e5d0", width=2)
    panel.save(Path(out)/"prompt-panel.png")
