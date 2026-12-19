<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<title>MerlinNotify - Firmware Update Alert</title>
<link rel="stylesheet" href="/index_style.css">
<link rel="stylesheet" href="/form_style.css">
<script src="/js/jquery.js"></script>
<script src="/state.js"></script>
<script src="/general.js"></script>
<script src="/popup.js"></script>
<script>
var custom_settings = <% get_custom_settings(); %>;
var router_lang = "<% nvram_get("preferred_lang"); %>";

// =========================================================
// i18n Language Dictionary (새 언어 추가 시 여기에 객체만 추가)
// =========================================================
var I18N = {
    en: {
        _name: "English",
        title: "MerlinNotify - Firmware Update Alert Settings",
        vars_hint: "Available variables: <b>{{MODEL}}</b>, <b>{{CURRENT}}</b>, <b>{{NEW}}</b>, <b>{{TIME}}</b>",
        lang_label: "Language",
        lang_auto: "Auto (Router)",
        lbl_enabled: "Enable Notifications",
        opt_enabled_on: "ON (Auto-send when new firmware is detected)",
        opt_enabled_off: "OFF (Pause automatic notifications)",
        lbl_url: "Webhook URL",
        lbl_method: "Method",
        opt_method_json: "POST (JSON - application/json)",
        opt_method_form: "POST (FORM - x-www-form-urlencoded)",
        opt_method_get: "GET (Query String)",
        lbl_headers: "Custom HTTP Headers",
        lbl_headers_sub: "(Optional, one per line)",
        lbl_mask_chk: "Mask Authentication Headers (ON: hide values / OFF: view & edit)",
        no_headers: "(No custom headers configured)",
        lbl_payload: "Parameters / Payload",
        default_payload: '{"text": "[{{MODEL}}] New firmware detected: {{NEW}} (Current: {{CURRENT}})"}',
        lbl_last_result: "Last Send Result",
        lbl_last_req: "Last Request",
        lbl_last_req_sub: "(Request Details)",
        loading: "Loading...",
        no_log: "No notification history yet.",
        no_req_log: "No request history yet.",
        btn_save: "Save Settings",
        btn_test: "Test Send",
        msg_saving: "Saving settings...",
        msg_saved: "Settings saved.",
        alert_no_url: "Please enter a Webhook URL to test.",
        msg_testing: "Sending test notification without saving...",
        msg_test_fetching: "Test request sent. Refreshing result...",
        msg_test_done: "Test send completed.",
        uninstall_title: "Uninstall Addon",
        uninstall_desc: "All settings, hook scripts, and Web UI will be permanently deleted. Type <b>DELETE</b> below to proceed.",
        ph_delete: "Type DELETE",
        btn_uninstall: "Uninstall Addon",
        alert_delete_mismatch: "Please type DELETE exactly to confirm uninstallation.",
        msg_uninstalling: "Uninstalling MerlinNotify... Redirecting to the main page shortly."
    },
    ko: {
        _name: "한국어",
        title: "MerlinNotify - 펌웨어 업데이트 알림 설정",
        vars_hint: "사용 가능 변수: <b>{{MODEL}}</b>, <b>{{CURRENT}}</b>, <b>{{NEW}}</b>, <b>{{TIME}}</b>",
        lang_label: "언어",
        lang_auto: "자동 (공유기 설정)",
        lbl_enabled: "알림 발송 활성화",
        opt_enabled_on: "ON (새 펌웨어 감지 시 자동 발송)",
        opt_enabled_off: "OFF (자동 발송 중지)",
        lbl_url: "Webhook URL",
        lbl_method: "전송 방식 (Method)",
        opt_method_json: "POST (JSON - application/json)",
        opt_method_form: "POST (FORM - x-www-form-urlencoded)",
        opt_method_get: "GET (Query String)",
        lbl_headers: "커스텀 HTTP 헤더",
        lbl_headers_sub: "(선택, 한 줄에 하나씩)",
        lbl_mask_chk: "인증 헤더 마스킹 (ON 시 값 숨김 / OFF 시 원문 확인·수정)",
        no_headers: "(설정된 커스텀 헤더 없음)",
        lbl_payload: "전달 파라미터 / 페이로드",
        default_payload: '{"text": "[{{MODEL}}] 새 펌웨어 감지: {{NEW}} (현재: {{CURRENT}})"}',
        lbl_last_result: "최근 발송 결과",
        lbl_last_req: "최근 발송 요청",
        lbl_last_req_sub: "(Request 상세)",
        loading: "로딩 중...",
        no_log: "아직 발송 기록이 없습니다.",
        no_req_log: "아직 발송 요청 기록이 없습니다.",
        btn_save: "설정 저장",
        btn_test: "테스트 발송",
        msg_saving: "설정을 저장하는 중...",
        msg_saved: "설정이 저장되었습니다.",
        alert_no_url: "테스트 발송할 Webhook URL을 입력하세요.",
        msg_testing: "저장 없이 현재 입력값으로 테스트 발송 중...",
        msg_test_fetching: "테스트 발송 요청 완료. 결과를 갱신하는 중...",
        msg_test_done: "테스트 발송이 완료되었습니다.",
        uninstall_title: "애드온 완전 제거 (Uninstall)",
        uninstall_desc: "모든 설정, 훅 스크립트, 웹 UI가 영구적으로 삭제됩니다. 삭제하려면 아래 입력란에 <b>DELETE</b> 를 입력하세요.",
        ph_delete: "DELETE 입력",
        btn_uninstall: "애드온 제거",
        alert_delete_mismatch: "삭제를 진행하려면 입력란에 정확히 DELETE 를 입력하세요.",
        msg_uninstalling: "MerlinNotify 애드온을 삭제 중입니다... 잠시 후 메인 화면으로 이동합니다."
    },
    ja: {
        _name: "日本語",
        title: "MerlinNotify - ファームウェア更新通知設定",
        vars_hint: "使用可能な変数: <b>{{MODEL}}</b>, <b>{{CURRENT}}</b>, <b>{{NEW}}</b>, <b>{{TIME}}</b>",
        lang_label: "言語",
        lang_auto: "自動 (ルーター設定)",
        lbl_enabled: "通知の有効化",
        opt_enabled_on: "ON (新しいファームウェア検出時に自動送信)",
        opt_enabled_off: "OFF (自動送信を一時停止)",
        lbl_url: "Webhook URL",
        lbl_method: "送信方式 (Method)",
        opt_method_json: "POST (JSON - application/json)",
        opt_method_form: "POST (FORM - x-www-form-urlencoded)",
        opt_method_get: "GET (Query String)",
        lbl_headers: "カスタムHTTPヘッダー",
        lbl_headers_sub: "(任意、1行に1つ)",
        lbl_mask_chk: "認証ヘッダーをマスク (ON: 値を非表示 / OFF: 表示・編集)",
        no_headers: "(カスタムヘッダー未設定)",
        lbl_payload: "パラメーター / ペイロード",
        default_payload: '{"text": "[{{MODEL}}] 新しいファームウェアを検出: {{NEW}} (現在: {{CURRENT}})"}',
        lbl_last_result: "最近の送信結果",
        lbl_last_req: "最近のリクエスト",
        lbl_last_req_sub: "(Request詳細)",
        loading: "読み込み中...",
        no_log: "送信履歴はまだありません。",
        no_req_log: "リクエスト履歴はまだありません。",
        btn_save: "設定を保存",
        btn_test: "テスト送信",
        msg_saving: "設定を保存しています...",
        msg_saved: "設定を保存しました。",
        alert_no_url: "テスト送信するWebhook URLを入力してください。",
        msg_testing: "保存せずに現在の入力値でテスト送信中...",
        msg_test_fetching: "テスト送信をリクエストしました。結果を更新しています...",
        msg_test_done: "テスト送信が完了しました。",
        uninstall_title: "アドオンの完全削除 (Uninstall)",
        uninstall_desc: "すべての設定、フックスクリプト、Web UIが完全に削除されます。続行するには下に <b>DELETE</b> と入力してください。",
        ph_delete: "DELETE を入力",
        btn_uninstall: "アドオンを削除",
        alert_delete_mismatch: "削除を確認するには正確に DELETE と入力してください。",
        msg_uninstalling: "MerlinNotifyを削除しています... まもなくメイン画面に移動します。"
    }
};

