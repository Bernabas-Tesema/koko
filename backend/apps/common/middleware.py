import logging
import time

from django.utils.deprecation import MiddlewareMixin

logger = logging.getLogger("apps.request")


class RequestLoggingMiddleware(MiddlewareMixin):
    def process_request(self, request):
        request._start_time = time.monotonic()

    def process_response(self, request, response):
        duration = None
        if hasattr(request, "_start_time"):
            duration = round((time.monotonic() - request._start_time) * 1000, 2)
        logger.info(
            "%s %s -> %s (%sms)",
            request.method,
            request.path,
            response.status_code,
            duration,
        )
        return response


class AuditMiddleware(MiddlewareMixin):
    """Attach request metadata for services that write audit logs."""

    def process_request(self, request):
        request.client_ip = request.META.get("REMOTE_ADDR")
        request.user_agent = request.META.get("HTTP_USER_AGENT", "")
