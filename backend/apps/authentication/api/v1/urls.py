from django.urls import path

from apps.authentication.api.v1.views import (
    LanguagePreferenceView,
    MeView,
    ActivatePasswordView,
    ForgotPasswordView,
    LoginView,
    LogoutView,
    RefreshTokenView,
    RegisterView,
    ResendOTPView,
    ResetPasswordView,
    VerifyOTPView,
)

urlpatterns = [
    path("register/", RegisterView.as_view(), name="auth-register"),
    path("login/", LoginView.as_view(), name="auth-login"),
    path("logout/", LogoutView.as_view(), name="auth-logout"),
    path("otp/verify/", VerifyOTPView.as_view(), name="auth-otp-verify"),
    path("otp/resend/", ResendOTPView.as_view(), name="auth-otp-resend"),
    path("password/forgot/", ForgotPasswordView.as_view(), name="auth-password-forgot"),
    path("password/reset/", ResetPasswordView.as_view(), name="auth-password-reset"),
    path("password/activate/", ActivatePasswordView.as_view(), name="auth-password-activate"),
    path("language/", LanguagePreferenceView.as_view(), name="auth-language"),
    path("me/", MeView.as_view(), name="auth-me"),
    path("token/refresh/", RefreshTokenView.as_view(), name="auth-token-refresh"),
]
