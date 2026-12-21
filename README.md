# Openfin

Openfin is a modular, client-direct **Jellyfin + Seerr** media client built with **Flutter (Dart)** in a Melos monorepo, featuring a **Liquid Glass** Adaptive Master-Detail interface, hot-toggleable runtime modules, and day-one English + French localization.

## Security & Server Requirements

- **Mandatory HTTPS (`https://` only)**: All Jellyfin and Seerr server connections strictly require `https://` TLS transport (enforced by `OpenfinServerUrlValidator` and OS cleartext-traffic blocks). Self-hosted servers must terminate TLS via a reverse proxy (e.g., Caddy, Traefik, Nginx + Let's Encrypt) or **Tailscale HTTPS**; cleartext `http://` connections are rejected.
- **Device-Bound Encrypted Vault**: Passwordless Jellyfin bearer tokens and Seerr session credentials are persisted exclusively in the physical device's OS keyring (`unlocked_this_device`, `synchronizable: false`, isolated Android Keystore namespace, and excluded from cloud/ADB backups).

## Documentation

- [Product Vision](./docs/VISION.md) • [Implementation Roadmap](./docs/ROADMAP.md) • [Build & Deployment Guide](./docs/BUILD.md) • [Architecture Decision Records](./docs/adr/) • [Changelog](./CHANGELOG.md) • [Contributor & Agent Governance](./AGENTS.md)
