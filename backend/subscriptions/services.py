from django.conf import settings

from scans.models import Scan

from .models import Subscription


def completed_scans_count(user) -> int:
    return Scan.objects.filter(user=user, status=Scan.Status.COMPLETE).count()


def free_scans_limit() -> int:
    return int(getattr(settings, "FREE_SCANS_LIMIT", 3))


def user_can_mutate_scans(user) -> bool:
    """Whether the user may create scans, upload photos, validate frames, or analyze."""
    sub = getattr(user, "subscription", None)
    if sub is None:
        return True
    if not sub.is_active:
        return False
    if sub.plan == Subscription.Plan.UNLIMITED:
        return True
    if sub.plan == Subscription.Plan.MONTHLY:
        return sub.has_access
    return completed_scans_count(user) < free_scans_limit()


def subscription_api_dict(user) -> dict:
    sub = getattr(user, "subscription", None)
    limit = free_scans_limit()
    used = completed_scans_count(user)
    can_scan = user_can_mutate_scans(user)

    if sub is None:
        return {
            "plan": "unlimited",
            "plan_label": "Unlimited",
            "is_active": True,
            "has_access": True,
            "free_scans_limit": limit,
            "completed_scans": used,
            "free_scans_remaining": None,
            "subscription_expires_at": None,
            "can_start_new_scan": can_scan,
        }

    remaining = None
    if sub.plan == Subscription.Plan.FREE:
        remaining = max(0, limit - used)

    return {
        "plan": sub.plan,
        "plan_label": sub.get_plan_display(),
        "is_active": sub.is_active,
        "has_access": sub.has_access,
        "free_scans_limit": limit,
        "completed_scans": used,
        "free_scans_remaining": remaining,
        "subscription_expires_at": sub.expires_at.isoformat()
        if sub.expires_at
        else None,
        "can_start_new_scan": can_scan,
    }
