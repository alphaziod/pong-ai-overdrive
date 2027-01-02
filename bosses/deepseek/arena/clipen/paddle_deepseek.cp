artboard("deepseek_paddle", w=96, h=320, bg="none")

// Dorsal & ventral hydro-fins extending to the right (rear of paddle)
fin_top = polyline([(68, 22), (92, 6), (86, 56), (68, 72)], closed=true) | fill(linear((68, 22), (92, 6), "#1c4a80", "#38e8ff")) | stroke("#071526", width=2.5)
fin_bot = polyline([(68, 298), (92, 314), (86, 264), (68, 248)], closed=true) | fill(linear((68, 298), (92, 314), "#1c4a80", "#38e8ff")) | stroke("#071526", width=2.5)
fin_mid = polyline([(72, 128), (93, 160), (72, 192)], closed=true) | fill(linear((72, 128), (93, 160), "#10325c", "#50e8ff")) | stroke("#071526", width=2.5)

// Armored bathyscaphe pressure hull
hull_outer = rect(58, 296, r=22, at=(18, 12)) | fill("#051124") | stroke("#4ee8ff", width=3)
hull_body = rect(48, 282, r=18, at=(23, 19)) | fill(linear((23, 19), (71, 19), "#27669c", "#0a1e3d")) | stroke("#153a66", width=2)

// Luminous hydro-edge on left strike face
front_rail = rect(9, 244, r=4, at=(20, 38)) | fill(linear((20, 38), (29, 38), "#e6ffff", "#2ad8ff"))

// Central abyssal angler-eye / pressure reactor lens
lens_ring = circle(r=19, at=(48, 160)) | fill("#041226") | stroke("#55f0ff", width=3)
lens_core = circle(r=12, at=(48, 160)) | fill(radial((45, 156), 14, "#ffffff", "#00b8ff"))
lens_pupil = ellipse(rx=4, ry=8, at=(46, 160)) | fill("#03152e")

// Bioluminescent sonar nodes along spine (top & bottom)
nodes_top = circle(r=5.2, at=[(48, 56), (48, 84), (48, 112)]) | fill(radial((47, 55), 6, "#e8ffff", "#1ed6ff")) | stroke("#082240", width=2)
nodes_bot = circle(r=5.2, at=[(48, 208), (48, 236), (48, 264)]) | fill(radial((47, 207), 6, "#e8ffff", "#1ed6ff")) | stroke("#082240", width=2)

// Brass pressure bolts & hull ribs
bolts = circle(r=2.8, at=[(34, 34), (62, 34), (34, 286), (62, 286), (62, 128), (62, 192)]) | fill("#9ad8ff") | stroke("#071526", width=1.5)