// Merlin preferred_lang 코드 -> I18N 키 매핑
var MERLIN_LANG_MAP = {
    "EN": "en",
    "KR": "ko",
    "JP": "ja"
};

var currentLang = "en";
var hasLastLog = false;
var hasLastReq = false;

function resolveLang(settingVal) {
    if (settingVal && settingVal !== "auto" && I18N[settingVal]) {
        return settingVal;
    }
    var mapped = MERLIN_LANG_MAP[router_lang];
    return (mapped && I18N[mapped]) ? mapped : "en";
}

function t(key) {
    if (I18N[currentLang] && I18N[currentLang][key] !== undefined) {
        return I18N[currentLang][key];
    }
    if (I18N.en && I18N.en[key] !== undefined) {
        return I18N.en[key];
    }
    return key;
}

function buildLangSelector() {
    var sel = document.getElementById("mn_lang");
    sel.innerHTML = "";

    var optAuto = document.createElement("option");
    optAuto.value = "auto";
    optAuto.setAttribute("data-i18n", "lang_auto");
    optAuto.innerText = t("lang_auto");
    sel.appendChild(optAuto);

    for (var code in I18N) {
        if (I18N.hasOwnProperty(code)) {
            var opt = document.createElement("option");
            opt.value = code;
            opt.innerText = I18N[code]._name || code;
            sel.appendChild(opt);
        }
    }
}

