# VNPT Monitor Core

Lightweight Internet and network-quality monitoring for ImmortalWrt/OpenWrt routers.

**Release baseline:** v5.1.2-STABLE  
**Target:** ImmortalWrt/OpenWrt, BusyBox ash/POSIX shell, uhttpd CGI  
**Status:** Source publication baseline; installation on a clean router has not yet been independently validated.

## Scope

- Internet connectivity and service-quality checks
- Wi-Fi link metrics
- LAN/Wi-Fi uplink selection and reporting
- Dashboard, CGI endpoints and history
- Optional Telegram notifications

## Architecture

Browser → CGI → Collector → Core Libraries → Operating System

## Quick links

- [Installation](docs/INSTALL.md)
- [Configuration](docs/CONFIGURATION.md)
- [Telegram](docs/TELEGRAM.md)
- [Troubleshooting](docs/TROUBLESHOOTING.md)

## Important

Use the example configuration files as templates. Add your own Telegram bot token and chat ID locally on the router. Never commit live tokens, subscription URLs, passwords, router backups, runtime logs, or personal network data.

This repository is the portable project source, not a full router backup. Router firmware, device-specific configuration and optional package dependencies must be prepared separately.

## License

MIT. See [LICENSE](LICENSE).
