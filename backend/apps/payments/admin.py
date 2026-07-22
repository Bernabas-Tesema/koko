from django.contrib import admin

from apps.payments.models import Payment, Transaction, Wallet, WithdrawalRequest


@admin.register(Payment)
class PaymentAdmin(admin.ModelAdmin):
    list_display = ("order", "method", "status", "amount", "currency", "receipt_number", "paid_at")
    list_filter = ("method", "status")
    search_fields = ("order__order_number", "provider_reference", "receipt_number")
    raw_id_fields = ("order",)


@admin.register(Transaction)
class TransactionAdmin(admin.ModelAdmin):
    list_display = ("user", "tx_type", "amount", "status", "reference", "created_at")
    list_filter = ("tx_type", "status")
    search_fields = ("reference", "user__phone")
    raw_id_fields = ("user", "payment")


@admin.register(Wallet)
class WalletAdmin(admin.ModelAdmin):
    list_display = ("user", "balance", "currency", "is_locked", "updated_at")
    search_fields = ("user__phone", "user__full_name")
    raw_id_fields = ("user",)


@admin.register(WithdrawalRequest)
class WithdrawalRequestAdmin(admin.ModelAdmin):
    list_display = ("wallet", "amount", "bank_name", "account_number", "status", "created_at")
    list_filter = ("status", "bank_name")
    search_fields = ("account_number", "account_name", "wallet__user__phone")
    raw_id_fields = ("wallet",)
