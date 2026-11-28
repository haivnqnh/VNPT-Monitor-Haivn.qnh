#!/bin/sh
#
# VNPT Monitor Core
# CGI Dashboard API
#

BASE="/overlay/vnpt-monitor"

. "$BASE/lib/common.sh"

echo "Content-Type: application/json"
echo "Cache-Control: no-cache, no-store, must-revalidate"
echo "Pragma: no-cache"
echo "Expires: 0"
echo

if [ -s "$DASHBOARD_JSON" ]; then
    cat "$DASHBOARD_JSON"
    exit 0
fi

cat <<EOF
{
    "status":"ERROR",
    "message":"dashboard.json not found"
}
EOF

exit 1