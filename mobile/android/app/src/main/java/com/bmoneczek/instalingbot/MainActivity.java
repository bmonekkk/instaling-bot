package com.bmoneczek.instalingbot;

import android.Manifest;
import android.app.Activity;
import android.app.AlarmManager;
import android.app.AlertDialog;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.TimePickerDialog;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.content.res.ColorStateList;
import android.graphics.Color;
import android.graphics.Insets;
import android.graphics.Typeface;
import android.graphics.drawable.Drawable;
import android.graphics.drawable.GradientDrawable;
import android.graphics.drawable.StateListDrawable;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.text.InputType;
import android.text.TextUtils;
import android.view.Gravity;
import android.view.View;
import android.view.WindowInsets;
import android.view.WindowInsetsController;
import android.view.WindowManager;
import android.view.inputmethod.EditorInfo;
import android.view.inputmethod.InputMethodManager;
import android.webkit.CookieManager;
import android.webkit.JavascriptInterface;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.webkit.WebResourceRequest;
import android.widget.ArrayAdapter;
import android.widget.AdapterView;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.Spinner;
import android.widget.TextView;
import android.widget.Toast;

import org.json.JSONObject;

import java.io.BufferedReader;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.net.HttpURLConnection;
import java.net.URI;
import java.net.URL;
import java.util.Calendar;
import java.util.concurrent.Executors;

public class MainActivity extends Activity {

    private static final String START_URL = "https://instaling.pl/";
    private static final String RELEASES_URL = "https://github.com/bmonekkk/instaling-bot/releases/latest";
    private static final String KOFI_URL = "https://ko-fi.com/bmonekkk";
    private static final String API_URL = "https://api.github.com/repos/bmonekkk/instaling-bot/releases/latest";
    private static final int NOTIFICATION_PERMISSION = 41;
    private static final int DEFAULT_REMINDER_HOUR = 17;
    private static final int DEFAULT_REMINDER_MINUTE = 0;

    // Classic theme shared with the desktop window, website and userscript.
    private static final int C_WINDOW = 0xFFC0C0C0;
    private static final int C_WINDOW_LIGHT = 0xFFDFDFDF;
    private static final int C_WINDOW_DARK = 0xFF808080;
    private static final int C_WINDOW_DARKER = 0xFF404040;
    private static final int C_TITLE_1 = 0xFF000080;
    private static final int C_TITLE_2 = 0xFF1084D0;
    private static final int C_INK = 0xFF000000;
    private static final int C_MUTED = 0xFF4A4A4A;
    private static final int C_GREEN = 0xFF006400;
    private static final int C_RED = 0xFF800000;

    private WebView webView;
    private TextView statusView;
    private TextView countsView;
    private TextView statsView;
    private Button startButton;
    private Button stopButton;
    private Button languageButton;
    private Button reminderButton;
    private Button settingsButton;
    private Button statsButton;
    private Button kofiButton;
    private Button updateButton;
    private SharedPreferences prefs;
    private boolean pendingStart = false;
    private boolean pageReady = false;
    private String language = "pl";
    private volatile String bridgeToken = "";
    private String lastStatus = "idle";
    private boolean lastRunning = false;
    private int answers = 0;
    private int correct = 0;

    private static final String[][] LABELS = {
            // pl
            {"Start", "Stop", "Gotowy", "Uruchamianie...", "Pracuj\u0119...", "Zatrzymywanie...",
                    "Sesja zako\u0144czona", "B\u0142\u0105d", "Zatrzymano", "Codzienne przypomnienie",
                    "W\u0142\u0105cz przypomnienie", "Wy\u0142\u0105cz przypomnienie", "Aktualizacja",
                    "Ustawienia sesji", "Poprawno\u015b\u0107 odpowiedzi (%)", "Powtarzaj przypomnienie",
                    "Zapisz", "Anuluj", "Godzina przypomnienia", "Zapisano ustawienia",
                    "Humanizacja pisania", "Pauza po klikni\u0119ciu min (ms)",
                    "Pauza po klikni\u0119ciu max (ms)", "Op\u00f3\u017anienie liter min (ms)",
                    "Op\u00f3\u017anienie liter max (ms)", "Szansa na liter\u00f3wk\u0119 (%)",
                    "Szansa na pauz\u0119 (%)", "Raz dziennie", "Co 15 minut", "Co 30 minut",
                    "Co godzin\u0119", "Co 2 godziny", "Co 3 godziny",
                    "Szybko\u015b\u0107 klikania przycisk\u00f3w min (ms)",
                    "Szybko\u015b\u0107 klikania przycisk\u00f3w max (ms)", "Przywr\u00f3\u0107 domy\u015blne",
                    "Przywr\u00f3cono ustawienia domy\u015blne", "Statystyki", "Tydzie\u0144",
                    "Miesi\u0105c", "Rok", "Wszystko", "Okres", "Sesje", "Odpowiedzi", "Dobrze",
                    "B\u0142\u0119dnie", "Skuteczno\u015b\u0107", "Nowe s\u0142\u00f3wka", "Czas \u0142\u0105cznie",
                    "Aktywne dni", "Brak danych dla wybranego okresu.", "Zamknij",
                    "Pauza przed pisaniem min (ms)", "Pauza przed pisaniem max (ms)",
                    "Pauza po b\u0142\u0119dzie min (ms)", "Pauza po b\u0142\u0119dzie max (ms)",
                    "Pauza po poprawnej min (ms)", "Pauza po poprawnej max (ms)",
                    "Wesprzyj na Ko-fi", "Tygodniowy cel sesji",
                    "Nie wygaszaj ekranu podczas sesji"},
            // en
            {"Start", "Stop", "Ready", "Starting...", "Working...", "Stopping...",
                    "Session finished", "Error", "Stopped", "Daily reminder",
                    "Enable reminder", "Disable reminder", "Update",
                    "Session settings", "Answer accuracy (%)", "Repeat reminder",
                    "Save", "Cancel", "Reminder time", "Settings saved",
                    "Typing humanization", "Min delay after a click (ms)",
                    "Max delay after a click (ms)", "Min letter delay (ms)",
                    "Max letter delay (ms)", "Typo chance (%)",
                    "Pause chance (%)", "Once a day", "Every 15 minutes", "Every 30 minutes",
                    "Every hour", "Every 2 hours", "Every 3 hours",
                    "Min button click speed (ms)", "Max button click speed (ms)",
                    "Restore defaults", "Defaults restored", "Statistics", "Week",
                    "Month", "Year", "All time", "Period", "Sessions", "Answers", "Correct",
                    "Wrong", "Accuracy", "New words", "Total time", "Active days",
                    "No data for the selected period.", "Close",
                    "Min pause before typing (ms)", "Max pause before typing (ms)",
                    "Min pause after a mistake (ms)", "Max pause after a mistake (ms)",
                    "Min pause after a correct answer (ms)", "Max pause after a correct answer (ms)",
                    "Support on Ko-fi", "Weekly session goal",
                    "Keep screen on during session"}
    };
    // Label indexes beyond the original block, appended so the older indices stay put.
    private static final int L_NAV_MIN = 33;
    private static final int L_NAV_MAX = 34;
    private static final int L_RESET = 35;
    private static final int L_RESET_DONE = 36;
    private static final int L_STATS = 37;
    private static final int L_WEEK = 38;
    private static final int L_MONTH = 39;
    private static final int L_YEAR = 40;
    private static final int L_ALL = 41;
    private static final int L_PERIOD = 42;
    private static final int L_SESSIONS = 43;
    private static final int L_ANSWERS = 44;
    private static final int L_CORRECT = 45;
    private static final int L_WRONG = 46;
    private static final int L_PERCENT = 47;
    private static final int L_NEW_WORDS = 48;
    private static final int L_TOTAL_TIME = 49;
    private static final int L_ACTIVE_DAYS = 50;
    private static final int L_NO_DATA = 51;
    private static final int L_CLOSE = 52;
    private static final int L_THINK_MIN = 53;
    private static final int L_THINK_MAX = 54;
    private static final int L_REVIEW_MIN = 55;
    private static final int L_REVIEW_MAX = 56;
    private static final int L_REVIEW_CORRECT_MIN = 57;
    private static final int L_REVIEW_CORRECT_MAX = 58;
    private static final int L_KOFI = 59;
    private static final int L_WEEKLY_GOAL = 60;
    private static final int L_KEEP_SCREEN = 61;
    // Repeat choices in minutes, matching the desktop select.
    private static final int[] REPEAT_MINUTES = {0, 15, 30, 60, 120, 180};

