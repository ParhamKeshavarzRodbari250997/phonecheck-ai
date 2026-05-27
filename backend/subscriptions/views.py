from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from subscriptions.models import Subscription
from subscriptions.services import subscription_api_dict

from .google_play import fetch_subscription_expiry_utc


class GoogleSubscriptionSyncView(APIView):
    """
    Client sends Android purchase_token (from Billing / in_app_purchase); server verifies
    with Google Play and grants Monthly access until Google's reported expiry time.
    """

    permission_classes = [IsAuthenticated]

    def post(self, request):
        raw = request.data.get("purchase_token") or ""
        purchase_token = str(raw).strip()
        if len(purchase_token) < 8:
            return Response({"detail": "purchase_token is required."}, status=status.HTTP_400_BAD_REQUEST)

        try:
            expires_at = fetch_subscription_expiry_utc(purchase_token)
        except ValueError as e:
            return Response({"detail": str(e)}, status=status.HTTP_400_BAD_REQUEST)
        except RuntimeError as e:
            return Response({"detail": str(e)}, status=status.HTTP_503_SERVICE_UNAVAILABLE)

        sub = getattr(request.user, "subscription", None)
        if sub is None:
            sub = Subscription.objects.create(user=request.user)

        sub.plan = Subscription.Plan.MONTHLY
        sub.expires_at = expires_at
        sub.is_active = True
        sub.save(update_fields=["plan", "expires_at", "is_active", "updated_at"])

        return Response({"subscription": subscription_api_dict(request.user)})
