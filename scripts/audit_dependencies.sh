#!/bin/sh
set -eu

audit_cache=$(mktemp -d)
case "$audit_cache" in
  /tmp/*|/private/tmp/*|/var/folders/*) ;;
  *) echo "unexpected temporary directory" >&2; exit 1 ;;
esac
cleanup() {
  rm -rf "$audit_cache"
}
trap cleanup EXIT INT TERM

# The patched filelock used by pip-audit needs Python 3.11 or newer.
# Audit the actual Python 3.10 environment with a separate locked tool runtime.
interpreter=$(uv run --locked python -c 'import sys; print(sys.executable)')
if "$interpreter" -c 'import sys; sys.exit(sys.version_info < (3, 11))'; then
  uv run --locked pip-audit --cache-dir "$audit_cache" --progress-spinner off
else
  uv pip freeze --python "$interpreter" --exclude-editable > "$audit_cache/installed.txt"
  uv run --isolated --locked --python 3.11 --only-group dev pip-audit \
    --cache-dir "$audit_cache" --progress-spinner off --no-deps --disable-pip \
    -r "$audit_cache/installed.txt"
fi
