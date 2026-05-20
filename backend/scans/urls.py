from django.urls import path

from .views import (
    HealthView,
    ScanAnalyzeView,
    ScanDetailView,
    ScanListCreateView,
    ScanModesView,
    ScanPhotoUploadView,
)

urlpatterns = [
    path("health/", HealthView.as_view()),
    path("scans/modes/", ScanModesView.as_view()),
    path("scans/", ScanListCreateView.as_view()),
    path("scans/<uuid:scan_id>/", ScanDetailView.as_view()),
    path("scans/<uuid:scan_id>/photos/", ScanPhotoUploadView.as_view()),
    path("scans/<uuid:scan_id>/analyze/", ScanAnalyzeView.as_view()),
]