function applyI18n(langSetting) {
    currentLang = resolveLang(langSetting);

    var textNodes = document.querySelectorAll("[data-i18n]");
    for (var i = 0; i < textNodes.length; i++) {
        textNodes[i].innerText = t(textNodes[i].getAttribute("data-i18n"));
    }

    var htmlNodes = document.querySelectorAll("[data-i18n-html]");
    for (var j = 0; j < htmlNodes.length; j++) {
        htmlNodes[j].innerHTML = t(htmlNodes[j].getAttribute("data-i18n-html"));
    }

    var phNodes = document.querySelectorAll("[data-i18n-placeholder]");
    for (var k = 0; k < phNodes.length; k++) {
        phNodes[k].placeholder = t(phNodes[k].getAttribute("data-i18n-placeholder"));
    }

    var valNodes = document.querySelectorAll("[data-i18n-value]");
    for (var m = 0; m < valNodes.length; m++) {
        valNodes[m].value = t(valNodes[m].getAttribute("data-i18n-value"));
    }

    toggleHeaderMask();
    if (!hasLastLog) document.getElementById("last_log").innerText = t("no_log");
    if (!hasLastReq) document.getElementById("last_req").innerText = t("no_req_log");
}

function onLangChange() {
    var selected = document.getElementById("mn_lang").value;
    applyI18n(selected);
}

function b64EncodeUnicode(str) {
    return btoa(unescape(encodeURIComponent(str)));
}
function b64DecodeUnicode(str) {
    try { return decodeURIComponent(escape(atob(str))); } catch (e) { return ""; }
}

function closeLoading() {
    if (typeof hideLoading === "function") {
        try { hideLoading(); } catch (e) {}
    }
    var el = document.getElementById("Loading");
    if (el) el.style.visibility = "hidden";
    var bar = document.getElementById("LoadingBar");
    if (bar) bar.style.visibility = "hidden";
}

function submitToMerlin(settingsObj, actionScript, waitSec, onDone) {
    document.getElementById("amng_custom").value = JSON.stringify(settingsObj);
    document.form.action_script.value = actionScript;
    document.form.action_wait.value = String(waitSec);

    showLoading(waitSec);
    $.ajax({
        url: "/start_apply.htm",
        type: "POST",
        data: $(document.form).serialize(),
        complete: function() {
            setTimeout(function() {
                closeLoading();
                if (typeof onDone === "function") onDone();
            }, (waitSec * 1000) + 200);
        }
    });
}

function maskHeaderText(raw) {
    if (!raw || !raw.trim()) return t("no_headers");
    return raw.split(/\r?\n/).map(function(line) {
        if (!line.trim()) return "";
        var idx = line.indexOf(":");
        if (idx > -1) {
            return line.substring(0, idx + 1) + " ••••••••••••";
        }
        return "••••••••••••";
    }).filter(Boolean).join("\n");
}

