from rest_framework.permissions import BasePermission


class HasSubscriptionAccess(BasePermission):
    message = "Active subscription required."

    def has_permission(self, request, view):
        if not request.user or not request.user.is_authenticated:
            return False
        sub = getattr(request.user, "subscription", None)
        if sub is None:
            return True
        return sub.has_access
