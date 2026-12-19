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
    if (!raw || !raw.trim()) return "(설정된 커스텀 헤더 없음)";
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
        document.getElementById("mn_payload").value = '{"text": "[{{MODEL}}] 새 펌웨어 감지: {{NEW}} (현재: {{CURRENT}})"}';
    }

    toggleHeaderMask();
    loadLastLog();
}

function saveSettings() {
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
    document.getElementById("status_msg").innerText = "설정을 저장하는 중...";

    submitToMerlin(custom_settings, "", 2, function() {
        document.getElementById("status_msg").innerText = "설정이 저장되었습니다.";
    });
}

function testSendOnly() {
    var testUrl = document.getElementById("mn_url").value.trim();
    if (!testUrl) {
        alert("테스트 발송할 Webhook URL을 입력하세요.");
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
    document.getElementById("status_msg").innerText = "저장 없이 현재 입력값으로 테스트 발송 중...";

    submitToMerlin(temp_settings, "start_merlin_notify_test", 2, function() {
        document.getElementById("status_msg").innerText = "테스트 발송 요청 완료. 결과를 갱신하는 중...";
        setTimeout(function() {
            loadLastLog();
            document.getElementById("status_msg").innerText = "테스트 발송이 완료되었습니다.";
        }, 1500);
    });
}

function uninstallAddon() {
    var confirmVal = document.getElementById("mn_delete_confirm").value.trim();
    if (confirmVal !== "DELETE") {
        alert("삭제를 진행하려면 입력란에 정확히 DELETE 를 입력하세요.");
        return;
    }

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
    document.getElementById("status_msg").innerText = "MerlinNotify 애드온을 삭제 중입니다... 잠시 후 메인 화면으로 이동합니다.";

    submitToMerlin(custom_settings, "start_merlin_notify_uninstall", 4, function() {
        window.location.href = "/index.asp";
    });
}

function loadLastLog() {
    var ts = new Date().getTime();
    $.get("/user/merlin_notify_last.log?t=" + ts, function(data) {
        document.getElementById("last_log").innerText = data;
    }).fail(function() {
        document.getElementById("last_log").innerText = "아직 발송 기록이 없습니다.";
    });

    $.get("/user/merlin_notify_last_req.log?t=" + ts, function(data) {
        document.getElementById("last_req").innerText = data;
    }).fail(function() {
        document.getElementById("last_req").innerText = "아직 발송 요청 기록이 없습니다.";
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
    <div class="formfonttitle" style="margin:10px 0;">MerlinNotify - 펌웨어 업데이트 알림 설정</div>
    <div style="margin:0 0 15px 5px; color:#ccc;">
        사용 가능 변수: <b>{{MODEL}}</b>, <b>{{CURRENT}}</b>, <b>{{NEW}}</b>, <b>{{TIME}}</b>
    </div>

    <table width="100%" border="1" align="center" cellpadding="4" cellspacing="0" class="FormTable">
        <tr>
            <th width="25%">알림 발송 활성화</th>
            <td>
                <select id="mn_enabled" class="input_option">
                    <option value="1">ON (새 펌웨어 감지 시 자동 발송)</option>
                    <option value="0">OFF (자동 발송 중지)</option>
                </select>
            </td>
        </tr>
        <tr>
            <th>Webhook URL</th>
            <td><input type="text" id="mn_url" class="input_32_table" style="width:95%;" placeholder="https://hooks.slack.com/services/..."></td>
        </tr>
        <tr>
            <th>전송 방식 (Method)</th>
            <td>
                <select id="mn_method" class="input_option">
                    <option value="json">POST (JSON - application/json)</option>
                    <option value="form">POST (FORM - x-www-form-urlencoded)</option>
                    <option value="get">GET (Query String)</option>
                </select>
            </td>
        </tr>
        <tr>
            <th>커스텀 HTTP 헤더<br><span style="font-weight:normal; font-size:11px; color:#ccc;">(선택, 한 줄에 하나씩)</span></th>
            <td>
                <div style="margin-bottom:6px;">
                    <label style="cursor:pointer; color:#ffcc00;">
                        <input type="checkbox" id="mn_mask" onchange="toggleHeaderMask();">
                        인증 헤더 마스킹 (ON 시 값 숨김 / OFF 시 원문 확인·수정)
                    </label>
                </div>
                <textarea id="mn_headers" rows="3" style="width:95%; background:#2f3a3e; color:#fff; border:1px solid #666; padding:6px;" placeholder="Authorization: Bearer YOUR_TOKEN&#10;X-API-Key: your-api-key"></textarea>
                <div id="mn_headers_masked" style="display:none; width:95%; min-height:48px; background:#263033; color:#aaa; border:1px dashed #666; padding:6px; white-space:pre-wrap; font-family:monospace;"></div>
            </td>
        </tr>
        <tr>
            <th>전달 파라미터 / 페이로드</th>
            <td>
                <textarea id="mn_payload" rows="5" style="width:95%; background:#2f3a3e; color:#fff; border:1px solid #666; padding:6px;"></textarea>
            </td>
        </tr>
        <tr>
            <th>최근 발송 결과</th>
            <td><div id="last_log" style="color:#ffcc00; font-family:monospace; word-break:break-all;">로딩 중...</div></td>
        </tr>
        <tr>
            <th>최근 발송 요청<br><span style="font-weight:normal; font-size:11px; color:#ccc;">(Request 상세)</span></th>
            <td>
                <pre id="last_req" style="margin:0; padding:8px; background:#263033; color:#9ce5ff; border:1px solid #555; font-family:monospace; font-size:11px; white-space:pre-wrap; word-break:break-all; max-height:180px; overflow-y:auto;">로딩 중...</pre>
            </td>
        </tr>
    </table>

    <div class="apply_gen" style="margin-top:15px;">
        <input type="button" class="button_gen" value="설정 저장" onclick="saveSettings();">
        <input type="button" class="button_gen" value="테스트 발송" onclick="testSendOnly();">
    </div>
    <div id="status_msg" style="text-align:center; color:#5ef55e; margin-top:8px;"></div>

    <div style="margin-top:25px; padding:12px; border:1px solid #a94442; background:#3a2828; border-radius:4px;">
        <div style="color:#ff8080; font-weight:bold; margin-bottom:8px;">애드온 완전 제거 (Uninstall)</div>
        <div style="color:#ddd; font-size:12px; margin-bottom:10px;">
            모든 설정, 훅 스크립트, 웹 UI가 영구적으로 삭제됩니다. 삭제하려면 아래 입력란에 <b>DELETE</b> 를 입력하세요.
        </div>
        <input type="text" id="mn_delete_confirm" class="input_15_table" placeholder="DELETE 입력" style="margin-right:8px;">
        <input type="button" class="button_gen" value="애드온 제거" onclick="uninstallAddon();" style="background:#992b2b; border-color:#c9302c;">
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