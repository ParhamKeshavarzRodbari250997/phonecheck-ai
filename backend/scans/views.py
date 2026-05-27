from rest_framework import status
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from ml.loader import get_view_gate_model, models_ready
from ml.steps import SCAN_MODES
from ml.view_gate import validate_view

from .models import Scan, ScanPhoto
from .permissions import HasScanWorkflowAccess
from .serializers import ScanCreateSerializer
from .services import analyze_scan, scan_summary, scan_to_dict


def _user_scan(user, scan_id):
    return Scan.objects.prefetch_related("photos").get(pk=scan_id, user=user)


class HealthView(APIView):
    permission_classes = [AllowAny]

    def get(self, request):
        return Response({"status": "ok", "models": models_ready()})


class ScanModesView(APIView):
    permission_classes = [IsAuthenticated, HasScanWorkflowAccess]

    def get(self, request):
        modes = []
        for key, meta in SCAN_MODES.items():
            modes.append(
                {
                    "id": key,
                    "name": meta["name"],
                    "photos": meta["photos"],
                    "steps": meta["steps"],
                }
            )
        return Response(modes)


class ScanListCreateView(APIView):
    permission_classes = [IsAuthenticated, HasScanWorkflowAccess]

    def get(self, request):
        scans = Scan.objects.filter(user=request.user).prefetch_related("photos")
        return Response([scan_summary(s) for s in scans])

    def post(self, request):
        ser = ScanCreateSerializer(data=request.data)
        ser.is_valid(raise_exception=True)
        scan = ser.save(user=request.user, status=Scan.Status.CAPTURING)
        return Response(scan_to_dict(scan, include_steps=True), status=status.HTTP_201_CREATED)


class ScanDetailView(APIView):
    permission_classes = [IsAuthenticated, HasScanWorkflowAccess]

    def get(self, request, scan_id):
        try:
            scan = _user_scan(request.user, scan_id)
        except Scan.DoesNotExist:
            return Response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        return Response(scan_to_dict(scan, include_steps=True))


class ScanPhotoUploadView(APIView):
    permission_classes = [IsAuthenticated, HasScanWorkflowAccess]
    parser_classes = [MultiPartParser, FormParser]

    def post(self, request, scan_id):
        try:
            scan = Scan.objects.get(pk=scan_id, user=request.user)
        except Scan.DoesNotExist:
            return Response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)

        if scan.status == Scan.Status.COMPLETE:
            return Response({"detail": "Scan already analyzed"}, status=status.HTTP_400_BAD_REQUEST)

        step_key = request.data.get("step_key")
        image = request.FILES.get("image")
        if not step_key or not image:
            return Response(
                {"detail": "step_key and image are required"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        allowed = {s["key"] for s in SCAN_MODES[scan.mode]["steps"]}
        if step_key not in allowed:
            return Response({"detail": f"Invalid step_key for mode {scan.mode}"}, status=400)

        step = next(s for s in SCAN_MODES[scan.mode]["steps"] if s["key"] == step_key)
        if get_view_gate_model() is not None:
            from PIL import Image

            uploaded_img = Image.open(image)
            gate = validate_view(uploaded_img, step["guide"])
            if not gate["ok"]:
                return Response(
                    {
                        "detail": gate["message"],
                        "gate": gate,
                    },
                    status=status.HTTP_400_BAD_REQUEST,
                )
            image.seek(0)

        photo, _ = ScanPhoto.objects.update_or_create(
            scan=scan, step_key=step_key, defaults={"image": image}
        )
        scan.status = Scan.Status.CAPTURING
        scan.save(update_fields=["status", "updated_at"])

        return Response(
            {
                "step_key": photo.step_key,
                "url": photo.image.url,
                "scan": scan_to_dict(scan),
            }
        )


class ScanAnalyzeView(APIView):
    permission_classes = [IsAuthenticated, HasScanWorkflowAccess]

    def post(self, request, scan_id):
        try:
            scan = _user_scan(request.user, scan_id)
        except Scan.DoesNotExist:
            return Response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)

        try:
            analyze_scan(scan)
        except ValueError as exc:
            return Response({"detail": str(exc)}, status=status.HTTP_400_BAD_REQUEST)
        except RuntimeError as exc:
            return Response({"detail": str(exc)}, status=status.HTTP_503_SERVICE_UNAVAILABLE)
        except Exception as exc:
            return Response({"detail": str(exc)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

        return Response(scan_to_dict(scan))


class ScanValidateFrameView(APIView):
    permission_classes = [IsAuthenticated, HasScanWorkflowAccess]
    parser_classes = [MultiPartParser, FormParser]

    def post(self, request, scan_id):
        try:
            scan = Scan.objects.get(pk=scan_id, user=request.user)
        except Scan.DoesNotExist:
            return Response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)

        if scan.status == Scan.Status.COMPLETE:
            return Response({"detail": "Scan already analyzed"}, status=status.HTTP_400_BAD_REQUEST)

        step_key = request.data.get("step_key")
        image = request.FILES.get("image")
        if not step_key or not image:
            return Response(
                {"detail": "step_key and image are required"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        allowed = {s["key"] for s in SCAN_MODES[scan.mode]["steps"]}
        if step_key not in allowed:
            return Response({"detail": f"Invalid step_key for mode {scan.mode}"}, status=400)

        if get_view_gate_model() is None:
            return Response(
                {"detail": "View gate model is not loaded on the server."},
                status=status.HTTP_503_SERVICE_UNAVAILABLE,
            )

        step = next(s for s in SCAN_MODES[scan.mode]["steps"] if s["key"] == step_key)
        from PIL import Image

        gate = validate_view(Image.open(image), step["guide"])
        return Response(gate)
