from channels.db import database_sync_to_async
from channels.generic.websocket import AsyncJsonWebsocketConsumer
from django.contrib.auth.models import AnonymousUser


class OrderTrackingConsumer(AsyncJsonWebsocketConsumer):
    """Customers/business/admin join order_<id> to receive live GPS updates."""

    async def connect(self):
        self.order_id = str(self.scope["url_route"]["kwargs"]["order_id"])
        self.group_name = f"order_{self.order_id}"
        user = self.scope.get("user")
        if not user or isinstance(user, AnonymousUser) or not user.is_authenticated:
            await self.close(code=4401)
            return
        if not await self._can_track(user, self.order_id):
            await self.close(code=4403)
            return
        await self.channel_layer.group_add(self.group_name, self.channel_name)
        await self.accept()

    async def disconnect(self, close_code):
        if hasattr(self, "group_name"):
            await self.channel_layer.group_discard(self.group_name, self.channel_name)

    async def receive_json(self, content, **kwargs):
        msg_type = content.get("type")
        if msg_type == "gps":
            await self._handle_gps(content)

    async def location_update(self, event):
        await self.send_json(event["payload"])

    async def _handle_gps(self, content):
        user = self.scope.get("user")
        lat = content.get("lat")
        lng = content.get("lng")
        order_id = content.get("order_id") or self.order_id
        if lat is None or lng is None:
            await self.send_json({"type": "error", "message": "lat and lng required"})
            return
        result = await self._store_gps(
            user,
            order_id=order_id,
            latitude=lat,
            longitude=lng,
            speed=content.get("speed"),
            heading=content.get("heading"),
        )
        if result is None:
            await self.send_json({"type": "error", "message": "Unable to update GPS"})
            return
        payload = {
            "type": "location",
            "order_id": str(order_id),
            "lat": float(lat),
            "lng": float(lng),
            "speed": content.get("speed"),
            "heading": content.get("heading"),
            "driver_id": result["driver_id"],
        }
        await self.channel_layer.group_send(
            f"order_{order_id}",
            {"type": "location.update", "payload": payload},
        )

    @database_sync_to_async
    def _can_track(self, user, order_id):
        from apps.orders.models import Order

        order = (
            Order.objects.select_related("customer__user", "restaurant__owner", "driver__user")
            .filter(id=order_id)
            .first()
        )
        if not order:
            return False
        if user.role_code == "super_admin":
            return True
        if order.customer and order.customer.user_id == user.id:
            return True
        if order.restaurant and order.restaurant.owner_id == user.id:
            return True
        if order.driver and order.driver.user_id == user.id:
            return True
        return False

    @database_sync_to_async
    def _store_gps(self, user, *, order_id, latitude, longitude, speed=None, heading=None):
        from apps.drivers.models import DriverProfile
        from apps.drivers.services import DriverAssignmentService
        from apps.orders.models import Order

        driver = DriverProfile.objects.filter(user=user).first()
        if not driver:
            return None
        order = Order.objects.filter(id=order_id, driver=driver).first()
        if not order:
            return None
        DriverAssignmentService.update_gps(
            driver,
            latitude=latitude,
            longitude=longitude,
            speed=speed,
            heading=heading,
            order=order,
        )
        return {"driver_id": str(driver.id)}


class DriverGPSConsumer(AsyncJsonWebsocketConsumer):
    """Drivers push GPS every ~5s; broadcasts to the related order group."""

    async def connect(self):
        user = self.scope.get("user")
        if not user or isinstance(user, AnonymousUser) or not user.is_authenticated:
            await self.close(code=4401)
            return
        if getattr(user, "role_code", None) not in ("delivery_driver", "super_admin"):
            await self.close(code=4403)
            return
        self.driver_group = f"driver_{user.id}"
        await self.channel_layer.group_add(self.driver_group, self.channel_name)
        await self.accept()

    async def disconnect(self, close_code):
        if hasattr(self, "driver_group"):
            await self.channel_layer.group_discard(self.driver_group, self.channel_name)

    async def receive_json(self, content, **kwargs):
        if content.get("type") != "gps":
            await self.send_json({"type": "error", "message": "Unsupported message type"})
            return
        lat = content.get("lat")
        lng = content.get("lng")
        order_id = content.get("order_id")
        if lat is None or lng is None:
            await self.send_json({"type": "error", "message": "lat and lng required"})
            return
        result = await self._store_gps(
            self.scope["user"],
            latitude=lat,
            longitude=lng,
            speed=content.get("speed"),
            heading=content.get("heading"),
            order_id=order_id,
        )
        if result is None:
            await self.send_json({"type": "error", "message": "Unable to update GPS"})
            return
        payload = {
            "type": "location",
            "order_id": str(order_id) if order_id else None,
            "lat": float(lat),
            "lng": float(lng),
            "speed": content.get("speed"),
            "heading": content.get("heading"),
            "driver_id": result["driver_id"],
        }
        if order_id:
            await self.channel_layer.group_send(
                f"order_{order_id}",
                {"type": "location.update", "payload": payload},
            )
        await self.send_json({"type": "ack", "ok": True})

    async def location_update(self, event):
        await self.send_json(event["payload"])

    @database_sync_to_async
    def _store_gps(self, user, *, latitude, longitude, speed=None, heading=None, order_id=None):
        from apps.drivers.models import DriverProfile
        from apps.drivers.services import DriverAssignmentService
        from apps.orders.models import Order

        driver = DriverProfile.objects.filter(user=user).first()
        if not driver:
            return None
        order = None
        if order_id:
            order = Order.objects.filter(id=order_id, driver=driver).first()
        DriverAssignmentService.update_gps(
            driver,
            latitude=latitude,
            longitude=longitude,
            speed=speed,
            heading=heading,
            order=order,
        )
        return {"driver_id": str(driver.id)}
