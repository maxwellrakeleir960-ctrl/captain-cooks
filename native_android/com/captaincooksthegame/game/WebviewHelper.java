package com.captaincooksthegame.game;

import android.app.Activity;
import android.graphics.Color;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Button;
import android.widget.FrameLayout;

/**
 * Full-screen in-app WebView for Captain Cooks.
 *
 * <p>Drives the 18+ age gate's Terms and Privacy links. Bouncing the player out to
 * Chrome mid-gate loses them, and on a simulated-gambling title the gate is the
 * first thing a store reviewer taps.
 *
 * <p>Called from GDScript via JavaClassWrapper — see {@code autoload/porthole.gd}.
 * Every method is static because there is only ever one of these on screen, and a
 * singleton instance would just be state to keep in sync with the Godot side.
 *
 * <p>This file lives in the repo under {@code native_android/}; {@code run-android.sh}
 * copies it into the gitignored {@code android/build/} template on every run, because
 * a freshly-installed template does not carry it.
 */
public final class WebviewHelper {

    /** STYLE.md "Abyss navy" — must match the game behind it or the gate reads as another app. */
    private static final String ABYSS_NAVY = "#0A1526";
    private static final String CHROME_SCRIM = "#CC0A1526";

    private static FrameLayout sContainer;
    private static WebView sWebView;

    private WebviewHelper() {}

    public static boolean isOpen() {
        return sContainer != null;
    }

    public static void open(final Activity activity, final String url) {
        if (activity == null) {
            return;
        }
        activity.runOnUiThread(new Runnable() {
            @Override
            public void run() {
                if (sContainer != null) {
                    return;
                }

                final float density = activity.getResources().getDisplayMetrics().density;
                final FrameLayout container = new FrameLayout(activity);
                container.setBackgroundColor(Color.parseColor(ABYSS_NAVY));

                final WebView web = buildWebView(activity, url);
                container.addView(web, new FrameLayout.LayoutParams(
                        ViewGroup.LayoutParams.MATCH_PARENT,
                        ViewGroup.LayoutParams.MATCH_PARENT));

                // Clear the status bar / notch, then the same 16dp gutter all round.
                final int topMargin = (int) (48 * density) + 20;
                final int sideMargin = (int) (16 * density);
                final int bottomMargin = (int) (16 * density);

                container.addView(
                        chromeButton(activity, "‹ Back", 16f, new View.OnClickListener() {
                            @Override
                            public void onClick(View v) {
                                goBackIfPossible();
                            }
                        }),
                        chromeLayout(Gravity.TOP | Gravity.START, sideMargin, topMargin, bottomMargin));

                container.addView(
                        chromeButton(activity, "✕", 18f, new View.OnClickListener() {
                            @Override
                            public void onClick(View v) {
                                teardown();
                            }
                        }),
                        chromeLayout(Gravity.TOP | Gravity.END, sideMargin, topMargin, bottomMargin));

                activity.addContentView(container, new ViewGroup.LayoutParams(
                        ViewGroup.LayoutParams.MATCH_PARENT,
                        ViewGroup.LayoutParams.MATCH_PARENT));
                sContainer = container;
                sWebView = web;
            }
        });
    }

    /** Android's own back gesture: page back if there is history, otherwise close. */
    public static void onBackPressed(final Activity activity) {
        if (activity == null) {
            return;
        }
        activity.runOnUiThread(new Runnable() {
            @Override
            public void run() {
                if (sWebView != null && sWebView.canGoBack()) {
                    sWebView.goBack();
                } else {
                    teardown();
                }
            }
        });
    }

    public static void close(final Activity activity) {
        if (activity == null) {
            return;
        }
        activity.runOnUiThread(new Runnable() {
            @Override
            public void run() {
                teardown();
            }
        });
    }

    private static WebView buildWebView(final Activity activity, final String url) {
        final WebView web = new WebView(activity);
        final WebSettings settings = web.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setLoadWithOverviewMode(true);
        settings.setUseWideViewPort(true);
        settings.setSupportZoom(true);
        settings.setBuiltInZoomControls(true);
        settings.setDisplayZoomControls(false);
        // Keep navigation inside the WebView; without this, any link with a target
        // hands off to Chrome and the player leaves the app.
        web.setWebViewClient(new WebViewClient());
        web.setBackgroundColor(Color.WHITE);
        web.loadUrl(url);
        return web;
    }

    private static Button chromeButton(final Activity activity, final String label,
                                       final float textSize, final View.OnClickListener onClick) {
        final Button button = new Button(activity);
        button.setText(label);
        button.setTextColor(Color.WHITE);
        button.setTextSize(textSize);
        button.setBackgroundColor(Color.parseColor(CHROME_SCRIM));
        button.setOnClickListener(onClick);
        return button;
    }

    private static FrameLayout.LayoutParams chromeLayout(final int gravity, final int side,
                                                         final int top, final int bottom) {
        final FrameLayout.LayoutParams params = new FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
                gravity);
        params.setMargins(side, top, side, bottom);
        return params;
    }

    private static void goBackIfPossible() {
        if (sWebView != null && sWebView.canGoBack()) {
            sWebView.goBack();
        }
    }

    private static void teardown() {
        if (sWebView != null) {
            sWebView.loadUrl("about:blank");
            sWebView.destroy();
        }
        if (sContainer != null && sContainer.getParent() instanceof ViewGroup) {
            ((ViewGroup) sContainer.getParent()).removeView(sContainer);
        }
        sContainer = null;
        sWebView = null;
    }
}
