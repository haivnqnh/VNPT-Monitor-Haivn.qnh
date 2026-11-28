#!/bin/sh

BASE="/overlay/vnpt-monitor"

. "$BASE/lib/internet.sh"
. "$BASE/lib/uplink.sh"
. "$BASE/lib/service-quality.sh"

########################################################
# SERVICE QUALITY CLI
#
# Quick Scan  : khoảng 60 giây
# Full Scan   : khoảng 5 phút
#
# Không chạy định kỳ trong collector.
# Chỉ chạy khi được gọi trực tiếp hoặc qua Telegram SCAN.
########################################################

MODE="${1:-quick}"

case "$MODE" in

    quick)
        echo "Đang kiểm tra chất lượng dịch vụ..."
        sq_quick_scan
        ;;

    full)
        echo "Đang thực hiện phân tích chất lượng dịch vụ đầy đủ..."
        echo "Thời gian dự kiến: khoảng 5 phút"
        sq_full_scan
        ;;

    *)
        echo "Cách dùng:"
        echo "  $0 quick"
        echo "  $0 full"
        exit 1
        ;;

esac
