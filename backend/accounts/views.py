from django.db import transaction
from rest_framework import status
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView
from rest_framework_simplejwt.tokens import RefreshToken
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView

from scans.models import Scan

from .serializers import EmailTokenObtainPairSerializer, RegisterSerializer, UserSerializer


class RegisterView(APIView):
    authentication_classes = []
    permission_classes = [AllowAny]

    def post(self, request):
        ser = RegisterSerializer(data=request.data)
        ser.is_valid(raise_exception=True)
        user = ser.save()
        refresh = RefreshToken.for_user(user)
        return Response(
            {
                "user": UserSerializer(user).data,
                "tokens": {
                    "access": str(refresh.access_token),
                    "refresh": str(refresh),
                },
            },
            status=status.HTTP_201_CREATED,
        )


class LoginView(TokenObtainPairView):
    authentication_classes = []
    permission_classes = [AllowAny]
    serializer_class = EmailTokenObtainPairSerializer


class RefreshView(TokenRefreshView):
    authentication_classes = []
    permission_classes = [AllowAny]


class ProfileView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        user = request.user
        sub = getattr(user, "subscription", None)
        profile = getattr(user, "profile", None)
        return Response(
            {
                "user": UserSerializer(user).data,
                "display_name": profile.display_name if profile else "",
                "subscription": {
                    "plan": sub.plan if sub else "unlimited",
                    "plan_label": sub.get_plan_display() if sub else "Unlimited",
                    "is_active": sub.is_active if sub else True,
                    "has_access": sub.has_access if sub else True,
                },
            }
        )


class DeleteAccountView(APIView):
    """Permanently delete the authenticated user and associated scan data."""

    permission_classes = [IsAuthenticated]

    def delete(self, request):
        password = request.data.get("password", "")
        if not password:
            return Response(
                {"detail": "Password is required to delete your account."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        user = request.user
        if not user.check_password(password):
            return Response(
                {"detail": "Incorrect password."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        with transaction.atomic():
            scans = Scan.objects.filter(user=user).prefetch_related("photos")
            for scan in scans:
                for photo in scan.photos.all():
                    if photo.image:
                        photo.image.delete(save=False)
            user.delete()

        return Response(status=status.HTTP_204_NO_CONTENT)
