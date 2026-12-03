const api = window.instaling;
const i18n = window.instalingI18n;

const $ = id => document.getElementById(id);

const els = {
    form: $('settings-form'),
    login: $('login'),
    password: $('password'),
    togglePassword: $('toggle-password'),
    envHint: $('env-credentials-hint'),
    savedHint: $('credentials-saved-hint'),
    validChance: $('valid-chance'),
    validChanceValue: $('valid-chance-value'),
    showBrowser: $('show-browser'),
    muteAudio: $('mute-audio'),
    typeMin: $('type-min'),
    typeMax: $('type-max'),
    typoChance: $('typo-chance'),
    typoChanceValue: $('typo-chance-value'),
    pauseChance: $('pause-chance'),
    pauseChanceValue: $('pause-chance-value'),
    thinkMin: $('think-min'),
    thinkMax: $('think-max'),
    reviewMin: $('review-min'),
    reviewMax: $('review-max'),
    reviewCorrectMin: $('review-correct-min'),
    reviewCorrectMax: $('review-correct-max'),
    debug: $('debug'),
    reminderEnabled: $('reminder-enabled'),
    reminderTime: $('reminder-time'),
    reminderRepeat: $('reminder-repeat'),
    reminderWeeklyGoal: $('reminder-weekly-goal'),
    reminderProgress: $('reminder-progress'),
    runInTray: $('run-in-tray'),
    startAtLogin: $('start-at-login'),
    notifySessionFinished: $('notify-session-finished'),
    start: $('start'),
    stop: $('stop'),
    save: $('save'),
    reset: $('reset'),
    openData: $('open-data'),
    openLog: $('open-log'),
    clearLog: $('clear-log'),
    github: $('github-link'),
    openKofi: $('open-kofi'),
    checkUpdates: $('check-updates'),
    footerAuthor: $('footer-author'),
    updateBanner: $('update-banner'),
    updateVersion: $('update-version'),
    updateDownload: $('update-download'),
    updateDismiss: $('update-dismiss'),
    errorModal: $('error-modal'),
    errorModalTitle: $('error-modal-title'),
    errorMessage: $('error-modal-message'),
    errorReadme: $('error-modal-readme'),
    errorClose: $('error-modal-close'),
    openStats: $('open-stats'),
    statsModal: $('stats-modal'),
    statsClose: $('stats-close'),
    statsTabs: Array.from(document.querySelectorAll('.stats-tab')),
    statsNote: $('stats-note'),
    statsSessions: $('stats-sessions'),
    statsAnswers: $('stats-answers'),
    statsCorrect: $('stats-correct'),
    statsWrong: $('stats-wrong'),
    statsPercent: $('stats-percent'),
    statsNew: $('stats-new'),
    statsTime: $('stats-time'),
    statsDays: $('stats-days'),
    log: $('log'),
    autoscroll: $('autoscroll'),
    statusBadge: $('status-badge'),
    statusDot: $('status-dot'),
    phaseText: $('phase-text'),
    answerCount: $('answer-count'),
    correctCount: $('correct-count'),
    wrongCount: $('wrong-count'),
    elapsed: $('elapsed'),
    footerStatus: $('footer-status'),
    footerPath: $('footer-path'),
    footerVersion: $('footer-version'),
    titleVersion: $('title-version'),
    toast: $('toast'),
    titlebar: $('titlebar'),
    winMinimize: $('win-minimize'),
    winMaximize: $('win-maximize'),
    winClose: $('win-close')
};

let appState = null;
let startedAt = null;
let finishedAt = null;
let elapsedTimer = null;
let toastTimer = null;
let busy = false;
let lastLogSeq = 0;
let lastErrorShown = '';
let replayingLogs = false;
let pendingLogs = [];
let statsCache = null;
let statsPeriod = 'week';
let language = 'pl';
let maximized = false;
let envLoginActive = false;
let envPasswordActive = false;
let passwordSavedActive = false;

