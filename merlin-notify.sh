#!/bin/sh
# MerlinNotify - Custom Firmware Update Notifier for Asuswrt-Merlin

ADDON_NAME="MerlinNotify"
ADDON_DIR="/jffs/addons/merlin-notify"
ASP_FILE="${ADDON_DIR}/merlin-notify.asp"
SETTINGS_FILE="/jffs/addons/custom_settings.txt"
LOG_FILE="/tmp/merlin_notify_last.log"

. /usr/sbin/helper.sh

get_setting() {
    grep "^$1 " "$SETTINGS_FILE" 2>/dev/null | cut -d' ' -f2-
}

send_notification() {
    NEW_VER="${1:-TEST_VERSION}"
    MODE="${2:-auto}"
    NOW="$(date '+%Y-%m-%d %H:%M:%S')"

    ENABLED="$(get_setting mn_enabled)"
    [ -z "$ENABLED" ] && ENABLED="1"

    # 자동 알림 발송 시 OFF 상태면 전송 생략
    if [ "$MODE" = "auto" ] && [ "$ENABLED" = "0" ]; then
        echo "[${NOW}] Skipped: 알림 발송 기능이 OFF 상태입니다. (감지 버전: ${NEW_VER})" > "$LOG_FILE"
        logger -t "$ADDON_NAME" "Notification skipped (disabled)."
        exit 0
    fi

    MODEL="$(nvram get productid)"
    CUR_VER="$(nvram get buildno)_$(nvram get extendno)"
    URL="$(get_setting mn_url)"
    METHOD="$(get_setting mn_method)"
    HEADERS_B64="$(get_setting mn_headers_b64)"
    PAYLOAD_B64="$(get_setting mn_payload_b64)"

    if [ -z "$URL" ]; then
        echo "[${NOW}] Error: Webhook URL is empty." > "$LOG_FILE"
        logger -t "$ADDON_NAME" "Webhook URL is empty. Aborted."
        exit 1
    fi

    # 커스텀 헤더용 임시 curl 설정 파일 생성 (권한 600)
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

    # Base64 디코딩 및 변수 치환
    PAYLOAD=""
    if [ -n "$PAYLOAD_B64" ]; then
        PAYLOAD="$(echo "$PAYLOAD_B64" | openssl base64 -d -A 2>/dev/null)"
        PAYLOAD="$(printf '%s' "$PAYLOAD" | sed \
            -e "s|{{MODEL}}|${MODEL}|g" \
            -e "s|{{CURRENT}}|${CUR_VER}|g" \
            -e "s|{{NEW}}|${NEW_VER}|g" \
            -e "s|{{TIME}}|${NOW}|g")"
    fi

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
            SEP="?"
            echo "$URL" | grep -q "?" && SEP="&"
            TARGET_URL="${URL}"
            [ -n "$PAYLOAD" ] && TARGET_URL="${URL}${SEP}${PAYLOAD}"
            HTTP_CODE=$(curl -sS -G -K "$HDR_CFG" -o /tmp/mn_resp.txt -w "%{http_code}" \
                "$TARGET_URL" 2>&1)
            ;;
        *)
            rm -f "$HDR_CFG"
            echo "[${NOW}] Error: Unknown method ($METHOD)" > "$LOG_FILE"
            exit 1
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
    am_get_webui_page "$ASP_FILE"
    if [ "$am_webui_page" = "none" ]; then
        logger -t "$ADDON_NAME" "No free WebUI slot available."
        return 1
    fi

    cp -f "$ASP_FILE" "/www/user/${am_webui_page}"
    ln -sf "$LOG_FILE" "/www/user/merlin_notify_last.log"

    if [ ! -f /tmp/menuTree.js ]; then
        cp /www/require/modules/menuTree.js /tmp/
        mount -o bind /tmp/menuTree.js /www/require/modules/menuTree.js
    fi

    if ! grep -q "$am_webui_page" /tmp/menuTree.js; then
        sed -i "/{url: \"javascript:var helpwindow=window.open('\/ext\/shared-jy\/redirect.htm')/i {url: \"${am_webui_page}\", tabName: \"${ADDON_NAME}\"}," /tmp/menuTree.js 2>/dev/null || \
        sed -i "/tabName: \"Addons\"/a {url: \"${am_webui_page}\", tabName: \"${ADDON_NAME}\"}," /tmp/menuTree.js
    fi
}

install_hooks() {
    # 기존 훅 정리 후 재등록 (업데이트 시 중복 방지)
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
    echo "MerlinNotify 설치/업데이트 완료!"
}

uninstall_addon() {
    CONFIRM=""
    if [ "$1" = "--confirm" ]; then
        CONFIRM="$2"
        sleep 2
    else
        printf "MerlinNotify 애드온을 완전히 삭제하려면 DELETE 를 입력하세요: "
        read -r CONFIRM
    fi

    if [ "$CONFIRM" != "DELETE" ]; then
        echo "확인 문구가 일치하지 않아 삭제를 취소했습니다."
        logger -t "$ADDON_NAME" "Uninstall aborted: invalid confirmation."
        exit 1
    fi

    # 1. 웹 UI 페이지 및 메뉴 트리 제거
    am_get_webui_page "$ASP_FILE"
    if [ "$am_webui_page" != "none" ] && [ -n "$am_webui_page" ]; then
        rm -f "/www/user/${am_webui_page}"
        [ -f /tmp/menuTree.js ] && sed -i "/${am_webui_page}/d" /tmp/menuTree.js
    fi
    rm -f /www/user/merlin_notify_last.log "$LOG_FILE" /tmp/mn_resp.txt

    # 2. 시스템 훅 스크립트에서 관련 라인 제거
    for f in /jffs/scripts/services-start /jffs/scripts/service-event /jffs/scripts/update-notification; do
        [ -f "$f" ] && sed -i '/merlin-notify/d' "$f"
    done

    # 3. 저장된 설정값 제거
    [ -f "$SETTINGS_FILE" ] && sed -i '/^mn_/d' "$SETTINGS_FILE"

    # 4. 애드온 디렉토리 삭제
    logger -t "$ADDON_NAME" "MerlinNotify has been completely uninstalled."
    echo "MerlinNotify 애드온이 완전히 삭제되었습니다."
    rm -rf "$ADDON_DIR"
}

case "$1" in
    install)   install_hooks ;;
    mount)     mount_ui ;;
    send)      send_notification "$2" "auto" ;;
    test)      send_notification "TEST_VERSION" "test" ;;
    uninstall) uninstall_addon "$2" "$3" ;;
    *)         echo "Usage: $0 {install|mount|send [version]|test|uninstall}" ;;
esac
