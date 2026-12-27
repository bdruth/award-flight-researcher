# Return 0 for a complete download, 2 for confirmed absence, and 1 for failure.
aws_s3() {
    "$HOME/.local/bin/uvx" --from awscli aws --endpoint-url "$S3_ENDPOINT" "$@"
}

restore_s3_object() {
    local object="$S3_PREFIX/$1" destination="$2" listing status
    if aws_s3 s3 cp --only-show-errors "s3://$S3_BUCKET/$object" "$destination"; then
        return 0
    fi

    # A GET error alone cannot distinguish a missing key from an unreadable one.
    listing=$(aws_s3 s3api list-objects-v2 --bucket "$S3_BUCKET" --prefix "$object" \
        --no-paginate --output json) || return 1
    status=$("$HOME/.local/bin/uv" run --locked python -c '
import json
import sys

key = sys.argv[1]
page = json.load(sys.stdin)
objects = page.get("Contents", [])
count = page.get("KeyCount")
if not isinstance(objects, list) or type(count) is not int or count != len(objects):
    raise ValueError("S3 returned an invalid object list")
keys = [entry["Key"] for entry in objects]
if not all(isinstance(item, str) and item.startswith(key) for item in keys):
    raise ValueError("S3 returned an unexpected key")
if page.get("IsTruncated") is False and key not in keys:
    print("absent")
' "$object" <<<"$listing") || return 1

    if [[ "$status" != absent ]]; then
        return 1
    fi
    if [[ -e "$destination" || -L "$destination" ]]; then
        echo "Refusing to initialize from a leftover local file: $destination" >&2
        return 1
    fi
    return 2
}
