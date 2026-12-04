from django.urls import include, path

from apps.rewards.api.v1.urls import admin_urlpatterns as admin_rewards

urlpatterns = [
    path("health/", include("apps.core.urls")),
    path("auth/", include("apps.authentication.api.v1.urls")),
    path("customers/", include("apps.users.api.v1.customer_urls")),
    path("business/", include("apps.users.api.v1.business_urls")),
    path("restaurants/", include("apps.restaurants.api.v1.urls")),
    path("categories/", include("apps.categories.api.v1.urls")),
    path("foods/", include("apps.foods.api.v1.urls")),
    path("cart/", include("apps.cart.api.v1.urls")),
    path("orders/", include("apps.orders.api.v1.urls")),
    path("payments/", include("apps.payments.api.v1.urls")),
    path("drivers/", include("apps.drivers.api.v1.urls")),
    path("reviews/", include("apps.reviews.api.v1.urls")),
    path("favorites/", include("apps.users.api.v1.favorite_urls")),
    path("notifications/", include("apps.notifications.api.v1.urls")),
    path("support/", include("apps.support.api.v1.urls")),
    path("admin/", include("apps.dashboard.api.v1.urls")),
    path("admin/", include((admin_rewards, "admin_rewards"))),
    path("rewards/", include("apps.rewards.api.v1.urls")),
    path("settings/", include("apps.core.api.v1.urls")),
    path("analytics/", include("apps.analytics.api.v1.urls")),
]
