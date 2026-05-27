from django.conf import settings
from django.db import models


class Subscription(models.Model):
    class Plan(models.TextChoices):
        UNLIMITED = "unlimited", "Unlimited"
        FREE = "free", "Free"
        MONTHLY = "monthly", "Monthly"

    user = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="subscription",
    )
    plan = models.CharField(
        max_length=32,
        choices=Plan.choices,
        default=Plan.FREE,
    )
    is_active = models.BooleanField(default=True)
    expires_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return f"{self.user.email} — {self.plan}"

    @property
    def has_access(self) -> bool:
        if not self.is_active:
            return False
        if self.plan == self.Plan.UNLIMITED:
            return True
        if self.plan == self.Plan.FREE:
            return True
        if self.plan == self.Plan.MONTHLY:
            from django.utils import timezone

            if self.expires_at is None:
                return self.is_active
            return timezone.now() < self.expires_at
        return False
