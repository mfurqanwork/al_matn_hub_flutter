package com.pengopal.almatnhub

import android.app.Activity
import android.content.Intent
import android.net.Uri
import com.google.android.play.core.appupdate.AppUpdateInfo
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.InstallException
import com.google.android.play.core.install.InstallStateUpdatedListener
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.InstallErrorCode
import com.google.android.play.core.install.model.InstallStatus
import com.google.android.play.core.install.model.UpdateAvailability
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** The Play Store owns eligibility, consent, download and installation. */
class PlayUpdates(private val activity: Activity, messenger: BinaryMessenger) {
    private val manager = AppUpdateManagerFactory.create(activity)
    private val channel = MethodChannel(messenger, "almatnhub/play_updates")
    private val listener = InstallStateUpdatedListener { state ->
        val event = progress(state.installStatus(), state.bytesDownloaded(), state.totalBytesToDownload())
        if (event != null) channel.invokeMethod("state", event)
    }

    init {
        manager.registerListener(listener)
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "check", "start" -> {
                    // AppUpdateInfo can only be used once, including after cancelling.
                    manager.appUpdateInfo.addOnSuccessListener { info ->
                        val current = snapshot(info)
                        if (call.method == "check" || current["status"] != "available") {
                            result.success(current)
                        } else if (activity.isFinishing || activity.isDestroyed) {
                            result.success(current)
                        } else {
                            manager.startUpdateFlow(info, activity,
                                AppUpdateOptions.newBuilder(AppUpdateType.FLEXIBLE).build()
                            ).addOnSuccessListener { code ->
                                result.success(status(when (code) {
                                    Activity.RESULT_OK -> "pending"
                                    Activity.RESULT_CANCELED -> "available"
                                    else -> "failed"
                                }))
                            }.addOnFailureListener { fail(it, result) }
                        }
                    }.addOnFailureListener { fail(it, result) }
                }
                "complete" -> manager.completeUpdate()
                    .addOnSuccessListener { result.success(status("installing")) }
                    .addOnFailureListener { fail(it, result) }
                "store" -> {
                    val url = Uri.parse("https://play.google.com/store/apps/details?id=" + activity.packageName)
                    try {
                        activity.startActivity(Intent(Intent.ACTION_VIEW, url).setPackage("com.android.vending"))
                        result.success(null)
                    } catch (_: android.content.ActivityNotFoundException) {
                        try {
                            activity.startActivity(Intent(Intent.ACTION_VIEW, url))
                            result.success(null)
                        } catch (_: android.content.ActivityNotFoundException) {
                            result.error("unavailable", "Google Play unavailable", null)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun fail(error: Exception, result: MethodChannel.Result) {
        if (error is InstallException && error.errorCode in listOf(
                InstallErrorCode.ERROR_APP_NOT_OWNED, InstallErrorCode.ERROR_PLAY_STORE_NOT_FOUND)) {
            result.success(status("storeOnly"))
        } else {
            result.error("play", "Google Play request failed", null)
        }
    }

    private fun status(value: String) = mapOf("status" to value)

    private fun snapshot(info: AppUpdateInfo): Map<String, Any> {
        val active = progress(info.installStatus(), info.bytesDownloaded(), info.totalBytesToDownload())
        if (active != null && info.installStatus() !in listOf(InstallStatus.CANCELED, InstallStatus.FAILED)) {
            return active
        }
        return status(when (info.updateAvailability()) {
            UpdateAvailability.UPDATE_AVAILABLE ->
                if (info.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE)) "available" else "storeUpdate"
            UpdateAvailability.UPDATE_NOT_AVAILABLE -> "current"
            else -> "unavailable"
        })
    }

    private fun progress(code: Int, bytes: Long, total: Long): Map<String, Any>? = when (code) {
        InstallStatus.PENDING -> status("pending")
        InstallStatus.DOWNLOADING -> mapOf("status" to "downloading", "bytes" to bytes, "total" to total)
        InstallStatus.DOWNLOADED -> status("ready")
        InstallStatus.INSTALLING -> status("installing")
        InstallStatus.INSTALLED -> status("current")
        InstallStatus.CANCELED -> status("available")
        InstallStatus.FAILED -> status("failed")
        else -> null
    }

    fun close() {
        manager.unregisterListener(listener)
        channel.setMethodCallHandler(null)
    }
}
