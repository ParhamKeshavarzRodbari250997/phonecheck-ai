from rest_framework.permissions import SAFE_METHODS, BasePermission


class HasScanWorkflowAccess(BasePermission):
    """
    Allows read-only scan APIs for any authenticated user.
    Blocks mutations (creating scans / uploads / analysis) when the user has no
    remaining free scans and no active paid subscription.
    """

    message = (
        "You have used your free scans. Subscribe to continue scanning, "
        "or wait until your subscription renews if it expired."
    )

    def has_permission(self, request, view):
        if not request.user or not request.user.is_authenticated:
            return False
        if request.method in SAFE_METHODS:
            return True
        from subscriptions.services import user_can_mutate_scans

        return user_can_mutate_scans(request.user)
