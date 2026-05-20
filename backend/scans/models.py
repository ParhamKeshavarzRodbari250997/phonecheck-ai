import uuid

from django.conf import settings
from django.db import models


class Scan(models.Model):
    class Status(models.TextChoices):
        PENDING = "pending", "Pending"
        CAPTURING = "capturing", "Capturing"
        READY = "ready", "Ready to analyze"
        ANALYZING = "analyzing", "Analyzing"
        COMPLETE = "complete", "Complete"
        FAILED = "failed", "Failed"

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="scans",
        null=True,
        blank=True,
    )
    brand = models.CharField(max_length=64)
    phone_model = models.CharField(max_length=128)
    mode = models.CharField(max_length=32, default="standard")
    status = models.CharField(max_length=16, choices=Status.choices, default=Status.CAPTURING)
    result_json = models.JSONField(null=True, blank=True)
    error_message = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.brand} {self.phone_model} ({self.mode})"


class ScanPhoto(models.Model):
    scan = models.ForeignKey(Scan, related_name="photos", on_delete=models.CASCADE)
    step_key = models.CharField(max_length=16)
    image = models.ImageField(upload_to="scans/%Y/%m/%d/")
    uploaded_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ("scan", "step_key")