function toggleHeaderMask() {
    var isMasked = document.getElementById("mn_mask").checked;
    var ta = document.getElementById("mn_headers");
    var preview = document.getElementById("mn_headers_masked");

    if (isMasked) {
        preview.innerText = maskHeaderText(ta.value);
        ta.style.display = "none";
        preview.style.display = "block";
    } else {
        preview.style.display = "none";
        ta.style.display = "block";
    }
}

function initial() {
    show_menu();

    var pageName = window.location.pathname.replace(/^\//, "");
    document.form.current_page.value = pageName;
    document.form.next_page.value = pageName;

    buildLangSelector();
    var savedLang = custom_settings.mn_lang || "auto";
    document.getElementById("mn_lang").value = savedLang;
    applyI18n(savedLang);

    var enabled = (custom_settings.mn_enabled !== undefined) ? custom_settings.mn_enabled : "1";
    document.getElementById("mn_enabled").value = enabled;

    var masked = (custom_settings.mn_mask !== undefined) ? custom_settings.mn_mask : "1";
    document.getElementById("mn_mask").checked = (masked === "1");

    if (custom_settings.mn_url) document.getElementById("mn_url").value = custom_settings.mn_url;
    if (custom_settings.mn_method) document.getElementById("mn_method").value = custom_settings.mn_method;
    if (custom_settings.mn_headers_b64) {
        document.getElementById("mn_headers").value = b64DecodeUnicode(custom_settings.mn_headers_b64);
    }
    if (custom_settings.mn_payload_b64) {
        document.getElementById("mn_payload").value = b64DecodeUnicode(custom_settings.mn_payload_b64);
    } else {
        document.getElementById("mn_payload").value = t("default_payload");
    }

    toggleHeaderMask();
    loadLastLog();
}

function saveSettings() {
    custom_settings.mn_lang = document.getElementById("mn_lang").value;
    custom_settings.mn_enabled = document.getElementById("mn_enabled").value;
    custom_settings.mn_mask = document.getElementById("mn_mask").checked ? "1" : "0";
    custom_settings.mn_url = document.getElementById("mn_url").value.trim();
    custom_settings.mn_method = document.getElementById("mn_method").value;
    custom_settings.mn_headers_b64 = b64EncodeUnicode(document.getElementById("mn_headers").value.trim());
    custom_settings.mn_payload_b64 = b64EncodeUnicode(document.getElementById("mn_payload").value);

    delete custom_settings.mn_test_active;
    delete custom_settings.mn_test_url;
    delete custom_settings.mn_test_method;
    delete custom_settings.mn_test_headers_b64;
    delete custom_settings.mn_test_payload_b64;
    delete custom_settings.mn_test_mask;

    document.getElementById("status_msg").style.color = "#5ef55e";
    document.getElementById("status_msg").innerText = t("msg_saving");

    submitToMerlin(custom_settings, "", 2, function() {
        document.getElementById("status_msg").innerText = t("msg_saved");
    });
}

function testSendOnly() {
    var testUrl = document.getElementById("mn_url").value.trim();
    if (!testUrl) {
        alert(t("alert_no_url"));
        return;
    }

    var temp_settings = $.extend({}, custom_settings);
    temp_settings.mn_test_active = "1";
    temp_settings.mn_test_url = testUrl;
    temp_settings.mn_test_method = document.getElementById("mn_method").value;
    temp_settings.mn_test_headers_b64 = b64EncodeUnicode(document.getElementById("mn_headers").value.trim());
    temp_settings.mn_test_payload_b64 = b64EncodeUnicode(document.getElementById("mn_payload").value);
    temp_settings.mn_test_mask = document.getElementById("mn_mask").checked ? "1" : "0";

    document.getElementById("status_msg").style.color = "#5ef55e";
    document.getElementById("status_msg").innerText = t("msg_testing");

    submitToMerlin(temp_settings, "start_merlin_notify_test", 2, function() {
        document.getElementById("status_msg").innerText = t("msg_test_fetching");
        setTimeout(function() {
            loadLastLog();
            document.getElementById("status_msg").innerText = t("msg_test_done");
        }, 1500);
    });
}

function uninstallAddon() {
    var confirmVal = document.getElementById("mn_delete_confirm").value.trim();
    if (confirmVal !== "DELETE") {
        alert(t("alert_delete_mismatch"));
        return;
    }

    delete custom_settings.mn_lang;
    delete custom_settings.mn_enabled;
    delete custom_settings.mn_mask;
    delete custom_settings.mn_url;
    delete custom_settings.mn_method;
    delete custom_settings.mn_headers_b64;
    delete custom_settings.mn_payload_b64;
    delete custom_settings.mn_test_active;
    delete custom_settings.mn_test_url;
    delete custom_settings.mn_test_method;
    delete custom_settings.mn_test_headers_b64;
    delete custom_settings.mn_test_payload_b64;
    delete custom_settings.mn_test_mask;

    document.getElementById("status_msg").style.color = "#ff7070";
    document.getElementById("status_msg").innerText = t("msg_uninstalling");

    submitToMerlin(custom_settings, "start_merlin_notify_uninstall", 4, function() {
        window.location.href = "/index.asp";
    });
}

function loadLastLog() {
    var ts = new Date().getTime();
    $.get("/user/merlin_notify_last.log?t=" + ts, function(data) {
        hasLastLog = true;
        document.getElementById("last_log").innerText = data;
    }).fail(function() {
        hasLastLog = false;
        document.getElementById("last_log").innerText = t("no_log");
    });

    $.get("/user/merlin_notify_last_req.log?t=" + ts, function(data) {
        hasLastReq = true;
        document.getElementById("last_req").innerText = data;
    }).fail(function() {
        hasLastReq = false;
        document.getElementById("last_req").innerText = t("no_req_log");
    });
}
</script>
</head>
<body onload="initial();">
<div id="TopBanner"></div>
<div id="Loading" class="popup_bg"></div>
<iframe name="hidden_frame" id="hidden_frame" width="0" height="0" frameborder="0"></iframe>

<form method="post" name="form" action="/start_apply.htm" target="hidden_frame">
<input type="hidden" name="current_page" value="">
<input type="hidden" name="next_page" value="">
<input type="hidden" name="action_mode" value="apply">
<input type="hidden" name="action_script" value="">
<input type="hidden" name="action_wait" value="2">
<input type="hidden" name="amng_custom" id="amng_custom" value="">

<table class="content" align="center" cellpadding="0" cellspacing="0">
<tr>
<td width="17">&nbsp;</td>
<td valign="top" width="202"><div id="mainMenu"></div><div id="subMenu"></div></td>
<td valign="top">
<div id="tabMenu" class="submenuBlock"></div>
<table width="98%" border="0" align="left" cellpadding="0" cellspacing="0">
<tr><td align="left" valign="top">
<table width="760px" border="0" cellpadding="4" cellspacing="0" class="FormTitle">
<tbody>
<tr><td bgcolor="#4D595D" valign="top">
    <div style="display:flex; justify-content:space-between; align-items:center; margin:10px 0 4px 0;">
        <div class="formfonttitle" style="margin:0;" data-i18n="title">MerlinNotify - Firmware Update Alert Settings</div>
        <div style="margin-right:6px;">
            <span style="color:#ccc; font-size:12px; margin-right:4px;" data-i18n="lang_label">Language</span>
            <select id="mn_lang" class="input_option" onchange="onLangChange();"></select>
        </div>
    </div>
    <div style="margin:0 0 15px 5px; color:#ccc;" data-i18n-html="vars_hint">
        Available variables: <b>{{MODEL}}</b>, <b>{{CURRENT}}</b>, <b>{{NEW}}</b>, <b>{{TIME}}</b>
    </div>

    <table width="100%" border="1" align="center" cellpadding="4" cellspacing="0" class="FormTable">
        <tr>
            <th width="25%" data-i18n="lbl_enabled">Enable Notifications</th>
            <td>
                <select id="mn_enabled" class="input_option">
                    <option value="1" data-i18n="opt_enabled_on">ON (Auto-send when new firmware is detected)</option>
                    <option value="0" data-i18n="opt_enabled_off">OFF (Pause automatic notifications)</option>
                </select>
            </td>
        </tr>
        <tr>
            <th data-i18n="lbl_url">Webhook URL</th>
            <td><input type="text" id="mn_url" class="input_32_table" style="width:95%;" placeholder="https://hooks.slack.com/services/..."></td>
        </tr>
        <tr>
            <th data-i18n="lbl_method">Method</th>
            <td>
                <select id="mn_method" class="input_option">
                    <option value="json" data-i18n="opt_method_json">POST (JSON - application/json)</option>
                    <option value="form" data-i18n="opt_method_form">POST (FORM - x-www-form-urlencoded)</option>
                    <option value="get" data-i18n="opt_method_get">GET (Query String)</option>
                </select>
            </td>
        </tr>
        <tr>
            <th>
                <span data-i18n="lbl_headers">Custom HTTP Headers</span><br>
                <span style="font-weight:normal; font-size:11px; color:#ccc;" data-i18n="lbl_headers_sub">(Optional, one per line)</span>
            </th>
            <td>
                <div style="margin-bottom:6px;">
                    <label style="cursor:pointer; color:#ffcc00;">
                        <input type="checkbox" id="mn_mask" onchange="toggleHeaderMask();">
                        <span data-i18n="lbl_mask_chk">Mask Authentication Headers (ON: hide values / OFF: view &amp; edit)</span>
                    </label>
                </div>
                <textarea id="mn_headers" rows="3" style="width:95%; background:#2f3a3e; color:#fff; border:1px solid #666; padding:6px;" placeholder="Authorization: Bearer YOUR_TOKEN&#10;X-API-Key: your-api-key"></textarea>
                <div id="mn_headers_masked" style="display:none; width:95%; min-height:48px; background:#263033; color:#aaa; border:1px dashed #666; padding:6px; white-space:pre-wrap; font-family:monospace;"></div>
            </td>
        </tr>
        <tr>
            <th data-i18n="lbl_payload">Parameters / Payload</th>
            <td>
                <textarea id="mn_payload" rows="5" style="width:95%; background:#2f3a3e; color:#fff; border:1px solid #666; padding:6px;"></textarea>
            </td>
        </tr>
        <tr>
            <th data-i18n="lbl_last_result">Last Send Result</th>
            <td><div id="last_log" style="color:#ffcc00; font-family:monospace; word-break:break-all;" data-i18n="loading">Loading...</div></td>
        </tr>
        <tr>
            <th>
                <span data-i18n="lbl_last_req">Last Request</span><br>
                <span style="font-weight:normal; font-size:11px; color:#ccc;" data-i18n="lbl_last_req_sub">(Request Details)</span>
            </th>
            <td>
                <pre id="last_req" style="margin:0; padding:8px; background:#263033; color:#9ce5ff; border:1px solid #555; font-family:monospace; font-size:11px; white-space:pre-wrap; word-break:break-all; max-height:180px; overflow-y:auto;" data-i18n="loading">Loading...</pre>
            </td>
        </tr>
    </table>

    <div class="apply_gen" style="margin-top:15px;">
        <input type="button" class="button_gen" data-i18n-value="btn_save" value="Save Settings" onclick="saveSettings();">
        <input type="button" class="button_gen" data-i18n-value="btn_test" value="Test Send" onclick="testSendOnly();">
    </div>
    <div id="status_msg" style="text-align:center; color:#5ef55e; margin-top:8px;"></div>

    <div style="margin-top:25px; padding:12px; border:1px solid #a94442; background:#3a2828; border-radius:4px;">
        <div style="color:#ff8080; font-weight:bold; margin-bottom:8px;" data-i18n="uninstall_title">Uninstall Addon</div>
        <div style="color:#ddd; font-size:12px; margin-bottom:10px;" data-i18n-html="uninstall_desc">
            All settings, hook scripts, and Web UI will be permanently deleted. Type <b>DELETE</b> below to proceed.
        </div>
        <input type="text" id="mn_delete_confirm" class="input_15_table" data-i18n-placeholder="ph_delete" placeholder="Type DELETE" style="margin-right:8px;">
        <input type="button" class="button_gen" data-i18n-value="btn_uninstall" value="Uninstall Addon" onclick="uninstallAddon();" style="background:#992b2b; border-color:#c9302c;">
    </div>
</td></tr>
</tbody>
</table>
</td></tr>
</table>
</td>
</tr>
</table>
</form>
<div id="footer"></div>
</body>
</html>