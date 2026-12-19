#!/bin/sh
# MerlinNotify - Custom Firmware Update Notifier for Asuswrt-Merlin

ADDON_NAME="MerlinNotify"
ADDON_DIR="/jffs/addons/merlin-notify"
ASP_FILE="${ADDON_DIR}/merlin-notify.asp"
SETTINGS_FILE="/jffs/addons/custom_settings.txt"
LOG_FILE="/tmp/merlin_notify_last.log"
REQ_LOG_FILE="/tmp/merlin_notify_last_req.log"
REPO_URL="https://raw.githubusercontent.com/KRHugo/merlin-notify/main"

. /usr/sbin/helper.sh

get_setting() {
    grep "^$1 " "$SETTINGS_FILE" 2>/dev/null | cut -d' ' -f2-
}

cleanup_ui() {
    for f in /www/user/user*.asp; do
        [ -f "$f" ] || continue
        if grep -q "MerlinNotify - Firmware Update Alert" "$f" 2>/dev/null; then
            rm -f "$f"
        fi
    done

    if [ -f /tmp/menuTree.js ]; then
        sed -i "/tabName: \"${ADDON_NAME}\"/d" /tmp/menuTree.js
    fi
}

download_asp() {
    TMP_ASP="/tmp/merlin-notify.asp.tmp"
    echo "Downloading merlin-notify.asp..."
    if curl -fsSL "${REPO_URL}/merlin-notify.asp" -o "$TMP_ASP" && [ -s "$TMP_ASP" ]; then
        mkdir -p "$ADDON_DIR"
        mv -f "$TMP_ASP" "$ASP_FILE"
        return 0
    else
        rm -f "$TMP_ASP"
        echo "Error: Failed to download merlin-notify.asp from ${REPO_URL}"
        return 1
    fi
}

