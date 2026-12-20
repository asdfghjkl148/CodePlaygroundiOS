(function () {
  'use strict';

  var textarea = document.getElementById('code');
  var isIOS = /iPad|iPhone|iPod/.test(navigator.userAgent) ||
    (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);

  var MODES = {
    python: 'python',
    cpp: 'text/x-c++src',
    java: 'text/x-java',
    javascript: 'javascript',
    csharp: 'text/x-csharp'
  };

  // CodeMirror 没加载成功时退化为普通文本框，保证编辑器仍能使用
  if (typeof CodeMirror === 'undefined') {
    textarea.className = 'fallback-editor';
    window.editorBridge = {
      getCode: function () { return textarea.value; },
      setCode: function (code) { textarea.value = code || ''; },
      setLanguage: function () {},
      insertText: function (text) {
        var start = textarea.selectionStart || 0;
        var end = textarea.selectionEnd || 0;
        textarea.value = textarea.value.substring(0, start) + text + textarea.value.substring(end);
        textarea.selectionStart = textarea.selectionEnd = start + text.length;
        textarea.focus();
      },
      focus: function () { textarea.focus(); },
      refresh: function () {}
    };
    return;
  }

  var cm = CodeMirror.fromTextArea(textarea, {
    mode: MODES.python,
    theme: 'playground',
    lineNumbers: true,
    lineWrapping: false,
    indentUnit: 4,
    tabSize: 4,
    indentWithTabs: false,
    smartIndent: true,
    electricChars: false,
    autoCloseBrackets: true,
    matchBrackets: true,
    styleActiveLine: true,
    inputStyle: isIOS ? 'contenteditable' : 'textarea',
    spellcheck: false,
    autocorrect: false,
    autocapitalize: 'off'
  });

  window.editorBridge = {
    getCode: function () {
      return cm.getValue();
    },
    setCode: function (code) {
      cm.setValue(code || '');
      cm.clearHistory();
      cm.setCursor({ line: 0, ch: 0 });
      cm.scrollTo(0, 0);
      setTimeout(function () { cm.refresh(); }, 30);
    },
    setLanguage: function (lang) {
      cm.setOption('mode', MODES[lang] || 'text/plain');
    },
    insertText: function (text) {
      cm.replaceSelection(text);
      cm.focus();
    },
    focus: function () {
      cm.focus();
    },
    refresh: function () {
      cm.refresh();
    }
  };

  // 键盘弹起 / 屏幕旋转后重新测量，避免光标和行号错位
  var refreshTimer = null;
  window.addEventListener('resize', function () {
    if (refreshTimer) { clearTimeout(refreshTimer); }
    refreshTimer = setTimeout(function () {
      cm.refresh();
    }, 180);
  });

  window.addEventListener('orientationchange', function () {
    setTimeout(function () { cm.refresh(); }, 350);
  });

  // 阻止双指缩放和小幅度橡皮筋拖动
  document.addEventListener('gesturestart', function (event) {
    event.preventDefault();
  }, { passive: false });
})();