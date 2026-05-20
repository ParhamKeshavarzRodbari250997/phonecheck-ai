from .constants import CLASS_CONFIG, GRADE_ORDER
from .repair import get_edge_repair_estimate, get_repair_estimate


def build_overall_verdict(front_v, back_v, edge_results, brand: str, phone_model: str) -> dict:
    f_cls, b_cls = front_v[0], back_v[0]
    used_edges = [n for n, c, *_ in edge_results if c == "used"]
    edge_override = len(used_edges) >= 2
    base = f_cls if GRADE_ORDER[f_cls] <= GRADE_ORDER[b_cls] else b_cls
    overall = "used" if edge_override and GRADE_ORDER[base] > GRADE_ORDER["used"] else base
    cfg = CLASS_CONFIG[overall]

    total_low, total_high, repairs = 0, 0, []
    if f_cls == "damaged" and phone_model:
        sl, sh = get_repair_estimate(brand, phone_model, "screen")
        if sl:
            total_low += sl
            total_high += sh
            repairs.append({"label": "Screen", "low": sl, "high": sh})
    if b_cls == "damaged" and phone_model:
        bl, bh = get_repair_estimate(brand, phone_model, "back")
        if bl:
            total_low += bl
            total_high += bh
            repairs.append({"label": "Back glass", "low": bl, "high": bh})
    if used_edges and phone_model:
        el, eh = get_edge_repair_estimate(brand, phone_model)
        if el:
            total_low += el
            total_high += eh
            repairs.append({"label": "Frame / edges", "low": el, "high": eh})

    if overall == "mint":
        verdict = "Your phone is in excellent condition. No damage anywhere."
        action = "Sell at full price."
    elif overall == "used":
        verdict = "Your phone works but has cosmetic wear."
        action = "Price it 15–20% below mint."
    else:
        if f_cls == "damaged" and b_cls == "damaged":
            verdict = "Both the screen and back are damaged."
        elif f_cls == "damaged":
            verdict = "The screen is cracked."
        else:
            verdict = "The back glass is cracked."
        action = "Repair before selling."
        if total_low:
            action += f" Estimated €{total_low}–€{total_high}."

    if edge_override:
        verdict += f" ({len(used_edges)} worn edges detected.)"

    return {
        "grade": overall,
        "label": cfg["label"],
        "tag": cfg["tag"],
        "description": cfg["desc"],
        "color": cfg["color"],
        "verdict_text": verdict,
        "action": action,
        "front_grade": f_cls,
        "back_grade": b_cls,
        "used_edges": used_edges,
        "edge_override": edge_override,
        "repair_total_low": total_low or None,
        "repair_total_high": total_high or None,
        "repairs": repairs,
    }
