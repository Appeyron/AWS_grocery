"""Checks avatars after upload.

S3 starts this function for every new file under avatars/. The app itself only
looks at the file extension, so a renamed text file would be accepted. This
function reads the first bytes and deletes files that are too large or no image.
"""
import os
from urllib.parse import unquote_plus

import boto3

s3 = boto3.client("s3")
ssm = boto3.client("ssm")

SIGNATURES = {
    "png": (b"\x89PNG\r\n\x1a\n",),
    "jpeg": (b"\xff\xd8\xff",),
    "gif": (b"GIF87a", b"GIF89a"),
}


def load_config():
    """Reads the settings from Parameter Store, so changes need no new deployment."""
    response = ssm.get_parameters_by_path(Path=os.environ["PARAMETER_PATH"])
    values = {p["Name"].rsplit("/", 1)[-1]: p["Value"] for p in response["Parameters"]}
    return int(values["MAX_AVATAR_KB"]) * 1024, values["ALLOWED_TYPES"].split(",")


def detect_type(first_bytes):
    for name, signatures in SIGNATURES.items():
        if first_bytes.startswith(signatures):
            return name
    return None


def handler(event, context):
    max_bytes, allowed_types = load_config()
    results = []

    for record in event["Records"]:
        bucket = record["s3"]["bucket"]["name"]
        key = unquote_plus(record["s3"]["object"]["key"])

        response = s3.get_object(Bucket=bucket, Key=key)
        size = response["ContentLength"]
        file_type = detect_type(response["Body"].read(16))

        if size > max_bytes:
            reason = f"too large ({size} bytes, limit {max_bytes})"
        elif file_type not in allowed_types:
            reason = "not an allowed image type"
        else:
            reason = None

        if reason:
            s3.delete_object(Bucket=bucket, Key=key)
            print(f"REJECTED {key}: {reason}")
        else:
            print(f"OK {key}: {file_type}, {size} bytes")
        results.append({"key": key, "accepted": reason is None})

    return results
