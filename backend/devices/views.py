from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from ml.repair import get_brands, get_models, get_repair_estimate


class BrandListView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        return Response({"brands": get_brands()})


class ModelListView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        brand = request.query_params.get("brand")
        if not brand:
            return Response({"detail": "brand query param required"}, status=400)
        models = get_models(brand)
        items = []
        for name in models:
            screen = get_repair_estimate(brand, name, "screen")
            back = get_repair_estimate(brand, name, "back")
            items.append(
                {
                    "name": name,
                    "repair_screen": {"low": screen[0], "high": screen[1]},
                    "repair_back": {"low": back[0], "high": back[1]},
                }
            )
        return Response({"brand": brand, "models": items})