send_notification() {
    NEW_VER="${1:-TEST_VERSION}"
    MODE="${2:-auto}"
    NOW="$(date '+%Y-%m-%d %H:%M:%S')"

    ENABLED="$(get_setting mn_enabled)"
    [ -z "$ENABLED" ] && ENABLED="1"

    if [ "$MODE" = "auto" ] && [ "$ENABLED" = "0" ]; then
        echo "[${NOW}] Skipped: Notifications are OFF. (Detected: ${NEW_VER})" > "$LOG_FILE"
        logger -t "$ADDON_NAME" "Notification skipped (disabled)."
        exit 0
    fi

    MODEL="$(nvram get productid)"
    CUR_VER="$(nvram get buildno)_$(nvram get extendno)"

    if [ "$MODE" = "test" ] && [ "$(get_setting mn_test_active)" = "1" ]; then
        URL="$(get_setting mn_test_url)"
        METHOD="$(get_setting mn_test_method)"
        HEADERS_B64="$(get_setting mn_test_headers_b64)"
        PAYLOAD_B64="$(get_setting mn_test_payload_b64)"
        MASK_HDR="$(get_setting mn_test_mask)"
        sed -i '/^mn_test_/d' "$SETTINGS_FILE"
    else
        URL="$(get_setting mn_url)"
        METHOD="$(get_setting mn_method)"
        HEADERS_B64="$(get_setting mn_headers_b64)"
        PAYLOAD_B64="$(get_setting mn_payload_b64)"
        MASK_HDR="$(get_setting mn_mask)"
    fi
    [ -z "$MASK_HDR" ] && MASK_HDR="1"

    if [ -z "$URL" ]; then
        echo "[${NOW}] Error: Webhook URL is empty." > "$LOG_FILE"
        echo "[${NOW}] Request aborted: Webhook URL is empty." > "$REQ_LOG_FILE"
        logger -t "$ADDON_NAME" "Webhook URL is empty. Aborted."
        exit 1
    fi

    HDR_CFG="/tmp/mn_headers_$$.cfg"
    : > "$HDR_CFG"
    chmod 600 "$HDR_CFG"

    if [ -n "$HEADERS_B64" ]; then
        printf '%s\n' "$(echo "$HEADERS_B64" | openssl base64 -d -A 2>/dev/null)" | while IFS= read -r line; do
            clean_line="$(printf '%s' "$line" | tr -d '\r')"
            [ -z "$clean_line" ] && continue
            echo "$clean_line" | grep -q ":" || continue
            safe_line="$(printf '%s' "$clean_line" | sed 's/\\/\\\\/g; s/"/\\"/g')"
            echo "header = \"${safe_line}\"" >> "$HDR_CFG"
        done
    fi

    PAYLOAD=""
    if [ -n "$PAYLOAD_B64" ]; then
        PAYLOAD="$(echo "$PAYLOAD_B64" | openssl base64 -d -A 2>/dev/null)"
        PAYLOAD="$(printf '%s' "$PAYLOAD" | sed \
            -e "s|{{MODEL}}|${MODEL}|g" \
            -e "s|{{CURRENT}}|${CUR_VER}|g" \
            -e "s|{{NEW}}|${NEW_VER}|g" \
            -e "s|{{TIME}}|${NOW}|g")"
    fi

    HTTP_METHOD="POST"
    REQ_URL="$URL"
    CONTENT_TYPE=""
    case "$METHOD" in
        json)
            CONTENT_TYPE="Content-Type: application/json"
            ;;
        form)
            CONTENT_TYPE="Content-Type: application/x-www-form-urlencoded"
            ;;
        get)
            HTTP_METHOD="GET"
            SEP="?"
            echo "$URL" | grep -q "?" && SEP="&"
            [ -n "$PAYLOAD" ] && REQ_URL="${URL}${SEP}${PAYLOAD}"
            ;;
        *)
            rm -f "$HDR_CFG"
            echo "[${NOW}] Error: Unknown method ($METHOD)" > "$LOG_FILE"
            exit 1
            ;;
    esac

    {
        echo "[${NOW}] ${HTTP_METHOD} ${REQ_URL}"
        echo "--- Headers ---"
        [ -n "$CONTENT_TYPE" ] && echo "$CONTENT_TYPE"
        if [ -n "$HEADERS_B64" ]; then
            printf '%s\n' "$(echo "$HEADERS_B64" | openssl base64 -d -A 2>/dev/null)" | while IFS= read -r line; do
                clean_line="$(printf '%s' "$line" | tr -d '\r')"
                [ -z "$clean_line" ] && continue
                echo "$clean_line" | grep -q ":" || continue
                if [ "$MASK_HDR" = "1" ]; then
                    hdr_key="$(printf '%s' "$clean_line" | cut -d':' -f1)"
                    echo "${hdr_key}: ••••••••••••"
                else
                    echo "$clean_line"
                fi
            done
        fi
        if [ "$METHOD" != "get" ]; then
            echo "--- Body ---"
            printf '%s\n' "${PAYLOAD:-(empty)}"
        fi
    } > "$REQ_LOG_FILE"

    case "$METHOD" in
        json)
            HTTP_CODE=$(curl -sS -K "$HDR_CFG" -o /tmp/mn_resp.txt -w "%{http_code}" \
                -X POST -H "Content-Type: application/json" \
                -d "$PAYLOAD" "$URL" 2>&1)
            ;;
        form)
            HTTP_CODE=$(curl -sS -K "$HDR_CFG" -o /tmp/mn_resp.txt -w "%{http_code}" \
                -X POST -H "Content-Type: application/x-www-form-urlencoded" \
                --data "$PAYLOAD" "$URL" 2>&1)
            ;;
        get)
            HTTP_CODE=$(curl -sS -G -K "$HDR_CFG" -o /tmp/mn_resp.txt -w "%{http_code}" \
                "$REQ_URL" 2>&1)
            ;;
    esac

    rm -f "$HDR_CFG"

    RESP_BODY="$(head -c 200 /tmp/mn_resp.txt 2>/dev/null)"
    TAG=""
    [ "$MODE" = "test" ] && TAG="[TEST] "
    echo "[${NOW}] ${TAG}Method=${METHOD} | HTTP=${HTTP_CODE} | Resp=${RESP_BODY}" > "$LOG_FILE"
    logger -t "$ADDON_NAME" "${TAG}Notification sent (${METHOD}, HTTP ${HTTP_CODE})"
}

mount_ui() {
    if [ ! -f /tmp/menuTree.js ]; then
        cp /www/require/modules/menuTree.js /tmp/
    fi

    cleanup_ui

    am_get_webui_page "$ASP_FILE"
    if [ "$am_webui_page" = "none" ]; then
        logger -t "$ADDON_NAME" "No free WebUI slot available."
        echo "Error: No free WebUI slot available."
        return 1
    fi

    cp -f "$ASP_FILE" "/www/user/${am_webui_page}"
    ln -sf "$LOG_FILE" "/www/user/merlin_notify_last.log"
    ln -sf "$REQ_LOG_FILE" "/www/user/merlin_notify_last_req.log"

    if grep -q "Tools_OtherSettings.asp" /tmp/menuTree.js; then
        sed -i "/url: \"Tools_OtherSettings.asp\", tabName:/a {url: \"${am_webui_page}\", tabName: \"${ADDON_NAME}\"}," /tmp/menuTree.js
    else
        sed -i "/url: \"Advanced_System_Content.asp\", tabName:/a {url: \"${am_webui_page}\", tabName: \"${ADDON_NAME}\"}," /tmp/menuTree.js
    fi

    umount /www/require/modules/menuTree.js 2>/dev/null
    mount -o bind /tmp/menuTree.js /www/require/modules/menuTree.js
}

