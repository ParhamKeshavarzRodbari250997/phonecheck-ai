STEPS_QUICK_CHECK = [
    {
        "key": "cf1",
        "num": 1,
        "title": "Front Screen",
        "guide": "flat_front",
        "instruction": "Place the phone face-up on a flat surface.",
        "detail": "Camera directly above, entire screen visible.",
    },
    {
        "key": "cb1",
        "num": 2,
        "title": "Back Glass",
        "guide": "flat_back",
        "instruction": "Flip the phone over, back facing up.",
        "detail": "Camera directly above, entire back visible.",
    },
]

STEPS_STANDARD = [
    *STEPS_QUICK_CHECK[:2],
    {
        "key": "cel",
        "num": 3,
        "title": "Left Edge",
        "guide": "edge_left",
        "instruction": "Photograph the left side edge.",
        "detail": "Show the full left edge.",
    },
    {
        "key": "cer",
        "num": 4,
        "title": "Right Edge",
        "guide": "edge_right",
        "instruction": "Photograph the right side edge.",
        "detail": "Include the power button area.",
    },
    {
        "key": "cet",
        "num": 5,
        "title": "Top Edge",
        "guide": "edge_top",
        "instruction": "Photograph the top edge.",
        "detail": "Show the full top edge.",
    },
    {
        "key": "ceb",
        "num": 6,
        "title": "Bottom Edge",
        "guide": "edge_bottom",
        "instruction": "Photograph the bottom edge.",
        "detail": "Include the charging port area.",
    },
]

STEPS_ACCURATE = [
    {
        "key": "cf1",
        "num": 1,
        "title": "Front — Flat",
        "guide": "flat_front",
        "instruction": "Place the phone face-up on a flat surface.",
        "detail": "Camera directly above the screen.",
    },
    {
        "key": "cf2",
        "num": 2,
        "title": "Front — 45°",
        "guide": "tilt45_front",
        "instruction": "Tilt the phone ~45° toward you.",
        "detail": "Catches glare on hairline cracks.",
    },
    {
        "key": "cb1",
        "num": 3,
        "title": "Back — Flat",
        "guide": "flat_back",
        "instruction": "Place the phone back-up on a flat surface.",
        "detail": "Entire back panel visible.",
    },
    {
        "key": "cb2",
        "num": 4,
        "title": "Back — 45°",
        "guide": "tilt45_back",
        "instruction": "Tilt ~45° to catch back glass cracks.",
        "detail": "Especially near corners.",
    },
    *STEPS_STANDARD[2:],
]

SCAN_MODES = {
    "quick_check": {"name": "Quick", "photos": 2, "steps": STEPS_QUICK_CHECK},
    "standard": {"name": "Standard", "photos": 6, "steps": STEPS_STANDARD},
    "accurate": {"name": "Accurate", "photos": 8, "steps": STEPS_ACCURATE},
}


def steps_for_mode(mode: str) -> list:
    return SCAN_MODES.get(mode, SCAN_MODES["standard"])["steps"]
