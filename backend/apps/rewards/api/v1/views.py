from django.db.models import F, Q
from django.utils import timezone
from rest_framework import status
from rest_framework.exceptions import NotFound, ValidationError
from rest_framework.permissions import AllowAny
from rest_framework.views import APIView

from apps.authentication.permissions import IsAuthenticatedAndActive, IsCustomer, IsSuperAdmin
from apps.common.phone import normalize_ethiopian_phone
from apps.common.responses import success_response
from apps.restaurants.models import Coupon
from apps.rewards.api.v1.serializers import (
    CustomerGiftSerializer,
    GiftSerializer,
    PublicCouponSerializer,
    PublicPromotionSerializer,
)
from apps.rewards.models import CustomerGift, Gift
from apps.rewards.services import DiscountEngine, RewardService
from apps.users.models import CustomerProfile


def _customer(user):
    profile = getattr(user, "customer_profile", None)
    if profile is None:
        raise ValidationError({"detail": "Customer profile required."})
    return profile


# ------------------------------------------------------------------ customer
class MyGiftsView(APIView):
    """GET /rewards/gifts/?status=available|history"""

    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    def get(self, request):
        customer = _customer(request.user)
        RewardService.expire_old(customer=customer)
        qs = CustomerGift.objects.filter(customer=customer).select_related(
            "gift", "gift__food", "gift__restaurant", "order", "customer__user"
        )
        if request.query_params.get("status") == "history":
            qs = qs.exclude(status=CustomerGift.Status.AVAILABLE)
        else:
            qs = qs.filter(status=CustomerGift.Status.AVAILABLE)
        return success_response(CustomerGiftSerializer(qs.order_by("expires_at")[:100], many=True).data)


class OffersView(APIView):
    """Public coupons and live automatic deals: GET /rewards/offers/?restaurant=<id>"""

    permission_classes = [AllowAny]

    def get(self, request):
        now = timezone.now()
        restaurant_id = request.query_params.get("restaurant")
        coupons = Coupon.objects.filter(is_active=True, is_public=True, starts_at__lte=now, ends_at__gte=now).filter(
            Q(usage_limit__isnull=True) | Q(used_count__lt=F("usage_limit"))
        )
        promos = DiscountEngine.live_promotions(None, timezone.localtime())
        if restaurant_id:
            coupons = coupons.filter(Q(restaurant__isnull=True) | Q(restaurant_id=restaurant_id))
            promos = [p for p in promos if not p.restaurant_id or str(p.restaurant_id) == restaurant_id]
        return success_response(
            {
                "coupons": PublicCouponSerializer(coupons.select_related("restaurant")[:50], many=True).data,
                "promotions": PublicPromotionSerializer(promos[:50], many=True, context={"request": request}).data,
            }
        )


# --------------------------------------------------------------------- admin
class _Admin:
    permission_classes = [IsAuthenticatedAndActive, IsSuperAdmin]


class AdminGiftListCreateView(_Admin, APIView):
    def get(self, request):
        qs = Gift.objects.select_related("food", "restaurant").order_by("-created_at")
        return success_response(GiftSerializer(qs[:200], many=True).data)

    def post(self, request):
        s = GiftSerializer(data=request.data)
        s.is_valid(raise_exception=True)
        s.save()
        return success_response(s.data, status=status.HTTP_201_CREATED)


class AdminGiftDetailView(_Admin, APIView):
    def _get(self, gift_id):
        gift = Gift.objects.filter(id=gift_id).first()
        if not gift:
            raise NotFound("Gift not found.")
        return gift

    def patch(self, request, gift_id):
        s = GiftSerializer(self._get(gift_id), data=request.data, partial=True)
        s.is_valid(raise_exception=True)
        s.save()
        return success_response(s.data)

    def delete(self, request, gift_id):
        gift = self._get(gift_id)
        # Already granted gifts stay valid; the campaign just stops.
        gift.is_active = False
        gift.save(update_fields=["is_active", "updated_at"])
        gift.delete()
        return success_response({"deleted": True})


class AdminGiftGrantView(_Admin, APIView):
    """POST /admin/gifts/<id>/grant/

    body: {"target": "all" | "new" | "inactive" | "phones" | "customers", "phones": [...],
           "customer_ids": [...], "note": "..."}
    """

    def post(self, request, gift_id):
        gift = Gift.objects.filter(id=gift_id).first()
        if not gift:
            raise NotFound("Gift not found.")
        target = request.data.get("target") or "phones"
        qs = CustomerProfile.objects.select_related("user").filter(user__is_active=True)
        if target == "all":
            pass
        elif target == "new":
            qs = qs.filter(created_at__gte=timezone.now() - timezone.timedelta(days=30))
        elif target == "inactive":
            recent = timezone.now() - timezone.timedelta(days=30)
            qs = qs.exclude(orders__created_at__gte=recent)
        elif target == "phones":
            phones = [_norm_phone(p) for p in _as_list(request.data.get("phones"))]
            phones = [p for p in phones if p]
            if not phones:
                raise ValidationError({"phones": "Enter at least one phone number."})
            qs = qs.filter(user__phone__in=phones)
        elif target == "customers":
            ids = _as_list(request.data.get("customer_ids"))
            if not ids:
                raise ValidationError({"customer_ids": "Choose at least one customer."})
            qs = qs.filter(id__in=ids)
        else:
            raise ValidationError({"target": "Unknown target."})
        customers = list(qs.distinct())
        if not customers:
            raise ValidationError({"detail": "No matching customers."})
        try:
            created = RewardService.grant(gift, customers, granted_by=request.user, note=request.data.get("note") or "")
        except ValueError as exc:
            raise ValidationError({"detail": str(exc)}) from exc
        return success_response(
            {"granted": len(created), "matched": len(customers), "skipped": len(customers) - len(created)},
            status=status.HTTP_201_CREATED,
        )


class AdminCustomerGiftListView(_Admin, APIView):
    def get(self, request):
        qs = CustomerGift.objects.select_related("gift", "customer__user", "order").order_by("-created_at")
        if gid := request.query_params.get("gift"):
            qs = qs.filter(gift_id=gid)
        if st := request.query_params.get("status"):
            qs = qs.filter(status=st)
        if q := request.query_params.get("q"):
            qs = qs.filter(Q(customer__user__phone__icontains=q) | Q(customer__user__full_name__icontains=q))
        return success_response(CustomerGiftSerializer(qs[:300], many=True).data)


class AdminCustomerGiftRevokeView(_Admin, APIView):
    def post(self, request, cg_id):
        cg = CustomerGift.objects.filter(id=cg_id).first()
        if not cg:
            raise NotFound("Gift not found.")
        if cg.status != CustomerGift.Status.AVAILABLE:
            raise ValidationError({"detail": "Only unused gifts can be revoked."})
        cg.status = CustomerGift.Status.REVOKED
        cg.save(update_fields=["status", "updated_at"])
        return success_response(CustomerGiftSerializer(cg).data)


def _as_list(v):
    if v is None:
        return []
    if isinstance(v, str):
        return [x.strip() for x in v.replace("\n", ",").split(",") if x.strip()]
    return [str(x).strip() for x in v if str(x).strip()]


def _norm_phone(p: str) -> str:
    try:
        return normalize_ethiopian_phone(p)
    except Exception:
        return ""
