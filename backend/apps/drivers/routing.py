from django.urls import re_path

from apps.drivers.consumers import DriverGPSConsumer, OrderTrackingConsumer

websocket_urlpatterns = [
    re_path(r"ws/tracking/(?P<order_id>[0-9a-f-]+)/$", OrderTrackingConsumer.as_asgi()),
    re_path(r"ws/drivers/gps/$", DriverGPSConsumer.as_asgi()),
]