    private String label(int index) {
        return LABELS["en".equals(language) ? 1 : 0][index];
    }

    private String statusLabel(String status) {
        switch (status) {
            case "starting": return label(3);
            case "running": return label(4);
            case "stopping": return label(5);
            case "finished": return label(6);
            case "error": return label(7);
            case "stopped": return label(8);
            default: return label(2);
        }
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        prefs = getSharedPreferences("instaling-bot", MODE_PRIVATE);
        language = "en".equals(prefs.getString("language", "pl")) ? "en" : "pl";
        createNotificationChannel();
        buildUi();
        configureWebView();
        scheduleReminderIfEnabled();
        checkForUpdate();
        handleIntent(getIntent());
    }

    private void buildUi() {
        // Classic window frame: a gray shell with a 2 px black outline, and the
        // real content inset by that same 2 px so no child view covers the
        // frame and pokes out to the screen edge.
        FrameLayout shell = new FrameLayout(this);
        // The shell paints the navy title-bar gradient so the status-bar strip
        // above the content continues it, just like the iOS build. The 2 px
        // outline is drawn on top of the gradient.
        GradientDrawable frame = new GradientDrawable(
                GradientDrawable.Orientation.LEFT_RIGHT, new int[]{C_TITLE_1, C_TITLE_2});
        frame.setStroke(dp(2), C_INK);
        shell.setBackground(frame);

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(C_WINDOW);
        int frameInset = dp(2);
        FrameLayout.LayoutParams rootParams = new FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT);
        rootParams.setMargins(frameInset, frameInset, frameInset, frameInset);
        shell.addView(root, rootParams);

        // Classic navy title bar: wordmark on the left, small beveled controls
        // on the right, exactly like the desktop window chrome.
        LinearLayout titleBar = new LinearLayout(this);
        titleBar.setOrientation(LinearLayout.HORIZONTAL);
        titleBar.setGravity(Gravity.CENTER_VERTICAL);
        titleBar.setPadding(dp(8), dp(7), dp(6), dp(7));
        titleBar.setBackground(new GradientDrawable(
                GradientDrawable.Orientation.LEFT_RIGHT, new int[]{C_TITLE_1, C_TITLE_2}));

        TextView title = new TextView(this);
        title.setText("instaling-bot");
        title.setTextColor(Color.WHITE);
        title.setTextSize(13);
        title.setTypeface(classicTypeface(Typeface.BOLD));
        title.setShadowLayer(1f, 1f, 1f, 0x59000000);
        title.setSingleLine(true);
        title.setEllipsize(TextUtils.TruncateAt.END);
        title.setPadding(0, 0, dp(4), 0);
        title.setLayoutParams(new LinearLayout.LayoutParams(
                0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        titleBar.addView(title);

        languageButton = titleButton(language.toUpperCase());
        languageButton.setOnClickListener(view -> toggleLanguage());
        titleBar.addView(languageButton);

        reminderButton = titleButton("\u23F0");
        reminderButton.setOnClickListener(view -> toggleReminder());
        titleBar.addView(reminderButton);

        statsButton = titleButton("\uD83D\uDCCA");
        statsButton.setOnClickListener(view -> openStats());
        titleBar.addView(statsButton);

        settingsButton = titleButton("\u2699");
        settingsButton.setOnClickListener(view -> openSettings());
        titleBar.addView(settingsButton);

        kofiButton = titleButton("\u2615");
        kofiButton.setContentDescription(label(L_KOFI));
        kofiButton.setOnClickListener(view -> openUrl(KOFI_URL));
        titleBar.addView(kofiButton);

        root.addView(titleBar);

        // Primary actions sit on the gray body, like the desktop panel.
        LinearLayout actionBar = new LinearLayout(this);
        actionBar.setOrientation(LinearLayout.HORIZONTAL);
        actionBar.setPadding(dp(6), dp(6), dp(6), dp(4));

        startButton = classicButton(label(0), C_TITLE_1, Color.WHITE);
        startButton.setOnClickListener(view -> requestStart());
        LinearLayout.LayoutParams startParams = new LinearLayout.LayoutParams(
                0, dp(34), 1f);
        startParams.setMargins(0, 0, dp(3), 0);
        startButton.setLayoutParams(startParams);
        actionBar.addView(startButton);

        stopButton = classicButton(label(1), C_RED, Color.WHITE);
        stopButton.setEnabled(false);
        stopButton.setOnClickListener(view -> stopBot());
        LinearLayout.LayoutParams stopParams = new LinearLayout.LayoutParams(
                0, dp(34), 1f);
        stopParams.setMargins(dp(3), 0, 0, 0);
        stopButton.setLayoutParams(stopParams);
        actionBar.addView(stopButton);

        root.addView(actionBar);

        LinearLayout statusBar = new LinearLayout(this);
        statusBar.setOrientation(LinearLayout.VERTICAL);
        statusBar.setPadding(dp(8), dp(2), dp(8), dp(6));
        statusBar.setBackgroundColor(C_WINDOW);

        statusView = new TextView(this);
        statusView.setText(statusLabel("idle"));
        statusView.setTextColor(C_INK);
        statusView.setTextSize(14);
        statusView.setTypeface(classicTypeface(Typeface.BOLD));
        statusBar.addView(statusView);

        countsView = new TextView(this);
        countsView.setText("0 / 0");
        countsView.setTextColor(C_MUTED);
        countsView.setTextSize(12);
        statusBar.addView(countsView);

        statsView = new TextView(this);
        statsView.setTextColor(C_MUTED);
        statsView.setTextSize(11);
        statsView.setVisibility(View.GONE);
        statusBar.addView(statsView);

        updateButton = classicButton(label(12), C_TITLE_1, Color.WHITE);
        updateButton.setVisibility(View.GONE);
        updateButton.setOnClickListener(view -> openUrl(RELEASES_URL));
        statusBar.addView(updateButton);

        root.addView(statusBar);

        webView = new WebView(this);
        webView.setLayoutParams(new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));
        webView.setBackgroundColor(C_WINDOW);
        root.addView(webView);

        setContentView(shell);
        applySystemBarInsets(shell);
        applyLightStatusBar();
        refreshReminderButton();
    }

