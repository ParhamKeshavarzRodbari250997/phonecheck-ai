from django.urls import path

from .views import GoogleSubscriptionSyncView

urlpatterns = [
    path("subscriptions/google/", GoogleSubscriptionSyncView.as_view()),
]
