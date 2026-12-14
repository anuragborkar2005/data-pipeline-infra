"""Validation Lambda triggered by S3 Object Created via EventBridge or Step Functions."""

import json
import os
import urllib.parse
import boto3

s3 = boto3.client("s3")


def handler(event: dict, context) -> dict:
    raw_bucket = os.environ["RAW_BUCKET"]

    # Handle EventBridge S3 Object Created event or direct Step Functions invocation
    detail = event.get("detail", {})
    bucket = detail.get("bucket", {}).get("name", raw_bucket)
    key = detail.get("object", {}).get("key")

    if key:
        decoded_key = urllib.parse.unquote_plus(key)
        head = s3.head_object(Bucket=bucket, Key=decoded_key)
        size = head.get("ContentLength", 0)
        if size == 0:
            raise ValueError(f"Empty object detected: s3://{bucket}/{decoded_key}")
        return {
            "status": "valid",
            "bucket": bucket,
            "key": decoded_key,
            "size_bytes": size,
        }

    # Scheduled Step Functions run: verify at least one object exists under events/
    resp = s3.list_objects_v2(Bucket=raw_bucket, Prefix="events/", MaxKeys=1)
    has_data = resp.get("KeyCount", 0) > 0
    return {
        "status": "valid" if has_data else "empty",
        "bucket": raw_bucket,
        "has_data": has_data,
    }
