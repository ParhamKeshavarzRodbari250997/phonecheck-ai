from django.contrib import admin

from .models import Scan, ScanPhoto


class ScanPhotoInline(admin.TabularInline):
    model = ScanPhoto
    extra = 0


@admin.register(Scan)
class ScanAdmin(admin.ModelAdmin):
    list_display = ("id", "brand", "phone_model", "mode", "status", "created_at")
    list_filter = ("status", "mode", "brand")
    inlines = [ScanPhotoInline]