const README_FAQ_URLS = {
    pl: 'https://github.com/bmonekkk/instaling-bot/blob/master/README.md#-rozwiązywanie-problemów',
    en: 'https://github.com/bmonekkk/instaling-bot/blob/master/README.en.md#-troubleshooting'
};

function tr(key, vars) {
    return i18n.t(language, key, vars);
}

function faqUrl() {
    return README_FAQ_URLS[language] ?? README_FAQ_URLS.pl;
}

function toNumber(input, fallback = 0) {
    const value = Number(input.value);
    return Number.isFinite(value) ? value : fallback;
}

function updateRangeLabels() {
    els.validChanceValue.textContent = `${els.validChance.value}%`;
    els.typoChanceValue.textContent = `${els.typoChance.value}%`;
    els.pauseChanceValue.textContent = `${els.pauseChance.value}%`;
}

function applyLanguage(value) {
    language = i18n.normalizeLanguage(value);
    document.documentElement.lang = language;

    for (const element of document.querySelectorAll('[data-i18n]')) {
        element.textContent = tr(element.dataset.i18n);
    }
    for (const element of document.querySelectorAll('[data-i18n-html]')) {
        element.innerHTML = tr(element.dataset.i18nHtml);
    }
    for (const element of document.querySelectorAll('[data-i18n-title]')) {
        element.title = tr(element.dataset.i18nTitle);
    }
    for (const element of document.querySelectorAll('[data-i18n-placeholder]')) {
        element.placeholder = tr(element.dataset.i18nPlaceholder);
    }
    for (const element of document.querySelectorAll('[data-i18n-aria-label]')) {
        element.setAttribute('aria-label', tr(element.dataset.i18nAriaLabel));
    }
    // The saved-password placeholder is state-dependent, not static i18n.
    if (passwordSavedActive) {
        els.password.placeholder = tr('password.savedPlaceholder');
    }
    for (const button of document.querySelectorAll('[data-lang]')) {
        const active = button.dataset.lang === language;
        button.classList.toggle('active', active);
        button.setAttribute('aria-pressed', String(active));
    }

    els.togglePassword.textContent = els.password.type === 'text' ? tr('password.hide') : tr('password.show');
    els.footerPath.title = tr('footer.dataFolder');
    updateMaximizeButton(maximized);
    updateRangeLabels();

    const empty = els.log.querySelector('.log-empty');
    if (empty) empty.textContent = tr('log.empty');

    if (appState) {
        lastErrorShown = '';
        applyBotState(appState.bot);
    }
    if (statsCache) renderStats(statsPeriod);
    renderWeeklyProgress(statsCache);
}

