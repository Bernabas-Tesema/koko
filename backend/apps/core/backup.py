"""
Database backup strategy for KOKO Delivery.

Production (PostgreSQL):
  1. Daily pg_dump via cron / Celery beat to S3 or local backups/
  2. Retain 7 daily + 4 weekly + 3 monthly snapshots
  3. Verify restore monthly on a staging database

Example:
  docker compose exec db pg_dump -U koko koko > backup.sql
"""

from celery import shared_task


@shared_task
def enqueue_database_backup_reminder():
    return {"ok": True, "message": "Trigger external backup job"}
