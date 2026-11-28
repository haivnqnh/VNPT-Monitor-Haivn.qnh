#!/bin/sh
set -eu

BASE="/overlay/vnpt-monitor"
PKG_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"

fail() { echo "ERROR: $*" >&2; exit 1; }
[ "$(id -u)" = "0" ] || fail "Run as root."
[ -d /etc/init.d ] || fail "This installer requires OpenWrt/ImmortalWrt."

for cmd in sh awk sed grep cut head tail date sleep logger curl ping ip ubus jsonfilter iw nslookup; do
    command -v "$cmd" >/dev/null 2>&1 || fail "Missing dependency: $cmd"
done

# Refuse to overwrite a non-symlink web path or CGI endpoint.
if [ -e /www/vnpt-monitor ] && [ ! -L /www/vnpt-monitor ]; then
    fail "/www/vnpt-monitor exists and is not a symlink; move it aside manually first."
fi
if [ -L /www/vnpt-monitor ]; then
    current="$(readlink /www/vnpt-monitor)"
    [ "$current" = "$BASE/web" ] || fail "/www/vnpt-monitor points elsewhere ($current); refusing to replace it."
fi
for name in dashboard.sh health.sh history.sh service-quality.sh events.sh; do
    path="/www/cgi-bin/$name"
    if [ -e "$path" ] && [ ! -L "$path" ]; then
        fail "$path exists as a regular file; installer will not overwrite it."
    fi
done

mkdir -p "$BASE" "$BASE/config" "$BASE/cache" "$BASE/tmp" "$BASE/history" "$BASE/log" "$BASE/report" "$BASE/run" /www/cgi-bin

# Install code trees; preserve live configuration and user data.
for dir in bin cgi lib web; do
    mkdir -p "$BASE/$dir"
    cp -R "$PKG_DIR/$dir/." "$BASE/$dir/"
done

# Create configs only when absent. Existing user configuration is never overwritten.
[ -f "$BASE/config/config.sh" ] || cp "$PKG_DIR/config/config.sh" "$BASE/config/config.sh"
[ -f "$BASE/config/monitor.conf" ] || cp "$PKG_DIR/config/monitor.conf.example" "$BASE/config/monitor.conf"
[ -f "$BASE/config/service-quality.conf" ] || cp "$PKG_DIR/config/service-quality.conf.example" "$BASE/config/service-quality.conf"
[ -f "$BASE/config/testpath.conf" ] || cp "$PKG_DIR/config/testpath.conf.example" "$BASE/config/testpath.conf"
[ -f "$BASE/config/services.conf" ] || cp "$PKG_DIR/config/services.conf" "$BASE/config/services.conf"

chmod 755 "$BASE"/bin/*.sh "$BASE"/cgi/*.sh
chmod 644 "$BASE"/lib/*.sh "$BASE"/web/* "$BASE"/config/*.conf "$BASE"/config/config.sh
chmod 600 "$BASE/config/monitor.conf" "$BASE/config/service-quality.conf" "$BASE/config/testpath.conf"

# Install init scripts.
cp "$PKG_DIR/init.d/vnpt-monitor" /etc/init.d/vnpt-monitor
cp "$PKG_DIR/init.d/vnpt-telegramd" /etc/init.d/vnpt-telegramd
chmod 755 /etc/init.d/vnpt-monitor /etc/init.d/vnpt-telegramd

# Create only the exact symlinks owned by this package.
[ -L /www/vnpt-monitor ] || ln -s "$BASE/web" /www/vnpt-monitor
for name in dashboard.sh health.sh history.sh service-quality.sh events.sh; do
    target="$BASE/cgi/$name"
    path="/www/cgi-bin/$name"
    if [ -L "$path" ]; then
        current="$(readlink "$path")"
        [ "$current" = "$target" ] || fail "$path points elsewhere ($current); refusing to replace it."
    else
        ln -s "$target" "$path"
    fi
done

/etc/init.d/vnpt-monitor enable
/etc/init.d/vnpt-telegramd enable
/etc/init.d/vnpt-monitor restart
/etc/init.d/vnpt-telegramd restart

echo "VNPT Monitor Core files installed. Review $BASE/config/ before enabling Telegram notifications."
echo "Web UI: http://ROUTER-IP/vnpt-monitor/"