function fillForm(config) {
    const envLogin = Boolean(config.credentials?.env_login);
    const envPassword = Boolean(config.credentials?.env_password);
    const passwordSaved = Boolean(config.credentials?.password_saved);
    envLoginActive = envLogin;
    envPasswordActive = envPassword;
    passwordSavedActive = passwordSaved && !envPassword;
    els.login.value = config.credentials?.login ?? '';
    // The main process never sends the stored password. An empty field with
    // `password_saved` means "keep the one in the keychain".
    els.password.value = config.credentials?.password ?? '';
    els.password.placeholder = passwordSavedActive
        ? tr('password.savedPlaceholder')
        : tr('password.placeholder');
    els.login.disabled = envLogin;
    els.password.disabled = envPassword;
    els.togglePassword.disabled = envPassword;
    els.envHint.hidden = !(envLogin || envPassword);
    els.savedHint.hidden = !passwordSavedActive || envLogin || envPassword;
    els.validChance.value = String(Math.round((config.valid_chance ?? 0.8) * 100));
    els.showBrowser.checked = config.show_browser !== false;
    els.muteAudio.checked = config.mute_audio !== false;
    els.typeMin.value = String(config.delays?.type_min ?? 90);
    els.typeMax.value = String(config.delays?.type_max ?? 230);
    els.typoChance.value = String(Math.round((config.delays?.typo_chance ?? 0.15) * 100));
    els.pauseChance.value = String(Math.round((config.delays?.type_pause_chance ?? 0.12) * 100));
    els.thinkMin.value = String(config.delays?.think_min ?? 1500);
    els.thinkMax.value = String(config.delays?.think_max ?? 4000);
    els.reviewMin.value = String(config.delays?.review_min ?? 2500);
    els.reviewMax.value = String(config.delays?.review_max ?? 5500);
    els.reviewCorrectMin.value = String(config.delays?.review_correct_min ?? 500);
    els.reviewCorrectMax.value = String(config.delays?.review_correct_max ?? 1200);
    els.debug.checked = Boolean(config.debug);
    els.reminderEnabled.checked = config.reminder?.enabled !== false;
    els.reminderTime.value = config.reminder?.time ?? '17:00';
    els.reminderRepeat.value = String(config.reminder?.repeat_minutes ?? 0);
    if (!els.reminderRepeat.value || ![...els.reminderRepeat.options].some(option => option.value === els.reminderRepeat.value)) {
        els.reminderRepeat.value = '0';
    }
    els.reminderWeeklyGoal.value = String(config.reminder?.weekly_goal ?? 0);
    els.runInTray.checked = Boolean(config.background?.run_in_tray);
    els.startAtLogin.checked = Boolean(config.background?.start_at_login);
    els.notifySessionFinished.checked = config.notifications?.session_finished !== false;
    updateRangeLabels();
}

function collectSettings() {
    return {
        credentials: {
            login: els.login.value.trim(),
            password: els.password.value
        },
        valid_chance: toNumber(els.validChance, 80) / 100,
        show_browser: els.showBrowser.checked,
        mute_audio: els.muteAudio.checked,
        debug: els.debug.checked,
        reminder: {
            enabled: els.reminderEnabled.checked,
            time: els.reminderTime.value || '17:00',
            repeat_minutes: Math.max(0, Math.round(toNumber(els.reminderRepeat, 0))),
            weekly_goal: Math.max(0, Math.min(99, Math.round(toNumber(els.reminderWeeklyGoal, 0))))
        },
        background: {
            run_in_tray: els.runInTray.checked,
            start_at_login: els.startAtLogin.checked
        },
        notifications: {
            session_finished: els.notifySessionFinished.checked
        },
        delays: {
            type_min: Math.max(0, Math.round(toNumber(els.typeMin, 90))),
            type_max: Math.max(0, Math.round(toNumber(els.typeMax, 230))),
            typo_chance: toNumber(els.typoChance, 15) / 100,
            type_pause_chance: toNumber(els.pauseChance, 12) / 100,
            think_min: Math.max(0, Math.round(toNumber(els.thinkMin, 1500))),
            think_max: Math.max(0, Math.round(toNumber(els.thinkMax, 4000))),
            review_min: Math.max(0, Math.round(toNumber(els.reviewMin, 2500))),
            review_max: Math.max(0, Math.round(toNumber(els.reviewMax, 5500))),
            review_correct_min: Math.max(0, Math.round(toNumber(els.reviewCorrectMin, 500))),
            review_correct_max: Math.max(0, Math.round(toNumber(els.reviewCorrectMax, 1200)))
        }
    };
}

function validateCredentials() {
    const passwordMissing = !envPasswordActive && !passwordSavedActive && !els.password.value;
    if ((!envLoginActive && !els.login.value.trim()) || passwordMissing) {
        toast(tr('toast.loginRequired'), true);
        if (!envLoginActive) els.login.focus();
        return false;
    }
    return true;
}

function showToast(message, isError = false) {
    clearTimeout(toastTimer);
    els.toast.textContent = message;
    els.toast.classList.toggle('error', isError);
    els.toast.hidden = false;
    toastTimer = setTimeout(() => {
        els.toast.hidden = true;
    }, isError ? 7000 : 3000);
}

