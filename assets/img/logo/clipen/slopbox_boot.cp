artboard("slopbox_boot", w=544, h=220, bg="none")
// Radiant geometric arcade-console emblem centered above wordmark (zero Sony IP!)
ring_outer = poly(6, 46, rot=30, at=(272, 66)) | fill(radial((272, 66), 46, "#162958", "#070c22")) | stroke("#35e0ff", width=3.5)
ring_inner = poly(6, 36, rot=30, at=(272, 66)) | no_fill() | stroke("#ff3fa4", width=1.8) | opacity(0.85)
// Twin stylized neon paddles + radiant Pong core inside the hexagon emblem
pad_l = rect(7, 36, r=3, at=(247, 48)) | fill(linear((247, 48), (247, 84), "#8ffbff", "#3dffb0")) | no_stroke()
pad_r = rect(7, 36, r=3, at=(290, 48)) | fill(linear((290, 48), (290, 84), "#ff7ec4", "#ff2684")) | no_stroke()
orb_glow = circle(r=14, at=(272, 66)) | fill(radial((272, 66), 14, "#b8ffff", "#2266ff")) | no_stroke() | opacity(0.55)
orb = circle(r=6.5, at=(272, 66)) | fill("#ffffff") | stroke("#35e0ff", width=2)

// Crisp console wordmark SLOPBOX
t_sh = text("SLOPBOX", size=44, at=(274, 162), align="center", tracking=14) | no_fill() | stroke("#070c22", width=8.5, cap="round", join="round")
t_main = text("SLOPBOX", size=44, at=(272, 160), align="center", tracking=14) | no_fill() | stroke("#eafcff", width=5.6, cap="round", join="round")
t_hi = text("SLOPBOX", size=44, at=(272, 159), align="center", tracking=14) | no_fill() | stroke("#7cf6ff", width=2.0, cap="round", join="round") | opacity(0.75)

// Clean luminous console horizon accent under SLOPBOX
bar_l = line((88, 178), (272, 178)) | stroke("#35e0ff", width=2.2) | opacity(0.85)
bar_r = line((272, 178), (456, 178)) | stroke("#ff3fa4", width=2.2) | opacity(0.85)
sub = text("VIBE-CODED ENTERTAINMENT SYSTEM", size=14, at=(272, 202), align="center", tracking=4) | no_fill() | stroke("#8ea8d4", width=1.8, cap="round", join="round")
