from decimal import Decimal

from rest_framework import status
from rest_framework.exceptions import NotFound, ValidationError
from rest_framework.views import APIView

from apps.authentication.permissions import IsAuthenticatedAndActive, IsCustomer
from apps.cart.api.v1.serializers import (
    AddCartItemSerializer,
    ApplyCouponSerializer,
    CartSerializer,
)
from apps.cart.models import Cart, CartItem
from apps.cart.services import CartPricingService, CouponEngine
from apps.common.responses import success_response


def _get_customer(user):
    profile = getattr(user, "customer_profile", None)
    if profile is None:
        raise ValidationError({"detail": "Customer profile required."})
    return profile


def _get_or_create_cart(customer):
    cart, _ = Cart.objects.get_or_create(customer=customer)
    return (
        Cart.objects.select_related("restaurant")
        .prefetch_related("items__food__images")
        .get(pk=cart.pk)
    )


def _parse_coords(request):
    lat = request.query_params.get("lat") or request.data.get("lat")
    lng = request.query_params.get("lng") or request.data.get("lng")
    if lat in (None, "") or lng in (None, ""):
        return None, None
    try:
        return float(lat), float(lng)
    except (TypeError, ValueError) as exc:
        raise ValidationError({"lat": "lat and lng must be valid numbers."}) from exc


def _jsonable(pricing: dict) -> dict:
    return {k: (str(v) if isinstance(v, Decimal) else v) for k, v in pricing.items()}


def _serialize_cart(cart, request, lat=None, lng=None):
    try:
        pricing = CartPricingService.totals(cart, customer_lat=lat, customer_lng=lng)
    except ValueError as exc:
        pricing = {"error": str(exc)}
    # Convert Decimals for JSON-friendliness while keeping serializer context
    if isinstance(pricing, dict) and "error" not in pricing:
        pricing = _jsonable(pricing)
    serializer = CartSerializer(cart, context={"request": request, "pricing": pricing})
    return serializer.data


class CartDetailView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    def get(self, request):
        customer = _get_customer(request.user)
        cart = _get_or_create_cart(customer)
        lat, lng = _parse_coords(request)
        return success_response(_serialize_cart(cart, request, lat, lng))


def _price_with_extras(food, customizations):
    """Server-side pricing for add-ons: `customizations.extras` is a list of FoodExtra ids.

    Unknown or unavailable extras are dropped, and their names and prices come from
    the database, never from the client.
    """
    from decimal import Decimal

    customizations = dict(customizations or {})
    ids = [str(x) for x in (customizations.get("extras") or []) if x]
    price = food.effective_price
    if ids:
        extras = list(food.extras.filter(id__in=ids, is_available=True).order_by("sort_order", "name"))
        customizations["extras"] = [str(e.id) for e in extras]
        customizations["extra_names"] = [e.name for e in extras]
        price = price + sum((e.price for e in extras), Decimal("0"))
    else:
        customizations.pop("extras", None)
        customizations.pop("extra_names", None)
    return customizations, price


class CartAddItemView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    def post(self, request):
        customer = _get_customer(request.user)
        cart = _get_or_create_cart(customer)
        serializer = AddCartItemSerializer(data=request.data, context={"request": request})
        serializer.is_valid(raise_exception=True)
        food = serializer.context["food"]
        quantity = serializer.validated_data["quantity"]

        if cart.restaurant_id and cart.restaurant_id != food.restaurant_id:
            raise ValidationError(
                {
                    "detail": (
                        "Your cart contains items from another restaurant. "
                        "Clear the cart before adding items from a different restaurant."
                    )
                }
            )

        if food.stock is not None and quantity > food.stock:
            raise ValidationError({"quantity": "Requested quantity exceeds available stock."})

        customizations = serializer.validated_data.get("customizations") or {}
        customizations, unit_price = _price_with_extras(food, customizations)
        # Same food with the same add-ons stacks; a different combination is its own line.
        item = next((i for i in cart.items.filter(food=food) if (i.customizations or {}) == customizations), None)
        if item:
            new_qty = item.quantity + quantity
            if food.stock is not None and new_qty > food.stock:
                raise ValidationError({"quantity": "Requested quantity exceeds available stock."})
            item.quantity = new_qty
            item.unit_price = unit_price
            if serializer.validated_data.get("notes"):
                item.notes = serializer.validated_data["notes"]
            item.save()
        else:
            item = CartItem.objects.create(
                cart=cart,
                food=food,
                quantity=quantity,
                unit_price=unit_price,
                customizations=customizations,
                notes=serializer.validated_data.get("notes") or "",
            )

        if not cart.restaurant_id:
            cart.restaurant = food.restaurant
            cart.save(update_fields=["restaurant", "updated_at"])

        cart = _get_or_create_cart(customer)
        return success_response(_serialize_cart(cart, request), status=status.HTTP_201_CREATED)