function showErrorModal(title, message, kind = 'error') {
    els.errorModalTitle.textContent = title;
    els.errorMessage.textContent = message;
    els.errorModal.dataset.kind = kind;
    // Offline dialogs should only ask for a connection check — the README FAQ
    // cannot be opened without internet anyway.
    els.errorReadme.hidden = kind === 'offline';
    els.errorModal.hidden = false;
}

function openHelp(url) {
    if (api) api.openExternal(url).catch(error => showToast(error.message || String(error), true));
}

function setBusy(next) {
    busy = next;
    updateButtons();
}

function updateButtons() {
    const running = Boolean(appState?.bot?.running);
    els.start.disabled = busy || running;
    els.stop.disabled = busy || !running;
    els.save.disabled = busy;
    if (els.reset) els.reset.disabled = busy;
}

function statusLabel(status) {
    switch (status) {
        case 'running': return tr('status.running');
        case 'stopping': return tr('status.stopping');
        case 'finished': return tr('status.finished');
        case 'stopped': return tr('status.stopped');
        case 'error': return tr('status.error');
        default: return tr('status.ready');
    }
}

function phaseLabel(bot) {
    if (bot.lastError && !bot.running) return bot.lastError;
    switch (bot.phase) {
        case 'launching': return tr('phase.launching');
        case 'logged-in': return tr('phase.loggedIn');
        case 'running': return bot.lastAnswer?.polish
            ? tr('phase.runningWord', {word: bot.lastAnswer.polish})
            : tr('phase.running');
        case 'stopping': return tr('phase.stopping');
        default: return bot.status === 'finished' ? tr('phase.finished') : tr('phase.ready');
    }
}

function formatDuration(ms) {
    const total = Math.max(0, Math.floor(ms / 1000));
    const hours = Math.floor(total / 3600);
    const minutes = Math.floor((total % 3600) / 60);
    const seconds = total % 60;
    const pad = value => String(value).padStart(2, '0');
    return hours > 0 ? `${pad(hours)}:${pad(minutes)}:${pad(seconds)}` : `${pad(minutes)}:${pad(seconds)}`;
}

function tickElapsed() {
    if (!startedAt) {
        els.elapsed.textContent = '00:00';
        return;
    }
    const end = finishedAt ?? Date.now();
    els.elapsed.textContent = formatDuration(end - startedAt);
}

function scheduleElapsed() {
    if (elapsedTimer) {
        clearInterval(elapsedTimer);
        elapsedTimer = null;
    }
    tickElapsed();
    if (startedAt && !finishedAt) {
        elapsedTimer = setInterval(tickElapsed, 1000);
    }
}

function applyBotState(bot) {
    if (!bot) return;
    els.answerCount.textContent = String(bot.answers ?? 0);
    els.correctCount.textContent = String(bot.correct ?? 0);
    els.wrongCount.textContent = String(bot.wrong ?? 0);

    const status = bot.status ?? 'idle';
    els.statusBadge.textContent = statusLabel(status);
    els.statusBadge.className = `status-badge ${status}`;
    els.statusDot.className = `status-dot ${status}`;
    els.phaseText.textContent = phaseLabel(bot);
    els.phaseText.title = phaseLabel(bot);
    els.footerStatus.textContent = statusLabel(status);

    if ((status === 'error' || (bot.lastError && !bot.running)) && bot.lastError && bot.lastError !== lastErrorShown) {
        lastErrorShown = bot.lastError;
        const offline = navigator.onLine === false
            || /offline|internet|ENOTFOUND|ERR_NAME|ERR_INTERNET|net::/i.test(bot.lastError);
        if (offline) {
            showErrorModal(
                tr('error.offlineTitle'),
                tr('error.offlineLogin', {detail: bot.lastError}),
                'offline'
            );
        } else {
            showErrorModal(
                tr('error.botTitle'),
                tr('error.bot', {detail: bot.lastError}),
                'error'
            );
        }
    }

    startedAt = bot.startedAt ?? null;
    const previousFinishedAt = finishedAt;
    finishedAt = bot.finishedAt ?? null;
    if (finishedAt && finishedAt !== previousFinishedAt) {
        refreshWeeklyProgress();
    }
    scheduleElapsed();
    updateButtons();
}

