package com.pengopal.almatnhub

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private var playUpdates: PlayUpdates? = null

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        playUpdates?.close()
        playUpdates = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private val backupRequest = 1801
    private var pending: MethodChannel.Result? = null
    private var contents: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        playUpdates = PlayUpdates(this, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "almatnhub/hasanat_backup")
            .setMethodCallHandler { call, result ->
                if (pending != null) {
                    result.error("busy", "A file picker is already open", null)
                    return@setMethodCallHandler
                }
                val intent = when (call.method) {
                    "save" -> Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        putExtra(Intent.EXTRA_TITLE, "Al-Matn-Hasanat.json")
                    }
                    "open" -> Intent(Intent.ACTION_OPEN_DOCUMENT)
                    else -> {
                        result.notImplemented()
                        return@setMethodCallHandler
                    }
                }
                intent.type = "application/json"
                intent.addCategory(Intent.CATEGORY_OPENABLE)
                intent.putExtra(Intent.EXTRA_LOCAL_ONLY, true)
                pending = result
                contents = call.arguments as? String
                try {
                    startActivityForResult(intent, backupRequest)
                } catch (error: Exception) {
                    pending = null
                    contents = null
                    result.error("picker", "File picker unavailable", null)
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != backupRequest) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = pending ?: return
        val text = contents
        pending = null
        contents = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        Thread {
            try {
                if (text != null) {
                    requireNotNull(contentResolver.openOutputStream(uri, "wt")).use {
                        it.write(text.toByteArray(Charsets.UTF_8))
                    }
                    result.success(true)
                } else {
                    val bytes = ByteArrayOutputStream()
                    requireNotNull(contentResolver.openInputStream(uri)).use { input ->
                        val buffer = ByteArray(8192)
                        while (true) {
                            val count = input.read(buffer)
                            if (count < 0) break
                            require(bytes.size() + count <= 64 * 1024 * 1024)
                            bytes.write(buffer, 0, count)
                        }
                    }
                    result.success(bytes.toString("UTF-8"))
                }
            } catch (error: Exception) {
                result.error("file", "Could not access backup", null)
            }
        }.start()
    }
}
