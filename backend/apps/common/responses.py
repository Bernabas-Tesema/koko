from rest_framework.response import Response


def success_response(data=None, status=200, **extra):
    payload = {"success": True, "data": data}
    if extra:
        payload.update(extra)
    return Response(payload, status=status)