async function loadState() {
    if (!api) {
        appendLog(tr('log.noBridge'), 'error');
        return;
    }
    try {
        const state = await api.getState();
        appState = state;
        applyLanguage(state.config?.language ?? language);
        fillForm(state.config ?? {});
        applyBotState(state.bot);
        refreshWeeklyProgress();
        const version = state.version ? `v${state.version}` : 'v4.3.3';
        els.titleVersion.textContent = version;
        els.footerVersion.textContent = version;
        document.title = `instaling-bot ${version}`;
        els.footerPath.textContent = state.paths?.data ?? '—';
        els.footerPath.title = state.paths?.data ?? '';

        const buffered = await api.getLogBuffer().catch(() => []);
        lastLogSeq = 0;
        replayingLogs = true;
        for (const entry of Array.isArray(buffered) ? buffered : []) {
            appendLog(entry?.line ?? '', '', entry?.seq ?? 0);
        }
        replayingLogs = false;
        const queued = pendingLogs;
        pendingLogs = [];
        for (const entry of queued) {
            appendLog(entry?.line ?? '', '', entry?.seq ?? 0);
        }

        if (navigator.onLine === false) {
            showErrorModal(
                tr('error.offlineTitle'),
                tr('error.offlineApp'),
                'offline'
            );
        }
    } catch (error) {
        showToast(error.message || String(error), true);
        appendLog(tr('log.loadFailed', {message: error.message || error}), 'error');
    }
}

function showUpdate(info) {
    if (!info?.available) return;
    els.updateVersion.textContent = `v${info.latest}`;
    els.updateBanner.dataset.url = info.url || '';
    els.updateBanner.hidden = false;
}

async function checkForUpdates({silent = false} = {}) {
    if (!api) return;
    try {
        const result = await api.checkUpdates();
        if (result?.available) {
            showUpdate(result);
        } else if (!silent) {
            showToast(result?.error ? tr('toast.updateCheckFailed') : tr('toast.latest'), Boolean(result?.error));
        }
    } catch (error) {
        if (!silent) showToast(error.message || tr('toast.updateCheckFailed'), true);
    }
}

function formatMinutes(ms) {
    const total = Math.max(0, Math.round(Number(ms ?? 0) / 60000));
    if (total < 60) return `${total} min`;
    const hours = Math.floor(total / 60);
    const minutes = total % 60;
    return minutes > 0 ? `${hours} h ${minutes} min` : `${hours} h`;
}

function renderStats(period = statsPeriod) {
    statsPeriod = period;
    const summary = statsCache?.periods?.[period];
    for (const tab of els.statsTabs) {
        const active = tab.dataset.period === period;
        tab.classList.toggle('active', active);
        tab.setAttribute('aria-selected', String(active));
    }
    if (!summary) {
        els.statsNote.textContent = tr('stats.failed');
        return;
    }
    els.statsSessions.textContent = String(summary.sessions ?? 0);
    els.statsAnswers.textContent = String(summary.answers ?? 0);
    els.statsCorrect.textContent = String(summary.correct ?? 0);
    els.statsWrong.textContent = String(summary.wrong ?? 0);
    els.statsPercent.textContent = summary.answers > 0 ? `${summary.percent}%` : '—';
    els.statsNew.textContent = String(summary.newWords ?? 0);
    els.statsTime.textContent = formatMinutes(summary.durationMs);
    els.statsDays.textContent = String(summary.activeDays ?? 0);

    if (summary.sessions === 0) {
        els.statsNote.textContent = tr('stats.noteEmpty');
    } else {
        els.statsNote.textContent = tr('stats.noteRange', {
            from: summary.from,
            to: summary.to,
            avgAnswers: summary.averageAnswers,
            avgMinutes: summary.averageMinutes
        });
    }
}

