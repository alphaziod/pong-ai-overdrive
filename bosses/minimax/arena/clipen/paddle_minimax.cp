artboard("minimax_paddle", w=96, h=320, bg="none")

// Outer dark armor chassis
chassis = rect(58, 304, r=10, at=(28, 8)) | fill("#12090f") | stroke("#050307", width=4)
armor = rect(48, 290, r=7, at=(33, 15)) | fill(linear((33, 15), (81, 15), "#3b232d", "#1b1017")) | stroke("#6b3b49", width=2)

// Serrated hydraulic cleaver edge on left strike face (x = 12..34)
blade_bar = rect(18, 276, r=3, at=(18, 22)) | fill(linear((18, 22), (36, 22), "#f2f6ff", "#8a94a8")) | stroke("#140910", width=2)
tooth = poly(3, 11, rot=180, at=(17, 40)) | array_dir(0, 24, 11) | fill("#ffd6dc") | stroke("#16080f", width=2)
blood_edge = rect(5, 268, r=2, at=(19, 26)) | fill(linear((19, 26), (19, 294), "#ff1f44", "#8a041b")) | opacity(0.85)

// Central glowing crimson pressure core (vertical reactor tube)
core_slot = rect(18, 176, r=6, at=(46, 72)) | fill("#0b0408") | stroke("#ff425b", width=2)
core_glow = rect(10, 166, r=4, at=(50, 77)) | fill(linear((50, 77), (50, 243), "#ff6b6b", "#d90429"))
core_spec = rect(3, 156, r=1, at=(52, 82)) | fill("#fff0f3") | opacity(0.75)

// Hazard ribs across core
ribs = rect(18, 4, r=1, at=(46, 98)) | array_dir(0, 28, 5) | fill("#1b0b12")

// Heavy hydraulic end-caps (top & bottom pistons)
cap_top = rect(60, 34, r=6, at=(26, 12)) | fill(linear((26, 12), (86, 12), "#6e4652", "#26141d")) | stroke("#ff3b56", width=2)
cap_bot = rect(60, 34, r=6, at=(26, 274)) | fill(linear((26, 274), (86, 274), "#6e4652", "#26141d")) | stroke("#ff3b56", width=2)

// Industrial rivets & back exhaust vents
rivets_top = circle(r=3.2, at=[(36, 24), (74, 24), (36, 36), (74, 36)]) | fill("#c9ced8") | stroke("#12090f", width=1.5)
rivets_bot = circle(r=3.2, at=[(36, 284), (74, 284), (36, 296), (74, 296)]) | fill("#c9ced8") | stroke("#12090f", width=1.5)
vents = rect(10, 10, r=2, at=(74, 62)) | array_dir(0, 22, 9) | fill("#ff3551") | stroke("#180a12", width=2)