    /**
     * Apps targeting SDK 35 are edge to edge on Android 15+, so the toolbar would
     * sit under the clock and battery icons. Inset the root view by the system bars.
     */
    private void applySystemBarInsets(View root) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return;
        root.setOnApplyWindowInsetsListener((view, windowInsets) -> {
            Insets bars = windowInsets.getInsets(
                    WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout());
            // Keep the status bar inset (the title bar stays below it, exposing
            // the shell gradient behind the clock), but let the WebView run
            // under the transparent navigation bar.
            view.setPadding(bars.left, bars.top, bars.right, 0);
            return WindowInsets.CONSUMED;
        });
    }

    /** White status-bar icons, since the strip above the content is navy. */
    private void applyLightStatusBar() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            WindowInsetsController controller = getWindow().getInsetsController();
            if (controller != null) {
                controller.setSystemBarsAppearance(
                        0, WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS);
            }
        } else {
            getWindow().getDecorView().setSystemUiVisibility(0);
        }
    }

    private Button classicButton(String text, int fill, int foreground) {
        Button button = new Button(this);
        button.setText(text);
        button.setTextSize(13);
        button.setAllCaps(false);
        button.setTypeface(classicTypeface(Typeface.BOLD));
        button.setTextColor(new ColorStateList(
                new int[][]{new int[]{-android.R.attr.state_enabled}, new int[]{}},
                new int[]{C_WINDOW_DARK, foreground}));
        button.setBackgroundTintList(null);
        button.setBackground(bevel(fill));
        button.setPadding(dp(8), dp(4), dp(8), dp(4));
        // Button's platform style forces an 88dp/48dp minimum; drop it so the
        // shells can match the small desktop and iOS controls.
        button.setMinWidth(0);
        button.setMinimumWidth(0);
        button.setMinHeight(0);
        button.setMinimumHeight(0);
        button.setIncludeFontPadding(false);
        button.setStateListAnimator(null);
        button.setElevation(0f);
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        params.setMargins(dp(4), 0, 0, 0);
        button.setLayoutParams(params);
        return button;
    }

    /** Compact square-ish control for the navy title bar, sized like iOS. */
    private Button titleButton(String text) {
        Button button = classicButton(text, C_WINDOW, C_INK);
        button.setTextSize(13);
        button.setPadding(0, 0, 0, 0);
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(dp(34), dp(30));
        params.setMargins(dp(4), 0, 0, 0);
        button.setLayoutParams(params);
        return button;
    }

    /** Raised by default, sunken while pressed, gray while disabled. */
    private Drawable bevel(int fill) {
        StateListDrawable states = new StateListDrawable();
        states.addState(new int[]{android.R.attr.state_pressed, android.R.attr.state_enabled},
                new BevelDrawable(fill, false));
        states.addState(new int[]{-android.R.attr.state_enabled},
                new BevelDrawable(C_WINDOW, true));
        states.addState(new int[]{}, new BevelDrawable(fill, true));
        return states;
    }

    private Typeface classicTypeface(int style) {
        return Typeface.create("Tahoma", style);
    }

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }

    private void configureWebView() {
        WebSettings settings = webView.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setDatabaseEnabled(true);
        settings.setLoadWithOverviewMode(true);
        settings.setUseWideViewPort(true);
        settings.setSupportZoom(true);
        settings.setBuiltInZoomControls(true);
        settings.setDisplayZoomControls(false);
        settings.setMediaPlaybackRequiresUserGesture(true);
        // No custom User-Agent: the shell must look like the stock WebView so
        // the site sees nothing unusual (best-effort, not a guarantee).

        // The shell reads and writes no local files and stores no credentials; only
        // the instaling.pl session in this WebView keeps the user signed in.
        settings.setAllowFileAccess(false);
        settings.setAllowContentAccess(false);
        settings.setAllowFileAccessFromFileURLs(false);
        settings.setAllowUniversalAccessFromFileURLs(false);
        settings.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        settings.setSaveFormData(false);
        settings.setGeolocationEnabled(false);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            settings.setSafeBrowsingEnabled(true);
        }

        webView.addJavascriptInterface(new NativeBridge(), "InstalingBotNative");
        webView.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                if (!request.isForMainFrame()) {
                    // Subframes (ads, embedded widgets) stay inside the WebView,
                    // so they can never launch external apps; only top-level
                    // navigation is delegated to the system browser.
                    return false;
                }
                return handleNavigation(request.getUrl());
            }

            @Override
            public boolean shouldOverrideUrlLoading(WebView view, String url) {
                return handleNavigation(Uri.parse(url));
            }

            @Override
            public void onPageStarted(WebView view, String url, android.graphics.Bitmap favicon) {
                pageReady = false;
            }

            @Override
            public void onPageFinished(WebView view, String url) {
                // The bridge and the bot stay on instaling.pl. Any other document
                // (ads, external links) is just rendered, never controlled.
                if (!isBotHost(Uri.parse(url))) {
                    pageReady = false;
                    return;
                }
                pageReady = true;
                injectEngine(view);
            }
        });
        webView.loadUrl(START_URL);
    }

    /**
     * Keeps instaling.pl inside the app and sends every other link to the system
     * browser, so page content can never drive the shell or the JS bridge.
     */
    private boolean handleNavigation(Uri uri) {
        if (uri == null) return true;
        if (isBotHost(uri)) return false;
        String scheme = uri.getScheme() == null ? "" : uri.getScheme().toLowerCase();
        if ("http".equals(scheme) || "https".equals(scheme)) {
            openExternally(uri);
        }
        return true;
    }

    private static boolean isBotHost(Uri uri) {
        if (uri == null) return false;
        String scheme = uri.getScheme() == null ? "" : uri.getScheme().toLowerCase();
        if (!"https".equals(scheme)) return false;
        String host = uri.getHost() == null ? "" : uri.getHost().toLowerCase();
        return "instaling.pl".equals(host) || host.endsWith(".instaling.pl");
    }

    private void openExternally(Uri uri) {
        try {
            Intent intent = new Intent(Intent.ACTION_VIEW, uri);
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            startActivity(intent);
        } catch (Exception ignored) {
            // No browser installed: keep the current page.
        }
    }

    private void injectEngine(WebView view) {
        String core = readAsset("core.js");
        if (core == null) {
            showStatus(label(7));
            return;
        }
        // A fresh secret per injection: only the engine created here can drive the
        // bridge, so an ad iframe that reaches postEvent cannot fake UI events.
        bridgeToken = java.util.UUID.randomUUID().toString();
        String boot = "(function(){"
                + "if(!window.InstalingBot){return;}"
                + "var host=location.hostname.toLowerCase();"
                + "if(host!=='instaling.pl'&&host.slice(-13)!=='.instaling.pl'){return;}"
                + "if(window.__instalingBotEngine){window.__instalingBotEngine.resume();return;}"
                + "var token='" + bridgeToken + "';"
                + "window.__instalingBotEngine=InstalingBot.create({"
                + "language:'" + ("en".equals(language) ? "en" : "pl") + "',"
                + "config:{valid_chance:" + prefs.getFloat("valid_chance", 0.8f)
                + ",delays:" + delaysJson() + "},"
                + "onEvent:function(e){try{InstalingBotNative.postEvent(token,JSON.stringify(e));}catch(err){}}"
                + "});"
                + (pendingStart ? "window.__instalingBotEngine.start();" : "window.__instalingBotEngine.resume();")
                + "})();";
        pendingStart = false;
        view.evaluateJavascript(core + "\n" + boot, null);
        refreshStats();
    }

    /** Serializes the humanization delays for the injected engine config. */
    private String delaysJson() {
        return "{click_min:" + prefs.getInt("click_min", 2000)
                + ",click_max:" + prefs.getInt("click_max", 4500)
                + ",nav_min:" + prefs.getInt("nav_min", 2000)
                + ",nav_max:" + prefs.getInt("nav_max", 4500)
                + ",think_min:" + prefs.getInt("think_min", 1500)
                + ",think_max:" + prefs.getInt("think_max", 4000)
                + ",review_min:" + prefs.getInt("review_min", 2500)
                + ",review_max:" + prefs.getInt("review_max", 5500)
                + ",review_correct_min:" + prefs.getInt("review_correct_min", 500)
                + ",review_correct_max:" + prefs.getInt("review_correct_max", 1200)
                + ",type_min:" + prefs.getInt("type_min", 90)
                + ",type_max:" + prefs.getInt("type_max", 230)
                + ",type_pause_chance:" + prefs.getFloat("type_pause_chance", 0.12f)
                + ",typo_chance:" + prefs.getFloat("typo_chance", 0.15f) + "}";
    }

    private String readAsset(String name) {
        try (InputStream stream = getAssets().open(name)) {
            ByteArrayOutputStream buffer = new ByteArrayOutputStream();
            byte[] chunk = new byte[8192];
            int read;
            while ((read = stream.read(chunk)) != -1) buffer.write(chunk, 0, read);
            return buffer.toString("UTF-8");
        } catch (Exception error) {
            return null;
        }
    }

    private void requestStart() {
        pendingStart = true;
        if (pageReady) {
            webView.evaluateJavascript(
                    "(window.__instalingBotEngine&&window.__instalingBotEngine.start())", null);
            pendingStart = false;
        }
    }

    private void stopBot() {
        pendingStart = false;
        if (pageReady) {
            webView.evaluateJavascript(
                    "window.__instalingBotEngine&&window.__instalingBotEngine.stop()", null);
        }
    }

    private void toggleLanguage() {
        language = "pl".equals(language) ? "en" : "pl";
        prefs.edit().putString("language", language).apply();
        languageButton.setText(language.toUpperCase());
        startButton.setText(label(0));
        stopButton.setText(label(1));
        updateButton.setText(label(12));
        kofiButton.setContentDescription(label(L_KOFI));
        statusView.setText(statusLabel(lastStatus));
        refreshReminderButton();
        if (pageReady) {
            webView.evaluateJavascript(
                    "window.__instalingBotEngine&&window.__instalingBotEngine.setLanguage('" + language + "')", null);
            refreshStats();
        }
    }

    private void showStatus(String status) {
        statusView.setText(status);
    }

    /** Keeps the display awake only while a session runs and the option is on. */
    private void applyKeepScreenOn() {
        boolean keep = lastRunning && prefs.getBoolean("keep_screen_on", false);
        if (keep) getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        else getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
    }

    // --- settings --------------------------------------------------------

    private void openSettings() {
        LinearLayout content = new LinearLayout(this);
        content.setOrientation(LinearLayout.VERTICAL);
        content.setBackgroundColor(C_WINDOW);
        content.setPadding(dp(16), dp(4), dp(16), dp(8));

        final EditText validity = numberField(Math.round(prefs.getFloat("valid_chance", 0.8f) * 100));
        content.addView(fieldLabel(label(14)));
        content.addView(validity);

        content.addView(sectionLabel(label(20)));
        final EditText thinkMin = numberField(prefs.getInt("think_min", 1500));
        content.addView(fieldLabel(label(L_THINK_MIN)));
        content.addView(thinkMin);
        final EditText thinkMax = numberField(prefs.getInt("think_max", 4000));
        content.addView(fieldLabel(label(L_THINK_MAX)));
        content.addView(thinkMax);
        final EditText reviewMin = numberField(prefs.getInt("review_min", 2500));
        content.addView(fieldLabel(label(L_REVIEW_MIN)));
        content.addView(reviewMin);
        final EditText reviewMax = numberField(prefs.getInt("review_max", 5500));
        content.addView(fieldLabel(label(L_REVIEW_MAX)));
        content.addView(reviewMax);
        final EditText reviewCorrectMin = numberField(prefs.getInt("review_correct_min", 500));
        content.addView(fieldLabel(label(L_REVIEW_CORRECT_MIN)));
        content.addView(reviewCorrectMin);
        final EditText reviewCorrectMax = numberField(prefs.getInt("review_correct_max", 1200));
        content.addView(fieldLabel(label(L_REVIEW_CORRECT_MAX)));
        content.addView(reviewCorrectMax);
        final EditText typeMin = numberField(prefs.getInt("type_min", 90));
        content.addView(fieldLabel(label(23)));
        content.addView(typeMin);
        final EditText typeMax = numberField(prefs.getInt("type_max", 230));
        content.addView(fieldLabel(label(24)));
        content.addView(typeMax);
        final EditText typoChance = numberField(Math.round(prefs.getFloat("typo_chance", 0.15f) * 100));
        content.addView(fieldLabel(label(25)));
        content.addView(typoChance);
        final EditText pauseChance = numberField(Math.round(prefs.getFloat("type_pause_chance", 0.12f) * 100));
        content.addView(fieldLabel(label(26)));
        content.addView(pauseChance);

        final int[] time = {reminderHour(), reminderMinute()};
        final Button timeButton = classicButton(
                label(18) + ": " + formatTime(time[0], time[1]), C_WINDOW, C_INK);
        timeButton.setOnClickListener(view -> new TimePickerDialog(this,
                (picker, hour, minute) -> {
                    time[0] = hour;
                    time[1] = minute;
                    timeButton.setText(label(18) + ": " + formatTime(hour, minute));
                }, time[0], time[1], true).show());
        content.addView(timeButton);

        final Spinner repeat = new Spinner(this);
        ArrayAdapter<String> adapter = new ArrayAdapter<>(
                this, android.R.layout.simple_spinner_item, repeatLabels());
        adapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        repeat.setAdapter(adapter);
        repeat.setSelection(indexOfRepeat(reminderRepeat()));
        content.addView(fieldLabel(label(15)));
        content.addView(repeat);

        final EditText weeklyGoal = numberField(prefs.getInt("reminder_weekly_goal", 0));
        content.addView(fieldLabel(label(L_WEEKLY_GOAL)));
        content.addView(weeklyGoal);

        final CheckBox keepScreen = new CheckBox(this);
        keepScreen.setText(label(L_KEEP_SCREEN));
        keepScreen.setTextColor(C_INK);
        keepScreen.setTextSize(13);
        keepScreen.setTypeface(classicTypeface(Typeface.BOLD));
        keepScreen.setChecked(prefs.getBoolean("keep_screen_on", false));
        content.addView(keepScreen);

        ScrollView scroll = new ScrollView(this);
        scroll.addView(content);

        new AlertDialog.Builder(this, R.style.ClassicDialog)
                .setTitle(label(13))
                .setView(scroll)
                .setPositiveButton(label(16), (dialog, which) -> saveSettings(
                        validity, thinkMin, thinkMax, reviewMin, reviewMax,
                        reviewCorrectMin, reviewCorrectMax, typeMin, typeMax,
                        typoChance, pauseChance, weeklyGoal, keepScreen, time, repeat.getSelectedItemPosition()))
                .setNeutralButton(label(L_RESET), (dialog, which) -> resetToDefaults())
                .setNegativeButton(label(17), null)
                .show();
    }

    /** Restores every setting to its default. Language and credentials are kept. */
    private void resetToDefaults() {
        prefs.edit()
                .putFloat("valid_chance", 0.8f)
                .putInt("click_min", 2000)
                .putInt("click_max", 4500)
                .putInt("nav_min", 2000)
                .putInt("nav_max", 4500)
                .putInt("think_min", 1500)
                .putInt("think_max", 4000)
                .putInt("review_min", 2500)
                .putInt("review_max", 5500)
                .putInt("review_correct_min", 500)
                .putInt("review_correct_max", 1200)
                .putInt("type_min", 90)
                .putInt("type_max", 230)
                .putFloat("typo_chance", 0.15f)
                .putFloat("type_pause_chance", 0.12f)
                .putInt("reminder_hour", DEFAULT_REMINDER_HOUR)
                .putInt("reminder_minute", DEFAULT_REMINDER_MINUTE)
                .putInt("reminder_repeat", 0)
                .putInt("reminder_weekly_goal", 0)
                .putBoolean("keep_screen_on", false)
                .apply();
        applyConfigToEngine();
        applyKeepScreenOn();
        if (prefs.getBoolean("reminder", false)) scheduleReminder();
        refreshStats();
        Toast.makeText(this, label(L_RESET_DONE), Toast.LENGTH_SHORT).show();
    }

    private EditText numberField(int value) {
        EditText field = new EditText(this);
        field.setInputType(InputType.TYPE_CLASS_NUMBER);
        field.setText(String.valueOf(value));
        field.setSelectAllOnFocus(true);
        field.setTextColor(C_INK);
        field.setTextSize(13);
        field.setTypeface(classicTypeface(Typeface.NORMAL));
        // The numeric keypad has no obvious way out; offer a Done action that
        // hides the keyboard and drops focus.
        field.setSingleLine(true);
        field.setImeOptions(EditorInfo.IME_ACTION_DONE);
        field.setOnEditorActionListener((view, actionId, event) -> {
            if (actionId == EditorInfo.IME_ACTION_DONE) {
                InputMethodManager keyboard =
                        (InputMethodManager) getSystemService(Context.INPUT_METHOD_SERVICE);
                if (keyboard != null) keyboard.hideSoftInputFromWindow(view.getWindowToken(), 0);
                view.clearFocus();
                return true;
            }
            return false;
        });
        GradientDrawable background = new GradientDrawable();
        background.setColor(Color.WHITE);
        background.setStroke(dp(2), C_WINDOW_DARKER);
        field.setBackground(background);
        field.setPadding(dp(6), dp(4), dp(6), dp(4));
        return field;
    }

    private TextView fieldLabel(String text) {
        TextView labelView = new TextView(this);
        labelView.setText(text);
        labelView.setTextColor(C_INK);
        labelView.setTextSize(12);
        labelView.setTypeface(classicTypeface(Typeface.BOLD));
        labelView.setPadding(0, dp(8), 0, dp(2));
        return labelView;
    }

    private TextView sectionLabel(String text) {
        TextView labelView = new TextView(this);
        labelView.setText(text);
        labelView.setTextColor(C_TITLE_1);
        labelView.setTextSize(12);
        labelView.setTypeface(classicTypeface(Typeface.BOLD));
        labelView.setPadding(0, dp(14), 0, dp(2));
        return labelView;
    }

    private String[] repeatLabels() {
        return new String[]{
                label(27), label(28), label(29), label(30), label(31), label(32)
        };
    }

    private static int indexOfRepeat(int minutes) {
        for (int index = 0; index < REPEAT_MINUTES.length; index++) {
            if (REPEAT_MINUTES[index] == minutes) return index;
        }
        return 0;
    }

    private int reminderRepeat() {
        return prefs.getInt("reminder_repeat", 0);
    }

    private void saveSettings(EditText validity,
                              EditText thinkMin, EditText thinkMax,
                              EditText reviewMin, EditText reviewMax,
                              EditText reviewCorrectMin, EditText reviewCorrectMax,
                              EditText typeMin, EditText typeMax,
                              EditText typoChance, EditText pauseChance, EditText weeklyGoal,
                              CheckBox keepScreen, int[] time, int repeatIndex) {
        int percent = clamp(parseInt(validity.getText().toString(), 80), 0, 100);
        int thinkMinValue = clamp(parseInt(thinkMin.getText().toString(), 1500), 0, 120000);
        int thinkMaxValue = clamp(parseInt(thinkMax.getText().toString(), 4000), 0, 120000);
        int reviewMinValue = clamp(parseInt(reviewMin.getText().toString(), 2500), 0, 120000);
        int reviewMaxValue = clamp(parseInt(reviewMax.getText().toString(), 5500), 0, 120000);
        int reviewCorrectMinValue = clamp(parseInt(reviewCorrectMin.getText().toString(), 500), 0, 120000);
        int reviewCorrectMaxValue = clamp(parseInt(reviewCorrectMax.getText().toString(), 1200), 0, 120000);
        int tMin = clamp(parseInt(typeMin.getText().toString(), 90), 0, 5000);
        int tMax = clamp(parseInt(typeMax.getText().toString(), 230), 0, 5000);
        int typo = clamp(parseInt(typoChance.getText().toString(), 15), 0, 100);
        int pause = clamp(parseInt(pauseChance.getText().toString(), 12), 0, 100);
        if (thinkMaxValue < thinkMinValue) thinkMaxValue = thinkMinValue;
        if (reviewMaxValue < reviewMinValue) reviewMaxValue = reviewMinValue;
        if (reviewCorrectMaxValue < reviewCorrectMinValue) {
            reviewCorrectMaxValue = reviewCorrectMinValue;
        }
        if (tMax < tMin) tMax = tMin;
        int repeat = REPEAT_MINUTES[clamp(repeatIndex, 0, REPEAT_MINUTES.length - 1)];
        int weekly = clamp(parseInt(weeklyGoal.getText().toString(), 0), 0, 99);
        prefs.edit()
                .putFloat("valid_chance", percent / 100f)
                .putInt("think_min", thinkMinValue)
                .putInt("think_max", thinkMaxValue)
                .putInt("review_min", reviewMinValue)
                .putInt("review_max", reviewMaxValue)
                .putInt("review_correct_min", reviewCorrectMinValue)
                .putInt("review_correct_max", reviewCorrectMaxValue)
                .putInt("type_min", tMin)
                .putInt("type_max", tMax)
                .putFloat("typo_chance", typo / 100f)
                .putFloat("type_pause_chance", pause / 100f)
                .putInt("reminder_hour", time[0])
                .putInt("reminder_minute", time[1])
                .putInt("reminder_repeat", repeat)
                .putInt("reminder_weekly_goal", weekly)
                .putBoolean("keep_screen_on", keepScreen.isChecked())
                .apply();
        applyConfigToEngine();
        applyKeepScreenOn();
        if (prefs.getBoolean("reminder", false)) scheduleReminder();
        refreshStats();
        Toast.makeText(this, label(19), Toast.LENGTH_SHORT).show();
    }

    /** Pushes the saved settings into the live engine without a reload. */
    private void applyConfigToEngine() {
        if (webView == null || !pageReady) return;
        String js = "window.__instalingBotEngine&&window.__instalingBotEngine.setConfig({"
                + "valid_chance:" + prefs.getFloat("valid_chance", 0.8f) + ","
                + "delays:" + delaysJson() + "})";
        webView.evaluateJavascript(js, null);
    }

    private static int parseInt(String value, int fallback) {
        try {
            return Integer.parseInt(value.trim());
        } catch (NumberFormatException error) {
            return fallback;
        }
    }

    private static int clamp(int value, int min, int max) {
        return Math.max(min, Math.min(max, value));
    }

    private static String formatTime(int hour, int minute) {
        return String.format(java.util.Locale.ROOT, "%02d:%02d", hour, minute);
    }

    private int reminderHour() {
        return prefs.getInt("reminder_hour", DEFAULT_REMINDER_HOUR);
    }

    private int reminderMinute() {
        return prefs.getInt("reminder_minute", DEFAULT_REMINDER_MINUTE);
    }

    /** Shows the persisted statistics line under the live counters. */
    private void refreshStats() {
        if (webView == null) return;
        webView.evaluateJavascript(
                "(function(){try{return window.__instalingBotEngine?"
                        + "window.__instalingBotEngine.getStats():null;}catch(e){return null;}})()",
                value -> {
                    if (value == null || "null".equals(value)) return;
                    try {
                        JSONObject stats = new JSONObject(value);
                        JSONObject today = stats.optJSONObject("today");
                        JSONObject total = stats.optJSONObject("total");
                        JSONObject thisWeek = stats.optJSONObject("thisWeek");
                        int answered = today == null ? 0 : today.optInt("answers", 0);
                        int ok = today == null ? 0 : today.optInt("correct", 0);
                        int percent = total == null ? 0 : total.optInt("accuracy", 0);
                        int streak = stats.optInt("streak", 0);
                        int weekSessions = thisWeek == null ? 0 : thisWeek.optInt("sessions", 0);
                        String weekKey = thisWeek == null ? "" : thisWeek.optString("from", "");
                        // Mirror the weekly count for ReminderReceiver, which
                        // cannot read the WebView's engine storage itself.
                        prefs.edit()
                                .putInt("week_sessions", weekSessions)
                                .putString("week_key", weekKey)
                                .apply();
                        boolean english = "en".equals(language);
                        StringBuilder line = new StringBuilder(english
                                ? "Today: " + answered + " answers, " + ok + " correct · Accuracy: " + percent + "%"
                                : "Dziś: " + answered + " odpowiedzi, " + ok + " poprawnych · Skuteczność: " + percent + "%");
                        if (streak > 1) {
                            line.append(english ? " · Streak: " + streak + " days" : " · Seria: " + streak + " dni");
                        }
                        int weeklyGoal = prefs.getInt("reminder_weekly_goal", 0);
                        if (weeklyGoal > 0) {
                            line.append(" · ").append(label(L_WEEKLY_GOAL)).append(": ")
                                    .append(weekSessions).append('/').append(weeklyGoal);
                        }
                        statsView.setText(line.toString());
                        statsView.setVisibility(View.VISIBLE);
                    } catch (Exception ignored) {
                        // A malformed result must not break the shell.
                    }
                });
    }

    /** Statistics menu: the same week/month/year/all panel as the desktop app. */
    private void openStats() {
        LinearLayout content = new LinearLayout(this);
        content.setOrientation(LinearLayout.VERTICAL);
        content.setBackgroundColor(C_WINDOW);
        content.setPadding(dp(16), dp(4), dp(16), dp(8));

        final String[] periods = {"week", "month", "year", "all"};
        final Spinner selector = new Spinner(this);
        ArrayAdapter<String> adapter = new ArrayAdapter<>(
                this, android.R.layout.simple_spinner_item,
                new String[]{label(L_WEEK), label(L_MONTH), label(L_YEAR), label(L_ALL)});
        adapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        selector.setAdapter(adapter);
        content.addView(fieldLabel(label(L_PERIOD)));
        content.addView(selector);

        final TextView grid = new TextView(this);
        grid.setTextColor(C_INK);
        grid.setTextSize(13);
        grid.setTypeface(classicTypeface(Typeface.NORMAL));
        grid.setPadding(0, dp(10), 0, 0);
        content.addView(grid);

        selector.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                renderStatsText(grid, periods[position]);
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {
            }
        });

        ScrollView scroll = new ScrollView(this);
        scroll.addView(content);

        new AlertDialog.Builder(this, R.style.ClassicDialog)
                .setTitle(label(L_STATS))
                .setView(scroll)
                .setPositiveButton(label(L_CLOSE), null)
                .show();
    }

    /** Asks the engine for one period summary and prints it into the dialog. */
    private void renderStatsText(TextView grid, String periodKey) {
        if (webView == null) {
            grid.setText(label(L_NO_DATA));
            return;
        }
        String js = "(function(){try{return window.__instalingBotEngine?"
                + "window.__instalingBotEngine.getStats().periods['" + periodKey + "']:null;}"
                + "catch(e){return null;}})()";
        webView.evaluateJavascript(js, value -> {
            if (value == null || "null".equals(value)) {
                grid.setText(label(L_NO_DATA));
                return;
            }
            try {
                JSONObject summary = new JSONObject(value);
                int answers = summary.optInt("answers", 0);
                StringBuilder text = new StringBuilder();
                text.append(label(L_SESSIONS)).append(": ").append(summary.optInt("sessions", 0)).append('\n');
                text.append(label(L_ANSWERS)).append(": ").append(answers).append('\n');
                text.append(label(L_CORRECT)).append(": ").append(summary.optInt("correct", 0)).append('\n');
                text.append(label(L_WRONG)).append(": ").append(summary.optInt("wrong", 0)).append('\n');
                text.append(label(L_PERCENT)).append(": ")
                        .append(answers > 0 ? summary.optInt("percent", 0) + "%" : "\u2014").append('\n');
                text.append(label(L_NEW_WORDS)).append(": ").append(summary.optInt("newWords", 0)).append('\n');
                text.append(label(L_TOTAL_TIME)).append(": ")
                        .append(formatMinutes(summary.optLong("durationMs", 0))).append('\n');
                text.append(label(L_ACTIVE_DAYS)).append(": ").append(summary.optInt("activeDays", 0));
                grid.setText(text.toString());
            } catch (Exception error) {
                grid.setText(label(L_NO_DATA));
            }
        });
    }

    private static String formatMinutes(long millis) {
        long total = Math.max(0, Math.round(millis / 60000.0));
        if (total < 60) return total + " min";
        long hours = total / 60;
        long minutes = total % 60;
        return minutes > 0 ? hours + " h " + minutes + " min" : hours + " h";
    }

    private class NativeBridge {
        @JavascriptInterface
        public void postEvent(String token, String json) {
            if (token == null || !token.equals(bridgeToken)) return;
            runOnUiThread(() -> handleEvent(json));
        }
    }

    private void handleEvent(String json) {
        // Only the instaling.pl main frame may drive the UI: a third-party iframe
        // (ads) can reach the bridge but must not be able to rewrite the status bar.
        if (webView == null || !isBotHost(Uri.parse(webView.getUrl() == null ? "" : webView.getUrl()))) {
            return;
        }
        try {
            JSONObject event = new JSONObject(json);
            String type = event.optString("type");
            JSONObject state = event.optJSONObject("state");
            if (state != null) {
                answers = state.optInt("answers", answers);
                correct = state.optInt("correct", correct);
                countsView.setText(answers + " / " + correct);
                boolean running = state.optBoolean("running", false);
                lastRunning = running;
                applyKeepScreenOn();
                startButton.setEnabled(!running);
                stopButton.setEnabled(running);
            }
            if ("status".equals(type)) {
                lastStatus = event.optString("status", "idle");
                showStatus(statusLabel(lastStatus));
            } else if ("log".equals(type)) {
                String message = event.optString("message", "");
                if (!message.isEmpty()) countsView.setText(message);
            } else if ("error".equals(type)) {
                showStatus(label(7) + ": " + event.optString("message", ""));
            } else if ("finished".equals(type)) {
                startButton.setEnabled(true);
                stopButton.setEnabled(false);
                int finishedAnswers = state == null ? 0 : state.optInt("answers", 0);
                String reason = event.optString("reason", "");
                if (finishedAnswers > 0 && !"error".equals(reason)) {
                    // Remember that today's session is done so the repeat
                    // reminder stops until tomorrow.
                    prefs.edit().putString("last_session_date", dateKey(Calendar.getInstance())).apply();
                    NotificationManager manager = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
                    if (manager != null) manager.cancel(9);
                }
            }
            if ("answered".equals(type) || "progress".equals(type)
                    || "saved".equals(type) || "finished".equals(type)) {
                refreshStats();
            }
        } catch (Exception ignored) {
            // A malformed event must not break the UI.
        }
    }

    private void openUrl(String url) {
        try {
            startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse(url)));
        } catch (Exception ignored) {
            // No browser installed.
        }
    }

    // --- reminders -------------------------------------------------------

    private void createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return;
        NotificationManager manager = getSystemService(NotificationManager.class);
        NotificationChannel channel = new NotificationChannel(
                "reminders", "instaling-bot", NotificationManager.IMPORTANCE_DEFAULT);
        channel.setDescription("Daily InstaLing reminder");
        manager.createNotificationChannel(channel);
    }

    private void toggleReminder() {
        boolean enabled = !prefs.getBoolean("reminder", false);
        if (enabled && Build.VERSION.SDK_INT >= 33
                && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
            requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS}, NOTIFICATION_PERMISSION);
        }
        prefs.edit().putBoolean("reminder", enabled).apply();
        if (enabled) scheduleReminder();
        else cancelReminder();
        refreshReminderButton();
        Toast.makeText(this, enabled ? label(10) : label(11), Toast.LENGTH_SHORT).show();
    }

    private void refreshReminderButton() {
        boolean enabled = prefs.getBoolean("reminder", false);
        reminderButton.setBackgroundTintList(null);
        reminderButton.setBackground(bevel(enabled ? C_GREEN : C_WINDOW));
        reminderButton.setTextColor(enabled ? Color.WHITE : C_INK);
        reminderButton.setAlpha(enabled ? 1f : 0.7f);
    }

    private void scheduleReminderIfEnabled() {
        if (prefs.getBoolean("reminder", false)) scheduleReminder();
    }

    private void scheduleReminder() {
        AlarmManager alarms = (AlarmManager) getSystemService(Context.ALARM_SERVICE);
        Intent intent = new Intent(this, ReminderReceiver.class);
        PendingIntent pending = PendingIntent.getBroadcast(this, 7, intent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        Calendar next = Calendar.getInstance();
        next.set(Calendar.HOUR_OF_DAY, reminderHour());
        next.set(Calendar.MINUTE, reminderMinute());
        next.set(Calendar.SECOND, 0);
        next.set(Calendar.MILLISECOND, 0);
        if (next.getTimeInMillis() <= System.currentTimeMillis()) {
            next.add(Calendar.DAY_OF_YEAR, 1);
        }
        // 0 = once a day; otherwise repeat every N minutes until the receiver
        // sees a completed session for the current day.
        int repeat = reminderRepeat();
        long interval = repeat > 0 ? repeat * 60_000L : AlarmManager.INTERVAL_DAY;
        alarms.setInexactRepeating(AlarmManager.RTC_WAKEUP, next.getTimeInMillis(),
                interval, pending);
    }

    private void cancelReminder() {
        AlarmManager alarms = (AlarmManager) getSystemService(Context.ALARM_SERVICE);
        Intent intent = new Intent(this, ReminderReceiver.class);
        PendingIntent pending = PendingIntent.getBroadcast(this, 7, intent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        alarms.cancel(pending);
        NotificationManager manager = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
        if (manager != null) manager.cancel(9);
    }

    static String dateKey(Calendar calendar) {
        return String.format(java.util.Locale.ROOT, "%04d-%02d-%02d",
                calendar.get(Calendar.YEAR),
                calendar.get(Calendar.MONTH) + 1,
                calendar.get(Calendar.DAY_OF_MONTH));
    }

    /** Monday of the week containing `calendar` (ISO weeks start on Monday). */
    static String weekKey(Calendar calendar) {
        Calendar monday = (Calendar) calendar.clone();
        int offset = (monday.get(Calendar.DAY_OF_WEEK) + 5) % 7; // Monday = 0 … Sunday = 6
        monday.add(Calendar.DAY_OF_MONTH, -offset);
        return dateKey(monday);
    }

    @Override
    public void onRequestPermissionsResult(int requestCode, String[] permissions, int[] results) {
        super.onRequestPermissionsResult(requestCode, permissions, results);
        if (requestCode == NOTIFICATION_PERMISSION) scheduleReminderIfEnabled();
    }

    // --- updates ---------------------------------------------------------

    private void checkForUpdate() {
        Executors.newSingleThreadExecutor().execute(() -> {
            HttpURLConnection connection = null;
            try {
                connection = (HttpURLConnection) URI.create(API_URL).toURL().openConnection();
                connection.setRequestProperty("Accept", "application/vnd.github+json");
                connection.setRequestProperty("User-Agent", "instaling-bot-mobile");
                connection.setConnectTimeout(8000);
                connection.setReadTimeout(8000);
                if (connection.getResponseCode() != 200) return;

                StringBuilder body = new StringBuilder();
                try (BufferedReader reader = new BufferedReader(new InputStreamReader(connection.getInputStream()))) {
                    String line;
                    while ((line = reader.readLine()) != null) body.append(line);
                }
                String tag = new JSONObject(body.toString()).optString("tag_name", "");
                String current = getPackageManager().getPackageInfo(getPackageName(), 0).versionName;
                if (isNewer(tag, current)) {
                    runOnUiThread(() -> {
                        updateButton.setText(label(12) + " " + tag);
                        updateButton.setVisibility(View.VISIBLE);
                    });
                }
            } catch (Exception ignored) {
                // Offline or rate-limited: no update prompt.
            } finally {
                if (connection != null) connection.disconnect();
            }
        });
    }

    private boolean isNewer(String remoteTag, String current) {
        String[] remote = remoteTag.replaceFirst("^v", "").split("[.-]");
        String[] local = String.valueOf(current).split("[.-]");
        for (int i = 0; i < Math.min(remote.length, local.length); i++) {
            try {
                int a = Integer.parseInt(remote[i]);
                int b = Integer.parseInt(local[i]);
                if (a != b) return a > b;
            } catch (NumberFormatException error) {
                return false;
            }
        }
        return remote.length > local.length;
    }

    // --- navigation ------------------------------------------------------

    private void handleIntent(Intent intent) {
        Uri data = intent == null ? null : intent.getData();
        if (data == null || !"instalingbot".equals(data.getScheme())) return;
        if ("start".equals(data.getHost())) requestStart();
        if ("stop".equals(data.getHost())) stopBot();
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        handleIntent(intent);
    }

    @Override
    public void onBackPressed() {
        if (webView != null && webView.canGoBack()) {
            webView.goBack();
            return;
        }
        super.onBackPressed();
    }

    @Override
    protected void onPause() {
        // Persist the website session (cookies) so reopening the app keeps the
        // user signed in. The shell itself never stores the password.
        if (webView != null) CookieManager.getInstance().flush();
        super.onPause();
    }

    @Override
    protected void onDestroy() {
        if (webView != null) {
            CookieManager.getInstance().flush();
            webView.destroy();
            webView = null;
        }
        super.onDestroy();
    }
}
