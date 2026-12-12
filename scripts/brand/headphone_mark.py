"""Draws brand/audiosync-mark.svg: the AudioSync Exclusive mark.

The mark is a pair of headphones (a thick band and two ear cups) with three
sound bars between the cups, the middle one tallest. Headphones for the
"Turn Others Off When Connected" feature, the bars for the audio that plays
in step. Drawn in code from circles and rounded rectangles; no reference image.

Writes only absolute M/L/C/Z with plain numbers, which is what compose.py reads.
All shapes wind the same way, so where the band meets a cup they join under the
non-zero fill rule that the app and the SVGs use.

Usage: python3 -I scripts/brand/headphone_mark.py   (from the repository root),
then scripts/brand/build-brand.sh to regenerate every derived file.
"""

K = 0.5522847498  # cubic Bezier handle length for a quarter circle

# Geometry in a 1000-wide design space; the SVG is cropped to the shapes' bounds.
CX, CY = 500, 520          # center of the band's arcs
R_OUT, R_IN = 420, 326     # band outer and inner radius
CUP = (60, 470, 260, 860)  # left ear cup: x0, y0, x1, y1 (the right one mirrors it)
CUP_R = 78                 # ear cup corner radius
BAR_W = 72                 # sound bar width (ends are fully round)
BARS = [(392, 230), (500, 380), (608, 230)]  # (center x, height)
BAR_CY = 665               # sound bars' vertical center


def f(v):
    s = f'{v:.2f}'.rstrip('0').rstrip('.')
    return '0' if s == '-0' else s


def band():
    o, i = R_OUT, R_IN
    k_o, k_i = o * K, i * K
    return [
        ('M', CX - o, CY),
        ('C', CX - o, CY - k_o, CX - k_o, CY - o, CX, CY - o),
        ('C', CX + k_o, CY - o, CX + o, CY - k_o, CX + o, CY),
        ('L', CX + i, CY),
        ('C', CX + i, CY - k_i, CX + k_i, CY - i, CX, CY - i),
        ('C', CX - k_i, CY - i, CX - i, CY - k_i, CX - i, CY),
        ('Z',),
    ]


def rounded_rect(x0, y0, x1, y1, r):
    """Clockwise (in SVG's y-down space), the same way the band winds."""
    k = r * K
    return [
        ('M', x0 + r, y0),
        ('L', x1 - r, y0),
        ('C', x1 - r + k, y0, x1, y0 + r - k, x1, y0 + r),
        ('L', x1, y1 - r),
        ('C', x1, y1 - r + k, x1 - r + k, y1, x1 - r, y1),
        ('L', x0 + r, y1),
        ('C', x0 + r - k, y1, x0, y1 - r + k, x0, y1 - r),
        ('L', x0, y0 + r),
        ('C', x0, y0 + r - k, x0 + r - k, y0, x0 + r, y0),
        ('Z',),
    ]


def shapes():
    x0, y0, x1, y1 = CUP
    out = band()
    out += rounded_rect(x0, y0, x1, y1, CUP_R)
    out += rounded_rect(1000 - x1, y0, 1000 - x0, y1, CUP_R)
    for bx, bh in BARS:
        out += rounded_rect(bx - BAR_W / 2, BAR_CY - bh / 2, bx + BAR_W / 2, BAR_CY + bh / 2, BAR_W / 2)
    return out


def main():
    cmds = shapes()
    xs = [v for c in cmds for v in c[1::2]]
    ys = [v for c in cmds for v in c[2::2]]
    minx, miny = min(xs), min(ys)
    w, h = max(xs) - minx, max(ys) - miny
    parts = []
    for c in cmds:
        op, nums = c[0], c[1:]
        moved = [f(v - (minx if n % 2 == 0 else miny)) for n, v in enumerate(nums)]
        parts.append(' '.join([op] + moved))
    d = ' '.join(parts)
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {f(w)} {f(h)}">\n'
           f'  <title>SoloSync</title>\n'
           f'  <path fill="#1C9F91" d="{d}"/>\n'
           f'</svg>\n')
    with open('brand/audiosync-mark.svg', 'w') as out:
        out.write(svg)
    print(f'wrote brand/audiosync-mark.svg ({f(w)} x {f(h)})')


if __name__ == '__main__':
    main()
