package com.nolmu.nolmu

import android.content.Context
import com.android.installreferrer.api.InstallReferrerClient
import com.android.installreferrer.api.InstallReferrerStateListener
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import java.util.concurrent.atomic.AtomicBoolean

/** Native side of the Nolmu SDK on Android: the first-run flag and Google Play's Install Referrer. */
class NolmuPlugin : FlutterPlugin, MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var context: Context

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "com.nolmu/nolmu")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "consumeFirstRun" -> result.success(consumeFirstRun())
            "getInstallReferrer" -> readInstallReferrer(result)
            "hasProbableWebURL" -> result.success(false)
            else -> result.notImplemented()
        }
    }

    /** True only the first time it is called after install; stored in SharedPreferences. */
    private fun consumeFirstRun(): Boolean {
        val prefs = context.getSharedPreferences("com.nolmu.sdk", Context.MODE_PRIVATE)
        if (prefs.getBoolean("first_run_done", false)) return false
        prefs.edit().putBoolean("first_run_done", true).apply()
        return true
    }

    /** Reads the Play install referrer string, or replies null when it isn't available. */
    private fun readInstallReferrer(result: Result) {
        val replied = AtomicBoolean(false)
        fun reply(value: String?) {
            if (replied.compareAndSet(false, true)) result.success(value)
        }

        val client = InstallReferrerClient.newBuilder(context).build()
        try {
            client.startConnection(object : InstallReferrerStateListener {
                override fun onInstallReferrerSetupFinished(responseCode: Int) {
                    try {
                        if (responseCode == InstallReferrerClient.InstallReferrerResponse.OK) {
                            reply(client.installReferrer.installReferrer)
                        } else {
                            // SERVICE_UNAVAILABLE, FEATURE_NOT_SUPPORTED, DEVELOPER_ERROR...
                            reply(null)
                        }
                    } catch (e: Exception) {
                        reply(null)
                    } finally {
                        client.endConnection()
                    }
                }

                override fun onInstallReferrerServiceDisconnected() {
                    reply(null)
                }
            })
        } catch (e: Exception) {
            reply(null)
        }
    }
}
