#!/usr/bin/python3
"""Draws the page that Settings > Printers prints as a test:  test-page.py <out.pdf>   (needs python3-cairo or pycairo)"""
import cairo, math, sys
W, H = 612, 792; s = cairo.PDFSurface(sys.argv[1], W, H); c = cairo.Context(s)
def text(x, y, t, px, bold=False, g=.12): c.select_font_face("Inter", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD if bold else cairo.FONT_WEIGHT_NORMAL); c.set_font_size(px); c.set_source_rgb(g, g, g); c.move_to(x, y); c.show_text(t)
g = cairo.LinearGradient(54, 54, 134, 134); g.add_color_stop_rgb(0, .25, .84, .78); g.add_color_stop_rgb(1, .27, .19, .76); c.set_source(g); r, x, y, z = 18, 54, 54, 76
c.new_sub_path(); c.arc(x + z - r, y + r, r, -math.pi / 2, 0); c.arc(x + z - r, y + z - r, r, 0, math.pi / 2); c.arc(x + r, y + z - r, r, math.pi / 2, math.pi); c.arc(x + r, y + r, r, math.pi, 1.5 * math.pi); c.close_path(); c.fill()
c.set_source_rgb(1, 1, 1); c.set_line_width(5); c.set_line_cap(cairo.LINE_CAP_ROUND); c.move_to(76, 110); c.line_to(76, 74); c.line_to(108, 110); c.line_to(108, 74); c.stroke()
for p in ((76, 74), (76, 110), (108, 74), (108, 110)): c.arc(*p, 6, 0, 7); c.fill()
text(150, 90, "It works", 30, True); text(150, 114, "This page was printed by Nexos.", 14, False, .35)
for i, (n, a, b) in enumerate((("Cyan", (0, .68, .94), 0), ("Magenta", (.93, 0, .55), 0), ("Yellow", (1, .95, 0), 0), ("Black", (0, 0, 0), 0), ("Red", (.93, .11, .14), 0), ("Green", (0, .65, .32), 0), ("Blue", (.18, .19, .57), 0))):
    x = 54 + i * 72.8; c.set_source_rgb(*a); c.rectangle(x, 170, 66, 66); c.fill(); text(x, 252, n, 10, False, .35)
g = cairo.LinearGradient(54, 0, 558, 0)
for i in range(7): h = i / 6 * 6; q = lambda n: max(0, min(1, abs((h + n) % 6 - 3) - 1)); g.add_color_stop_rgb(i / 6, q(0), q(4), q(2))
c.set_source(g); c.rectangle(54, 276, 504, 34); c.fill(); g = cairo.LinearGradient(54, 0, 558, 0); g.add_color_stop_rgb(0, 0, 0, 0); g.add_color_stop_rgb(1, 1, 1, 1); c.set_source(g); c.rectangle(54, 318, 504, 34); c.fill()
y = 392
for px in (6, 8, 10, 12, 16, 21): text(54, y, "The quick brown fox jumps over the lazy dog", px); y += px * 1.55 + 4
c.set_source_rgb(0, 0, 0)
for i in range(60): a = i / 60 * 2 * math.pi; c.set_line_width(.5); c.move_to(306 + 8 * math.cos(a), 660 + 8 * math.sin(a)); c.line_to(306 + 60 * math.cos(a), 660 + 60 * math.sin(a)); c.stroke()
for i, w in enumerate((.25, .5, 1, 2, 4)): c.set_line_width(w); c.move_to(54, 620 + i * 18); c.line_to(210, 620 + i * 18); c.stroke(); text(54, 0, "", 1)
c.set_line_width(1); c.rectangle(36, 36, W - 72, H - 72); c.stroke(); text(402, 712, "All four sides of the frame", 9, False, .35); text(402, 724, "should be on the paper.", 9, False, .35)
s.finish()
