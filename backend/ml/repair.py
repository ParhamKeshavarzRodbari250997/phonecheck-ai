from .repair_costs import REPAIR_COSTS


def get_brands():
    return sorted(REPAIR_COSTS.keys())


def get_models(brand: str):
    return sorted(REPAIR_COSTS.get(brand, {}).keys())


def get_repair_estimate(brand: str, model: str, dtype: str):
    if brand in REPAIR_COSTS and model in REPAIR_COSTS[brand]:
        return REPAIR_COSTS[brand][model].get(dtype, (None, None))
    return (None, None)


def get_edge_repair_estimate(brand: str, phone_model: str):
    sc = get_repair_estimate(brand, phone_model, "screen")
    if sc[0]:
        return (max(20, int(sc[0] * 0.12)), max(50, int(sc[1] * 0.20)))
    return (20, 60)