/** Renders the "X/Y this week" hint from the latest stats payload. */
function renderWeeklyProgress(data = statsCache) {
    if (!els.reminderProgress) return;
    const goal = Math.max(0, Math.round(Number(data?.weekGoal ?? 0)));
    const done = Math.max(0, Math.round(Number(data?.weekSessions ?? 0)));
    if (goal <= 0) {
        els.reminderProgress.hidden = true;
        els.reminderProgress.textContent = '';
        return;
    }
    els.reminderProgress.hidden = false;
    els.reminderProgress.textContent = tr('reminder.weeklyProgress', {done, goal});
}

async function refreshWeeklyProgress() {
    if (!api) return;
    try {
        statsCache = await api.getStats();
        renderWeeklyProgress(statsCache);
    } catch (error) {
        renderWeeklyProgress({weekGoal: 0});
    }
}

async function openStats() {
    if (!api) return;
    els.statsModal.hidden = false;
    els.statsNote.textContent = tr('stats.loading');
    try {
        statsCache = await api.getStats();
        renderStats(statsPeriod);
    } catch (error) {
        els.statsNote.textContent = error.message || tr('stats.failed');
    }
}

async function saveSettings({silent = false} = {}) {
    if (!api) return false;
    if (!validateCredentials()) return false;

    setBusy(true);
    try {
        const result = await api.saveSettings(collectSettings());
        if (result?.config) fillForm(result.config);
        if (result?.state) {
            appState = result.state;
            applyBotState(result.state.bot);
        }
        if (!silent) {
            showToast(appState?.bot?.running
                ? tr('toast.savedRestart')
                : tr('toast.saved'));
        }
        return true;
    } catch (error) {
        showToast(error.message || String(error), true);
        return false;
    } finally {
        setBusy(false);
    }
}

// Default settings used by the "Defaults" button. Credentials and the
// interface language are deliberately left untouched.
function defaultSettings() {
    return {
        credentials: {
            login: els.login.value.trim(),
            password: els.password.value
        },
        valid_chance: 0.8,
        show_browser: true,
        mute_audio: true,
        debug: false,
        reminder: {enabled: true, time: '17:00', repeat_minutes: 0, weekly_goal: 0},
        background: {run_in_tray: false, start_at_login: false},
        notifications: {session_finished: true},
        delays: {
            type_min: 90,
            type_max: 230,
            typo_chance: 0.15,
            type_pause_chance: 0.12,
            click_min: 2000,
            click_max: 4500,
            nav_min: 2000,
            nav_max: 4500
        }
    };
}

async function resetSettings() {
    if (!api || busy) return;
    setBusy(true);
    try {
        const result = await api.saveSettings(defaultSettings());
        if (result?.config) fillForm(result.config);
        if (result?.state) {
            appState = result.state;
            applyBotState(result.state.bot);
        }
        showToast(tr('toast.reset'));
    } catch (error) {
        showToast(error.message || String(error), true);
    } finally {
        setBusy(false);
    }
}

async function startBot() {
    if (!api || busy) return;
    if (navigator.onLine === false) {
        showErrorModal(
            tr('error.offlineTitle'),
            tr('error.offlineStart'),
            'offline'
        );
        return;
    }
    if (!validateCredentials()) return;

    lastErrorShown = '';
    setBusy(true);
    clearLog();
    appendLog(tr('log.starting'), 'dim');
    try {
        const result = await api.startBot(collectSettings());
        if (result && result.ok === false) {
            showToast(result.error || tr('toast.startFailed'), true);
            appendLog(tr('log.startFailed', {message: result.error || tr('toast.startFailed')}), 'error');
        }
    } catch (error) {
        showToast(error.message || String(error), true);
        appendLog(tr('log.startFailed', {message: error.message || error}), 'error');
    } finally {
        setBusy(false);
    }
}

