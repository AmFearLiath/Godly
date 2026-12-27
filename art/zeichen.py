"""Leuchtende Fellzeichnung als Textur: links Flanke und Schulter (Seitenansicht), rechts Stirn (Draufsicht).
R = Kern der Linie, G = weicher Hof. Eigene Zeichnung aus Kurven mit wechselnder Strichbreite.
Aufruf: python art/zeichen.py"""
import os, numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "tex"); N = 512; K = 3


def curve(p, n=26):
    p = np.array([p[0], *p, p[-1]], float); o = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, n, endpoint=False): a, b, c, d = p[i - 1:i + 3]; o.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(o)


def stroke(d, pts, w, at, peak=.35):
    """Strich, der dünn beginnt, bei `peak` am breitesten ist und spitz ausläuft."""
    c = curve(pts); u = np.linspace(0, 1, len(c)); r = w * np.where(u < peak, (u / peak) ** .6, np.maximum(1 - (u - peak) / (1 - peak), 0) ** .8)
    for (x, y), q in zip(c, r): X, Y = at(x, y); q *= N * K; d.ellipse((X - q, Y - q, X + q, Y + q), fill=255)


img = Image.new("L", (2 * N * K, N * K)); d = ImageDraw.Draw(img)
# Flanke: z von -1.5 bis 1.5 nach rechts, y von 2.4 oben bis 0.2 unten
side = lambda z, y: ((z + 1.5) / 3 * N * K, (2.4 - y) / 2.2 * N * K)
stroke(d, [(-.30, 1.60), (-.44, 1.74), (-.66, 1.76), (-.80, 1.60), (-.74, 1.40), (-.54, 1.32), (-.36, 1.38), (-.16, 1.30), (.02, 1.16), (.12, 1.00)], .0145, side, .30)
stroke(d, [(-.74, 1.42), (-.86, 1.22), (-.74, 1.06), (-.80, .90), (-.68, .72), (-.70, .58)], .0120, side, .25)
stroke(d, [(-.56, 1.32), (-.50, 1.16), (-.58, 1.02), (-.48, .88)], .0085, side, .2)
stroke(d, [(-.30, 1.38), (-.14, 1.52), (.10, 1.54), (.30, 1.66), (.52, 1.62), (.70, 1.72)], .0110, side, .3)
stroke(d, [(.02, 1.17), (.22, 1.22), (.38, 1.14), (.56, 1.20)], .0080, side, .3)
stroke(d, [(-.98, 1.98), (-.80, 2.06), (-.58, 2.00), (-.42, 2.08), (-.20, 1.98)], .0095, side, .35)
stroke(d, [(.86, 1.56), (1.02, 1.44), (1.00, 1.26), (1.14, 1.10), (1.08, .94)], .0105, side, .3)
# Stirn: x von -0.4 bis 0.4, z von -2.0 (unten) bis -1.0 (oben); zwei Flammenzungen
face = lambda x, z: (N * K + (x + .4) / .8 * N * K, (-1.0 - z) / 1.0 * N * K)
stroke(d, [(.015, -1.94), (-.055, -1.82), (-.020, -1.70), (-.085, -1.58), (-.050, -1.44), (-.100, -1.28)], .0300, face, .40)
stroke(d, [(.030, -1.90), (.075, -1.76), (.030, -1.64), (.095, -1.50), (.070, -1.38)], .0240, face, .40)
stroke(d, [(.000, -1.72), (.020, -1.60), (-.010, -1.50), (.030, -1.36), (.010, -1.22)], .0130, face, .3)
stroke(d, [(-.110, -1.74), (-.165, -1.62), (-.150, -1.50), (-.210, -1.38)], .0120, face, .3); stroke(d, [(.130, -1.72), (.180, -1.60), (.160, -1.48), (.220, -1.36)], .0120, face, .3)
small = img.resize((2 * N, N), Image.LANCZOS); a = np.asarray(small, float) / 255; soft = sum(np.asarray(small.filter(ImageFilter.GaussianBlur(s)), float) / 255 * g for s, g in ((5, .9), (14, 1.1), (30, .9)))
Image.fromarray((np.clip(np.stack([a, soft, 0 * a], -1), 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/mark.webp", quality=95, method=6); print("mark.webp", os.path.getsize(f"{OUT}/mark.webp") // 1024, "kB")