install_hooks() {
    mkdir -p "$ADDON_DIR"

    if [ "$1" != "--local" ]; then
        if ! download_asp; then
            if [ -f "$ASP_FILE" ]; then
                echo "Warning: Using existing local merlin-notify.asp."
            else
                echo "Install aborted: merlin-notify.asp not found."
                exit 1
            fi
        fi
    elif [ ! -f "$ASP_FILE" ]; then
        echo "Error: Local merlin-notify.asp not found."
        exit 1
    fi

    for f in /jffs/scripts/services-start /jffs/scripts/service-event /jffs/scripts/update-notification; do
        [ ! -f "$f" ] && echo "#!/bin/sh" > "$f"
        sed -i '/merlin-notify/d' "$f"
    done

    echo "${ADDON_DIR}/merlin-notify.sh mount &" >> /jffs/scripts/services-start
    echo '[ "$2" = "merlin_notify_test" ] && /jffs/addons/merlin-notify/merlin-notify.sh test &' >> /jffs/scripts/service-event
    echo '[ "$2" = "merlin_notify_uninstall" ] && /jffs/addons/merlin-notify/merlin-notify.sh uninstall --confirm DELETE &' >> /jffs/scripts/service-event
    echo '/jffs/addons/merlin-notify/merlin-notify.sh send "$1" &' >> /jffs/scripts/update-notification

    chmod +x /jffs/scripts/services-start /jffs/scripts/service-event /jffs/scripts/update-notification

    mount_ui
    echo "MerlinNotify installed/updated successfully!"
}

update_addon() {
    TMP_SH="/tmp/merlin-notify.sh.tmp"
    echo "Updating MerlinNotify..."
    if curl -fsSL "${REPO_URL}/merlin-notify.sh" -o "$TMP_SH" && [ -s "$TMP_SH" ]; then
        mv -f "$TMP_SH" "${ADDON_DIR}/merlin-notify.sh"
        chmod +x "${ADDON_DIR}/merlin-notify.sh"
        exec "${ADDON_DIR}/merlin-notify.sh" install
    else
        rm -f "$TMP_SH"
        echo "Error: Failed to download latest merlin-notify.sh."
        exit 1
    fi
}

uninstall_addon() {
    CONFIRM=""
    if [ "$1" = "--confirm" ]; then
        CONFIRM="$2"
        sleep 2
    else
        printf "Type DELETE to permanently uninstall MerlinNotify: "
        read -r CONFIRM
    fi

    if [ "$CONFIRM" != "DELETE" ]; then
        echo "Confirmation did not match. Uninstall aborted."
        logger -t "$ADDON_NAME" "Uninstall aborted: invalid confirmation."
        exit 1
    fi

    cleanup_ui
    if [ -f /tmp/menuTree.js ]; then
        umount /www/require/modules/menuTree.js 2>/dev/null
        mount -o bind /tmp/menuTree.js /www/require/modules/menuTree.js
    fi
    rm -f /www/user/merlin_notify_last.log /www/user/merlin_notify_last_req.log "$LOG_FILE" "$REQ_LOG_FILE" /tmp/mn_resp.txt

    for f in /jffs/scripts/services-start /jffs/scripts/service-event /jffs/scripts/update-notification; do
        [ -f "$f" ] && sed -i '/merlin-notify/d' "$f"
    done

    [ -f "$SETTINGS_FILE" ] && sed -i '/^mn_/d' "$SETTINGS_FILE"

    logger -t "$ADDON_NAME" "MerlinNotify has been completely uninstalled."
    echo "MerlinNotify has been completely uninstalled."
    rm -rf "$ADDON_DIR"
}

case "$1" in
    install)   install_hooks "$2" ;;
    update)    update_addon ;;
    mount)     mount_ui ;;
    send)      send_notification "$2" "auto" ;;
    test)      send_notification "TEST_VERSION" "test" ;;
    uninstall) uninstall_addon "$2" "$3" ;;
    *)         echo "Usage: $0 {install [--local]|update|mount|send [version]|test|uninstall}" ;;
esac
