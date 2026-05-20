from django.urls import path

from .views import BrandListView, ModelListView

urlpatterns = [
    path("brands/", BrandListView.as_view()),
    path("models/", ModelListView.as_view()),
]
