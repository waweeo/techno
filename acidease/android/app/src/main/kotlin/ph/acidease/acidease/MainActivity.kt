package ph.acidease.acidease

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Real storage figures for the Me screen: installed app size (APK + splits) and app data size.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "acidease/storage").setMethodCallHandler { call, result ->
            when (call.method) {
                "sizes" -> {
                    val info = applicationInfo
                    var app = File(info.sourceDir).length()
                    info.splitSourceDirs?.forEach { app += File(it).length() }
                    val data = dirSize(File(info.dataDir))
                    result.success(mapOf("app" to app, "data" to data))
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun dirSize(f: File): Long =
        if (f.isFile) f.length() else (f.listFiles()?.sumOf { dirSize(it) } ?: 0L)
}
