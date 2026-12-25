package io.github.wenxig.pilinarafuture

import android.content.Intent
import android.content.res.Configuration
import android.net.TrafficStats
import android.os.Process
import android.os.Build
import android.os.Bundle
import android.view.WindowManager.LayoutParams
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private lateinit var methodChannel: MethodChannel
    private var savedNavigation: String? = null
    private var navigation: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "PiliNaraFuture/networkProxy")
            .setMethodCallHandler { call, result ->
                if (call.method != "read") {
                    result.notImplemented()
                } else {
                    val settings = mutableMapOf<String, String>()
                    for (scheme in listOf("http", "https")) {
                        val host = System.getProperty("${scheme}.proxyHost")
                        val port = System.getProperty("${scheme}.proxyPort")
                        if (!host.isNullOrBlank() && !port.isNullOrBlank()) {
                            settings[scheme] = android.net.Uri.Builder().scheme("http")
                                .encodedAuthority(if (host.contains(':') && !host.startsWith("[")) "[$host]:$port" else "$host:$port")
                                .build().toString()
                        }
                    }
                    settings["http"]?.let { settings.putIfAbsent("https", it) }
                    System.getProperty("http.nonProxyHosts")?.let {
                        settings["bypass"] = it.replace('|', ',')
                    }
                    result.success(settings)
                }
            }

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "PiliNaraFuture")
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getAppRxBytes" -> {
                    val bytes = TrafficStats.getUidRxBytes(Process.myUid())
                    result.success(bytes.takeIf { it >= 0 })
                }
                "openTtsSettings" -> {
                    try {
                        startActivity(Intent("com.android.settings.TTS_SETTINGS"))
                        result.success(null)
                    } catch (_: Exception) {
                        try {
                            startActivity(Intent(android.provider.Settings.ACTION_ACCESSIBILITY_SETTINGS))
                            result.success(null)
                        } catch (_: Exception) {
                            result.error("UNAVAILABLE", "系统未提供文字转语音设置入口", null)
                        }
                    }
                }
                "getSavedNavigation" -> {
                    result.success(savedNavigation)
                    savedNavigation = null
                }
                "setNavigation" -> {
                    navigation = call.arguments as? String
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        if (AndroidHelper.isFoldable) {
            AndroidHelper.ToDart.onConfigurationChanged?.run()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        val savedAt = savedInstanceState?.getLong("navigationSavedAt") ?: 0L
        if (intent?.action != Intent.ACTION_VIEW &&
            System.currentTimeMillis() - savedAt in 0..86_400_000L
        ) {
            savedNavigation = savedInstanceState?.getString("navigation")
            navigation = savedNavigation
        }
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes.layoutInDisplayCutoutMode =
                LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putString("navigation", navigation)
        outState.putLong("navigationSavedAt", System.currentTimeMillis())
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        AndroidHelper.ToDart.onUserLeaveHint?.run()
    }

    override fun onPictureInPictureModeChanged(
        isInPictureInPictureMode: Boolean,
        newConfig: Configuration?
    ) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        AndroidHelper.isPipMode = isInPictureInPictureMode
        methodChannel.invokeMethod("onPipChanged", isInPictureInPictureMode)
    }
}
