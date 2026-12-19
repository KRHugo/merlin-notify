# MerlinNotify

**[English](README.md) | [한국어](README.ko.md)**

A lightweight Asuswrt-Merlin addon that sends firmware update notifications to your custom Webhook URL (Slack, Mattermost, Discord, Telegram, or custom HTTP endpoints) whenever a new firmware version is detected.

![MerlinNotify UI Screenshot](docs/screenshot.png)

## Key Features

- **Native Merlin Web UI (`Tools → MerlinNotify`)**: Manage all settings directly from the router admin page. *(In Repeater/AP modes where the Tools menu is unavailable, the tab appears under `Administration → MerlinNotify`.)*
- **Multi-Language UI**: Supports English, Korean, and Japanese, automatically synced with the router's top-bar language selector.
- **Notification Toggle (ON/OFF)**: Enable or pause automatic update notifications anytime while keeping Test Send available.
- **Multiple Request Methods**: Supports `POST (JSON)`, `POST (FORM)`, and `GET (Query String)`.
- **Custom HTTP Headers & Masking**: Add custom headers such as `Authorization` or `X-API-Key` with a toggleable UI masking option.
- **Template Variables**: Automatically injects router model, current firmware version, new version, and timestamp into your payload.
- **Test Send Without Saving**: Test current input values immediately without overwriting saved settings and inspect the HTTP status and response in the Web UI.
- **Easy Update & Safe Uninstall**: Update with a single command, or type `DELETE` to cleanly remove hook scripts, saved settings, Web UI mount, and addon files.

## Prerequisites

- Asuswrt-Merlin firmware with Addon API support
- Under **Administration → System**:
  - `Enable JFFS custom scripts and configs`: **Yes**
  - `Enable SSH`: **LAN only**

## Installation

Connect to your router via SSH and run the following one-line command. The installer automatically downloads `merlin-notify.asp`, registers hook scripts, and mounts the Web UI:

```sh
mkdir -p /jffs/addons/merlin-notify && curl -fsSL "https://raw.githubusercontent.com/KRHugo/merlin-notify/main/merlin-notify.sh" -o /jffs/addons/merlin-notify/merlin-notify.sh && chmod +x /jffs/addons/merlin-notify/merlin-notify.sh && /jffs/addons/merlin-notify/merlin-notify.sh install
```

Hard-refresh (`Ctrl + Shift + R`) the router Web UI and open **Tools → MerlinNotify** (or **Administration → MerlinNotify**).

> **Tip (Local development):** To install/re-register hooks using a locally modified `merlin-notify.asp` without downloading from GitHub, run:
> ```sh
> /jffs/addons/merlin-notify/merlin-notify.sh install --local
> ```

## Update

To update both `merlin-notify.sh` and `merlin-notify.asp` to the latest version:

```sh
/jffs/addons/merlin-notify/merlin-notify.sh update
```

## Template Variables

| Variable | Description | Example |
| --- | --- | --- |
| `{{MODEL}}` | Router model ID | `RT-AX3000` |
| `{{CURRENT}}` | Currently installed firmware | `3004.388.13_2` |
| `{{NEW}}` | Newly detected firmware | `3004.388.14_0` |
| `{{TIME}}` | Notification timestamp | `2026-12-20 01:30:00` |

## Payload Examples

| Platform | Method | Webhook URL Example | Parameters / Payload Example |
| --- | --- | --- | --- |
| **Slack / Mattermost** | `POST (JSON)` | `https://hooks.slack.com/services/...` | `{"text": "[{{MODEL}}] New firmware {{NEW}} available (Current: {{CURRENT}})"}` |
| **Discord** | `POST (JSON)` | `https://discord.com/api/webhooks/...` | `{"content": "[{{MODEL}}] New firmware {{NEW}} available"}` |
| **Telegram** | `POST (FORM)` | `https://api.telegram.org/bot<TOKEN>/sendMessage` | `chat_id=123456789&text=[{{MODEL}}] New firmware {{NEW}} available` |
| **Custom GET Endpoint** | `GET` | `https://my-server.com/notify` | `model={{MODEL}}&ver={{NEW}}` |

## Uninstall

- **Web UI**: Open the **MerlinNotify** tab, type `DELETE` in the Uninstall section, and click **Uninstall Addon**.
- **SSH CLI**:
  ```sh
  /jffs/addons/merlin-notify/merlin-notify.sh uninstall
  ```

## License

[MIT License](LICENSE)