class CartItemDeleteView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    def delete(self, request, item_id):
        customer = _get_customer(request.user)
        cart = _get_or_create_cart(customer)
        item = cart.items.filter(pk=item_id).first()
        if not item:
            raise NotFound("Cart item not found.")
        item.delete()
        if not cart.items.exists():
            cart.restaurant = None
            cart.coupon_code = ""
            cart.save(update_fields=["restaurant", "coupon_code", "updated_at"])
        cart = _get_or_create_cart(customer)
        return success_response(_serialize_cart(cart, request))


class CartItemIncreaseView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    def post(self, request, item_id):
        customer = _get_customer(request.user)
        cart = _get_or_create_cart(customer)
        item = cart.items.select_related("food").filter(pk=item_id).first()
        if not item:
            raise NotFound("Cart item not found.")
        if item.food.stock is not None and item.quantity + 1 > item.food.stock:
            raise ValidationError({"quantity": "Requested quantity exceeds available stock."})
        item.quantity += 1
        item.save(update_fields=["quantity", "updated_at"])
        cart = _get_or_create_cart(customer)
        return success_response(_serialize_cart(cart, request))


class CartItemDecreaseView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    def post(self, request, item_id):
        customer = _get_customer(request.user)
        cart = _get_or_create_cart(customer)
        item = cart.items.filter(pk=item_id).first()
        if not item:
            raise NotFound("Cart item not found.")
        if item.quantity <= 1:
            item.delete()
            if not cart.items.exists():
                cart.restaurant = None
                cart.coupon_code = ""
                cart.save(update_fields=["restaurant", "coupon_code", "updated_at"])
        else:
            item.quantity -= 1
            item.save(update_fields=["quantity", "updated_at"])
        cart = _get_or_create_cart(customer)
        return success_response(_serialize_cart(cart, request))


class CartApplyCouponView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    def post(self, request):
        customer = _get_customer(request.user)
        cart = _get_or_create_cart(customer)
        serializer = ApplyCouponSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        if not cart.items.exists() or not cart.restaurant_id:
            raise ValidationError({"detail": "Cart is empty."})

        subtotal = sum((i.unit_price * i.quantity for i in cart.items.all()), Decimal("0"))
        try:
            discount, coupon = CouponEngine.apply(
                serializer.validated_data["code"], subtotal, cart.restaurant, customer=customer
            )
        except ValueError as exc:
            raise ValidationError({"code": str(exc)}) from exc

        cart.coupon_code = coupon.code
        cart.save(update_fields=["coupon_code", "updated_at"])
        cart = _get_or_create_cart(customer)
        lat, lng = _parse_coords(request)
        data = _serialize_cart(cart, request, lat, lng)
        data["coupon_discount"] = str(discount)
        return success_response(data)


class CartRemoveCouponView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    def post(self, request):
        customer = _get_customer(request.user)
        cart = _get_or_create_cart(customer)
        cart.coupon_code = ""
        cart.save(update_fields=["coupon_code", "updated_at"])
        lat, lng = _parse_coords(request)
        return success_response(_serialize_cart(_get_or_create_cart(customer), request, lat, lng))


class CartGiftView(APIView):
    """POST {"gift_id": "<customer gift id>"} to use a gift; {"gift_id": null} to stop using it."""

    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    def post(self, request):
        from apps.rewards.models import CustomerGift
        from apps.rewards.services import DiscountEngine

        customer = _get_customer(request.user)
        cart = _get_or_create_cart(customer)
        gift_id = request.data.get("gift_id")
        if gift_id:
            cg = CustomerGift.objects.select_related("gift", "gift__food", "gift__restaurant").filter(
                id=gift_id, customer=customer
            ).first()
            subtotal = sum((i.unit_price * i.quantity for i in cart.items.all()), Decimal("0"))
            try:
                DiscountEngine.check_gift(cg, customer=customer, restaurant=cart.restaurant, subtotal=subtotal)
            except ValueError as exc:
                raise ValidationError({"gift_id": str(exc)}) from exc
            cart.gift = cg
        else:
            cart.gift = None
        cart.save(update_fields=["gift", "updated_at"])
        lat, lng = _parse_coords(request)
        return success_response(_serialize_cart(_get_or_create_cart(customer), request, lat, lng))


class CartCalculateView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    def get(self, request):
        customer = _get_customer(request.user)
        cart = _get_or_create_cart(customer)
        lat, lng = _parse_coords(request)
        try:
            pricing = CartPricingService.totals(cart, customer_lat=lat, customer_lng=lng)
        except ValueError as exc:
            raise ValidationError({"detail": str(exc)}) from exc
        pricing = _jsonable(pricing)
        pricing["restaurant_id"] = str(cart.restaurant_id) if cart.restaurant_id else None
        return success_response(pricing)


class CartClearView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    def delete(self, request):
        customer = _get_customer(request.user)
        cart = _get_or_create_cart(customer)
        cart.items.all().delete()
        cart.restaurant = None
        cart.coupon_code = ""
        cart.gift = None
        cart.notes = ""
        cart.save(update_fields=["restaurant", "coupon_code", "gift", "notes", "updated_at"])
        cart = _get_or_create_cart(customer)
        return success_response(_serialize_cart(cart, request))
