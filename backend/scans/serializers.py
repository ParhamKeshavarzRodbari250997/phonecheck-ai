from rest_framework import serializers

from .models import Scan, ScanPhoto


class ScanPhotoSerializer(serializers.ModelSerializer):
    class Meta:
        model = ScanPhoto
        fields = ("step_key", "image", "uploaded_at")
        read_only_fields = ("uploaded_at",)


class ScanSerializer(serializers.ModelSerializer):
    photos = ScanPhotoSerializer(many=True, read_only=True)

    class Meta:
        model = Scan
        fields = (
            "id",
            "brand",
            "phone_model",
            "mode",
            "status",
            "result_json",
            "error_message",
            "photos",
            "created_at",
            "updated_at",
        )
        read_only_fields = (
            "id",
            "status",
            "result_json",
            "error_message",
            "photos",
            "created_at",
            "updated_at",
        )


class ScanCreateSerializer(serializers.ModelSerializer):
    class Meta:
        model = Scan
        fields = ("brand", "phone_model", "mode")

    def validate_mode(self, value):
        from ml.steps import SCAN_MODES

        if value not in SCAN_MODES:
            raise serializers.ValidationError(f"mode must be one of: {', '.join(SCAN_MODES)}")
        return value