async function stopBot() {
    if (!api || busy) return;
    setBusy(true);
    try {
        const result = await api.stopBot();
        if (result && result.ok === false) {
            showToast(result.error || tr('toast.botNotRunning'), true);
        }
    } catch (error) {
        showToast(error.message || String(error), true);
    } finally {
        setBusy(false);
    }
}

function eraseEmptyState() {
    const empty = els.log.querySelector('.log-empty');
    if (empty) empty.remove();
}

function clearLog() {
    els.log.textContent = '';
    const empty = document.createElement('div');
    empty.className = 'log-empty';
    empty.textContent = tr('log.empty');
    els.log.appendChild(empty);
}

function classifyLogLine(line) {
    const lower = line.toLowerCase();
    if (/\[app\] bot zakończył pracę \(kod 0\)|\[app\] bot finished \(code 0\)/.test(lower)) return 'success';
    if (/error|failed|could not|błąd|nie powiod|fatal|exception|nie znaleziono|brak przeglądarki/.test(lower)) return 'error';
    if (/\[done\]|\[start\]|logged in|session finished|zakończono|thanks for using/.test(lower)) return 'success';
    if (/\[cookie\]|\[stop\]|deliberate|retrying|ostrzeżenie|warning/.test(lower)) return 'warn';
    if (/\[login\]|\[answer\]|\[app\]/.test(lower)) return 'info';
    if (/^https?:\/\//.test(line)) return 'dim';
    return '';
}

function timeString(date = new Date()) {
    const pad = value => String(value).padStart(2, '0');
    return `${pad(date.getHours())}:${pad(date.getMinutes())}:${pad(date.getSeconds())}`;
}

function appendLog(line, forcedClass = '', seq = 0) {
    if (seq) {
        if (seq <= lastLogSeq) return;
        lastLogSeq = seq;
    }
    const clean = String(line ?? '').replace(/\u001b\[[0-9;]*m/g, '').replace(/\r/g, '');
    if (!clean.trim()) return;

    eraseEmptyState();
    const row = document.createElement('div');
    row.className = `log-line ${forcedClass || classifyLogLine(clean)}`.trim();

    const time = document.createElement('span');
    time.className = 'log-time';
    time.textContent = `[${timeString()}] `;

    const text = document.createElement('span');
    text.textContent = clean;

    row.append(time, text);
    els.log.appendChild(row);

    while (els.log.children.length > 2500) {
        els.log.removeChild(els.log.firstElementChild);
    }

    if (els.autoscroll.checked) {
        els.log.scrollTop = els.log.scrollHeight;
    }
}

function updateMaximizeButton(nextMaximized) {
    maximized = Boolean(nextMaximized);
    els.winMaximize.textContent = maximized ? '❐' : '□';
    els.winMaximize.title = tr(maximized ? 'window.restore' : 'window.maximize');
    els.winMaximize.setAttribute('aria-label', tr(maximized ? 'window.restore' : 'window.maximize'));
}

function wireEvents() {
    els.form.addEventListener('submit', event => {
        event.preventDefault();
        saveSettings();
    });

    els.validChance.addEventListener('input', updateRangeLabels);
    els.typoChance.addEventListener('input', updateRangeLabels);
    els.pauseChance.addEventListener('input', updateRangeLabels);

    els.togglePassword.addEventListener('click', () => {
        const showing = els.password.type === 'text';
        els.password.type = showing ? 'password' : 'text';
        els.togglePassword.textContent = tr(showing ? 'password.show' : 'password.hide');
    });

    for (const button of document.querySelectorAll('[data-lang]')) {
        button.addEventListener('click', async () => {
            const next = i18n.normalizeLanguage(button.dataset.lang);
            if (next === language) return;
            applyLanguage(next);
            if (!api) return;
            try {
                await api.setLanguage(next);
            } catch (error) {
                showToast(error.message || String(error), true);
            }
        });
    }

    els.start.addEventListener('click', startBot);
    els.stop.addEventListener('click', stopBot);
    els.reset.addEventListener('click', resetSettings);
    els.openData.addEventListener('click', () => api?.openDataFolder());
    els.openLog.addEventListener('click', async () => {
        if (!api) return;
        try {
            const result = await api.openLogFile();
            if (result) showToast(result, true);
        } catch (error) {
            showToast(error.message || String(error), true);
        }
    });
    els.clearLog.addEventListener('click', () => {
        clearLog();
        api?.clearLogBuffer().catch(() => {});
    });
    els.footerPath.addEventListener('click', () => {
        if (api) api.openDataFolder().catch(error => showToast(error.message || String(error), true));
    });
    els.github.addEventListener('click', () => {
        if (api) api.openExternal('https://github.com/bmonekkk/instaling-bot').catch(error => showToast(error.message || String(error), true));
    });
    els.openKofi.addEventListener('click', () => {
        if (api) api.openExternal('https://ko-fi.com/bmonekkk').catch(error => showToast(error.message || String(error), true));
    });
    els.footerAuthor.addEventListener('click', () => {
        if (api) api.openExternal('https://github.com/bmonekkk').catch(error => showToast(error.message || String(error), true));
    });
    els.checkUpdates.addEventListener('click', () => checkForUpdates());
    els.openStats.addEventListener('click', () => openStats());
    els.statsClose.addEventListener('click', () => {
        els.statsModal.hidden = true;
    });
    for (const tab of els.statsTabs) {
        tab.addEventListener('click', () => renderStats(tab.dataset.period));
    }
    els.updateDownload.addEventListener('click', () => {
        const url = els.updateBanner.dataset.url;
        if (api && url) api.openExternal(url).catch(error => showToast(error.message || String(error), true));
    });
    els.updateDismiss.addEventListener('click', () => {
        els.updateBanner.hidden = true;
    });

    els.errorClose.addEventListener('click', () => {
        els.errorModal.hidden = true;
    });
    els.errorReadme.addEventListener('click', () => openHelp(faqUrl()));
    window.addEventListener('offline', () => {
        showErrorModal(
            tr('error.offlineTitle'),
            tr('error.offlineLost'),
            'offline'
        );
    });
    window.addEventListener('online', () => {
        showToast(tr('toast.online'));
    });

    els.winMinimize.addEventListener('click', () => api?.minimizeWindow());
    els.winMaximize.addEventListener('click', async () => {
        if (!api) return;
        const maximized = await api.toggleMaximize();
        updateMaximizeButton(Boolean(maximized));
    });
    els.winClose.addEventListener('click', () => api?.closeWindow());

    els.titlebar.addEventListener('dblclick', async event => {
        if (event.target.closest('.window-controls')) return;
        if (!api) return;
        const maximized = await api.toggleMaximize();
        updateMaximizeButton(Boolean(maximized));
    });

    document.addEventListener('keydown', event => {
        if (event.key === 'Escape' && !els.statsModal.hidden) {
            els.statsModal.hidden = true;
            return;
        }
        if ((event.ctrlKey || event.metaKey) && event.key.toLowerCase() === 's') {
            event.preventDefault();
            saveSettings();
        }
    });

    if (api) {
        api.onLog(({line, seq}) => {
            if (replayingLogs) {
                pendingLogs.push({line, seq});
                return;
            }
            appendLog(line, '', seq);
        });
        api.onStatus(state => {
            appState = state;
            applyBotState(state.bot);
        });
        api.onClearLog(() => {
            clearLog();
            lastErrorShown = '';
        });
        api.onMaximized(updateMaximizeButton);
        api.onUpdateAvailable(showUpdate);
        api.onReminder(() => showToast(tr('toast.reminder')));
        api.isMaximized().then(updateMaximizeButton).catch(() => {});
    }
}

clearLog();
wireEvents();
updateRangeLabels();
loadState().then(() => checkForUpdates({silent: true}));
