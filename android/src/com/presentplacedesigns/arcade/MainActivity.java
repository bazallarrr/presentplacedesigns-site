package com.presentplacedesigns.arcade;

import android.app.Activity;
import android.content.Intent;
import android.graphics.Color;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.speech.tts.TextToSpeech;
import android.webkit.JavascriptInterface;
import android.webkit.PermissionRequest;
import android.content.pm.PackageManager;
import java.lang.reflect.InvocationHandler;
import java.lang.reflect.Method;
import java.lang.reflect.Proxy;
import java.util.Locale;
import android.view.View;
import android.view.WindowManager;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

/**
 * Full-screen, offline game arcade. Shows the games bundled in assets/games/.
 * The app has no INTERNET permission, and any link that would leave the
 * bundled games is blocked, so it is safe in a child profile.
 */
public class MainActivity extends Activity {
    private static final String HOME = "file:///android_asset/games/index.html";
    private static final int PICK_FACES = 1;
    private static final int MIC = 2;
    private PermissionRequest pendingMic;

    private WebView web;
    private ValueCallback<Uri[]> pendingPick;
    private TextToSpeech tts;
    private boolean ttsReady;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);

        web = new WebView(this);
        web.setBackgroundColor(Color.parseColor("#7E57C2"));
        setContentView(web);

        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);          // saves best scores and family faces on the tablet
        s.setDatabaseEnabled(true);
        s.setAllowFileAccess(true);
        s.setMediaPlaybackRequiresUserGesture(false);
        s.setSupportZoom(false);
        s.setBuiltInZoomControls(false);
        s.setUseWideViewPort(true);
        s.setLoadWithOverviewMode(true);
        if (Build.VERSION.SDK_INT >= 16) {
            s.setAllowFileAccessFromFileURLs(true);
        }

        web.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView view, String url) {
                return !isBundled(url); // block anything outside the arcade (newer Android calls this too)
            }
        });

        // Lets "Add faces" in Space Kitty open the tablet's photo picker.
        web.setWebChromeClient(new WebChromeClient() {
            @Override
            public boolean onShowFileChooser(WebView view, ValueCallback<Uri[]> callback,
                                             FileChooserParams params) {
                if (pendingPick != null) pendingPick.onReceiveValue(null);
                pendingPick = callback;
                Intent pick = new Intent(Intent.ACTION_GET_CONTENT);
                pick.addCategory(Intent.CATEGORY_OPENABLE);
                // images (faces) by default; audio when a game imports voice recordings
                String type = "image/*";
                String[] acc = params.getAcceptTypes();
                if (acc != null) for (String a : acc) if (a != null && a.startsWith("audio")) type = "audio/*";
                pick.setType(type);
                pick.putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true);
                try {
                    startActivityForResult(Intent.createChooser(pick, "Choose faces"), PICK_FACES);
                } catch (Exception e) {
                    pendingPick = null;
                    return false;
                }
                return true;
            }

            // Microphone for games that record voices (Christmas Bingo). Only works in builds whose
            // manifest asks for RECORD_AUDIO; every other build simply says no.
            @Override
            public void onPermissionRequest(PermissionRequest req) {
                boolean audio = false;
                for (String r : req.getResources()) if (PermissionRequest.RESOURCE_AUDIO_CAPTURE.equals(r)) audio = true;
                if (!audio) { req.deny(); return; }
                if (Build.VERSION.SDK_INT < 23 || checkSelfPermission(android.Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
                    req.grant(new String[] { PermissionRequest.RESOURCE_AUDIO_CAPTURE });
                    return;
                }
                if (pendingMic != null) pendingMic.deny();
                pendingMic = req;
                requestPermissions(new String[] { android.Manifest.permission.RECORD_AUDIO }, MIC);
            }
        });

        // Caller voice for games: uses the phone's own offline text-to-speech.
        tts = new TextToSpeech(this, new TextToSpeech.OnInitListener() {
            @Override public void onInit(int status) {
                if (status == TextToSpeech.SUCCESS) { tts.setLanguage(Locale.UK); tts.setPitch(0.85f); ttsReady = true; }
            }
        });
        web.addJavascriptInterface(new Object() {
            @JavascriptInterface public void speak(String text) {
                if (ttsReady && text != null) tts.speak(text, TextToSpeech.QUEUE_FLUSH, null, "game");
            }
        }, "AndroidTTS");
        registerPredictiveBack();

        if (state != null) web.restoreState(state);
        else web.loadUrl(HOME);
    }

    private static boolean isBundled(String url) {
        return url != null && url.startsWith("file:///android_asset/games/");
    }

    @Override
    public void onRequestPermissionsResult(int code, String[] perms, int[] results) {
        if (code != MIC || pendingMic == null) return;
        if (results.length > 0 && results[0] == PackageManager.PERMISSION_GRANTED)
            pendingMic.grant(new String[] { PermissionRequest.RESOURCE_AUDIO_CAPTURE });
        else pendingMic.deny();
        pendingMic = null;
    }

    @Override
    protected void onActivityResult(int request, int result, Intent data) {
        if (request != PICK_FACES || pendingPick == null) {
            super.onActivityResult(request, result, data);
            return;
        }
        Uri[] picked = null;
        if (result == RESULT_OK && data != null) {
            if (data.getClipData() != null) {
                int n = data.getClipData().getItemCount();
                picked = new Uri[n];
                for (int i = 0; i < n; i++) picked[i] = data.getClipData().getItemAt(i).getUri();
            } else if (data.getData() != null) {
                picked = new Uri[] { data.getData() };
            }
        }
        pendingPick.onReceiveValue(picked);
        pendingPick = null;
    }

    @Override
    public void onWindowFocusChanged(boolean hasFocus) {
        super.onWindowFocusChanged(hasFocus);
        if (hasFocus) hideSystemBars();
    }

    private void hideSystemBars() {
        getWindow().getDecorView().setSystemUiVisibility(
            View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
            | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
            | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
            | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
            | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
            | View.SYSTEM_UI_FLAG_FULLSCREEN);
    }

    @Override
    public void onBackPressed() {
        if (!goBackInApp()) super.onBackPressed();
    }

    /** Back inside a game returns to the menu. Returns false when already on the menu. */
    private boolean goBackInApp() {
        String url = web.getUrl();
        if (url != null && !url.equals(HOME) && web.canGoBack()) { web.goBack(); return true; }
        if (url != null && !url.equals(HOME)) { web.loadUrl(HOME); return true; }
        return false;
    }

    /**
     * Android 13+ (and always on Android 16) delivers Back through OnBackInvokedCallback instead of
     * onBackPressed(). The app is compiled against an old SDK, so register it by reflection.
     */
    private void registerPredictiveBack() {
        if (Build.VERSION.SDK_INT < 33) return;
        try {
            Object dispatcher = Activity.class.getMethod("getOnBackInvokedDispatcher").invoke(this);
            Class<?> cb = Class.forName("android.window.OnBackInvokedCallback");
            Object callback = Proxy.newProxyInstance(cb.getClassLoader(), new Class<?>[] { cb }, new InvocationHandler() {
                @Override public Object invoke(Object proxy, Method m, Object[] args) {
                    if ("onBackInvoked".equals(m.getName())) { if (!goBackInApp()) finish(); }
                    else if ("hashCode".equals(m.getName())) return System.identityHashCode(proxy);
                    else if ("equals".equals(m.getName())) return proxy == args[0];
                    else if ("toString".equals(m.getName())) return "BackCallback";
                    return null;
                }
            });
            dispatcher.getClass().getMethod("registerOnBackInvokedCallback", int.class, cb).invoke(dispatcher, 0, callback);
        } catch (Exception ignored) { }
    }

    @Override
    protected void onDestroy() {
        if (tts != null) tts.shutdown();
        super.onDestroy();
    }

    @Override
    protected void onSaveInstanceState(Bundle out) {
        super.onSaveInstanceState(out);
        web.saveState(out);
    }

    @Override
    protected void onPause() {
        super.onPause();
        web.onPause();
    }

    @Override
    protected void onResume() {
        super.onResume();
        web.onResume();
    }
}
