# MerlinNotify

**[English](README.md) | [한국어](README.ko.md)**

A lightweight Asuswrt-Merlin addon that sends firmware update notifications to your custom Webhook URL (Slack, Mattermost, Discord, Telegram, or custom HTTP endpoints) whenever a new firmware version is detected.

![MerlinNotify UI Screenshot](docs/screenshot.png)

## Key Features

- **Native Merlin Web UI (`Tools → MerlinNotify`)**: Manage all settings directly from the router admin page.
- **Notification Toggle (ON/OFF)**: Enable or pause automatic update notifications anytime while keeping Test Send available.
- **Multiple Request Methods**: Supports `POST (JSON)`, `POST (FORM)`, and `GET (Query String)`.
- **Custom HTTP Headers & Masking**: Add custom headers such as `Authorization` or `X-API-Key` with a toggleable UI masking option.
- **Template Variables**: Automatically injects router model, current firmware version, new version, and timestamp into your payload.
- **Test Send & Result Viewer**: Trigger test notifications directly from the Web UI and inspect the HTTP status and response.
- **Safe Uninstall**: Requires typing `DELETE` to cleanly remove hook scripts, saved settings, Web UI mount, and addon files.

## Prerequisites

- Asuswrt-Merlin firmware with Addon API support
- Under **Administration → System**:
  - `Enable JFFS custom scripts and configs`: **Yes**
  - `Enable SSH`: **LAN only**

## Installation

Connect to your router via SSH and run the following commands (replace `<YOUR_ID>` with your GitHub username):

```sh
mkdir -p /jffs/addons/merlin-notify
curl -fsSL "https://raw.githubusercontent.com/<YOUR_ID>/merlin-notify/main/merlin-notify.sh" -o /jffs/addons/merlin-notify/merlin-notify.sh
curl -fsSL "https://raw.githubusercontent.com/<YOUR_ID>/merlin-notify/main/merlin-notify.asp" -o /jffs/addons/merlin-notify/merlin-notify.asp
chmod +x /jffs/addons/merlin-notify/merlin-notify.sh
/jffs/addons/merlin-notify/merlin-notify.sh install
```

Hard-refresh (`Ctrl + Shift + R`) the router Web UI and open **Tools → MerlinNotify**.

## Template Variables

| Variable | Description | Example |
| --- | --- | --- |
| `{{MODEL}}` | Router model ID | `RT-AX3000` |
| `{{CURRENT}}` | Currently installed firmware | `3004.388.13_0` |
| `{{NEW}}` | Newly detected firmware | `3004.388.14_0` |
| `{{TIME}}` | Notification timestamp | `2026-12-15 00:30:00` |

## Payload Examples

| Platform | Method | Webhook URL Example | Parameters / Payload Example |
| --- | --- | --- | --- |
| **Slack / Mattermost** | `POST (JSON)` | `https://hooks.slack.com/services/...` | `{"text": "[{{MODEL}}] New firmware {{NEW}} available (Current: {{CURRENT}})"}` |
| **Discord** | `POST (JSON)` | `https://discord.com/api/webhooks/...` | `{"content": "[{{MODEL}}] New firmware {{NEW}} available"}` |
| **Telegram** | `POST (FORM)` | `https://api.telegram.org/bot<TOKEN>/sendMessage` | `chat_id=123456789&text=[{{MODEL}}] New firmware {{NEW}} available` |
| **Custom GET Endpoint** | `GET` | `https://my-server.com/notify` | `model={{MODEL}}&ver={{NEW}}` |

## Uninstall

- **Web UI**: Go to **Tools → MerlinNotify**, type `DELETE` in the Uninstall section, and click **Uninstall Addon**.
- **SSH CLI**:
  ```sh
  /jffs/addons/merlin-notify/merlin-notify.sh uninstall
  ```

## License

[MIT License](LICENSE)
