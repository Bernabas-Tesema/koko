from io import BytesIO

from django.core.files.base import ContentFile
from PIL import Image


ALLOWED_IMAGE_CONTENT_TYPES = {"image/jpeg", "image/png", "image/webp"}
MAX_IMAGE_BYTES = 5 * 1024 * 1024


def validate_image_file(uploaded_file):
    content_type = getattr(uploaded_file, "content_type", "") or ""
    if content_type and content_type not in ALLOWED_IMAGE_CONTENT_TYPES:
        raise ValueError("Unsupported image type. Use JPEG, PNG, or WebP.")
    if uploaded_file.size and uploaded_file.size > MAX_IMAGE_BYTES:
        raise ValueError("Image exceeds 5MB limit.")
    try:
        image = Image.open(uploaded_file)
        image.verify()
    except Exception as exc:
        raise ValueError("Invalid image file") from exc
    uploaded_file.seek(0)
    return True


def compress_image(uploaded_file, *, max_width=1600, quality=82, format_name="JPEG"):
    validate_image_file(uploaded_file)
    image = Image.open(uploaded_file)
    if image.mode in ("RGBA", "P"):
        image = image.convert("RGB")
    if image.width > max_width:
        ratio = max_width / float(image.width)
        image = image.resize((max_width, int(image.height * ratio)), Image.Resampling.LANCZOS)
    buffer = BytesIO()
    image.save(buffer, format=format_name, quality=quality, optimize=True)
    name = getattr(uploaded_file, "name", "image.jpg")
    if not name.lower().endswith((".jpg", ".jpeg")):
        name = f"{name.rsplit('.', 1)[0]}.jpg"
    return ContentFile(buffer.getvalue(), name=name)
