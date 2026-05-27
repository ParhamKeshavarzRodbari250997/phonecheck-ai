import logging
from datetime import datetime, timezone as dt_timezone
from pathlib import Path

from django.conf import settings

logger = logging.getLogger(__name__)


def parse_rfc3339_utc(value: str) -> datetime:
    s = value
    if s.endswith("Z"):
        s = s[:-1] + "+00:00"
    parsed = datetime.fromisoformat(s)
    if parsed.tzinfo is None:
        parsed = parsed.replace(tzinfo=dt_timezone.utc)
    return parsed


def fetch_subscription_expiry_utc(purchase_token: str) -> datetime:
    """
    Validates a subscription purchase token with Google Play and returns UTC expiry.
    Raises ValueError / RuntimeError on invalid or inactive subscription.
    """
    path_raw = getattr(settings, "GOOGLE_PLAY_SERVICE_ACCOUNT_JSON", "") or ""
    package = getattr(settings, "GOOGLE_PLAY_PACKAGE_NAME", "") or ""
    path = path_raw.strip()
    pkg = package.strip()

    if not path or not pkg:
        raise RuntimeError(
            "Google Play verification is not configured. Set GOOGLE_PLAY_PACKAGE_NAME "
            "and GOOGLE_PLAY_SERVICE_ACCOUNT_JSON on the server."
        )

    sa_path = Path(path)
    if not sa_path.is_file():
        raise RuntimeError(f"Google service account JSON not found: {sa_path}")

    from google.oauth2 import service_account
    from googleapiclient.discovery import build
    from googleapiclient.errors import HttpError

    creds = service_account.Credentials.from_service_account_file(
        str(sa_path),
        scopes=["https://www.googleapis.com/auth/androidpublisher"],
    )
    service = build("androidpublisher", "v3", credentials=creds, cache_discovery=False)

    try:
        data = (
            service.purchases().subscriptionsv2().get(packageName=pkg, token=purchase_token).execute()
        )
    except HttpError as e:
        logger.warning("Google Play subscriptionsv2.get failed: %s", e)
        if e.status_code in (401, 403):
            raise RuntimeError(
                "Google Play rejected the server credentials (check service account and Play Console linkage)."
            ) from e
        if e.status_code == 404:
            raise ValueError("Invalid purchase token or subscription not found.") from e
        raise RuntimeError("Google Play Developer API error while validating purchase.") from e

    state = data.get("subscriptionState") or ""
    if state == "SUBSCRIPTION_STATE_EXPIRED":
        raise ValueError("This subscription has expired.")

    expiry: datetime | None = None
    for item in data.get("lineItems") or []:
        et = item.get("expiryTime")
        if et:
            candidate = parse_rfc3339_utc(et)
            expiry = candidate if expiry is None else max(expiry, candidate)

    if expiry is None:
        raise ValueError("Could not read subscription expiry from Google Play.")

    from django.utils import timezone as django_tz

    if expiry <= django_tz.now():
        raise ValueError("This subscription period has ended.")

    return expiry
