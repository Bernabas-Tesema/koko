# Generated manually for driver workflow fields

from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ("orders", "0001_initial"),
    ]

    operations = [
        migrations.AddField(
            model_name="order",
            name="delivery_pin",
            field=models.CharField(
                blank=True,
                help_text="Optional proof-of-delivery PIN shown to the customer",
                max_length=8,
            ),
        ),
        migrations.AddField(
            model_name="order",
            name="failed_delivery_reason",
            field=models.TextField(blank=True),
        ),
        migrations.AlterField(
            model_name="order",
            name="status",
            field=models.CharField(
                choices=[
                    ("pending", "Pending"),
                    ("accepted", "Accepted"),
                    ("preparing", "Preparing"),
                    ("ready", "Ready"),
                    ("driver_assigned", "Driver Assigned"),
                    ("driver_accepted", "Driver Accepted"),
                    ("arrived_at_restaurant", "Arrived at Restaurant"),
                    ("picked_up", "Picked Up"),
                    ("on_the_way", "On The Way"),
                    ("arrived_at_customer", "Arrived at Customer"),
                    ("delivered", "Delivered"),
                    ("cancelled", "Cancelled"),
                    ("rejected", "Rejected"),
                    ("refunded", "Refunded"),
                ],
                default="pending",
                max_length=32,
            ),
        ),
    ]
