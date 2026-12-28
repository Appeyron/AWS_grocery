import json


def handler(event, context):
    name = (event.get("queryStringParameters") or {}).get("name", "World")
    print(f"Request for {name}")
    return {
        "statusCode": 200,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps({"message": f"Hello {name}"}),
    }
