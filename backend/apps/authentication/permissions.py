from rest_framework.permissions import BasePermission, SAFE_METHODS


class IsAuthenticatedAndActive(BasePermission):
    def has_permission(self, request, view):
        user = request.user
        return bool(user and user.is_authenticated and user.is_active and not user.is_deleted)


class HasRole(BasePermission):
    allowed_roles = []

    def has_permission(self, request, view):
        if not request.user or not request.user.is_authenticated:
            return False
        roles = getattr(view, "allowed_roles", self.allowed_roles)
        return request.user.role_code in roles


class IsSuperAdmin(HasRole):
    allowed_roles = ["super_admin"]


class IsBusinessOwner(HasRole):
    allowed_roles = ["business_owner", "super_admin"]


class IsDriver(HasRole):
    allowed_roles = ["delivery_driver", "super_admin"]


class IsCustomer(HasRole):
    allowed_roles = ["customer", "super_admin"]


class IsOwnerOrAdmin(BasePermission):
    def has_object_permission(self, request, view, obj):
        if request.user.role_code == "super_admin":
            return True
        owner = getattr(obj, "owner", None) or getattr(obj, "user", None)
        if owner is None and hasattr(obj, "customer"):
            owner = obj.customer.user
        return owner == request.user


class ReadOnly(BasePermission):
    def has_permission(self, request, view):
        return request.method in SAFE_METHODS
