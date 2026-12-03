
package com.example.frontend

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.telephony.SmsManager
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val SMS_CHANNEL = "sheshield/sms"
    private val GUARDIAN_CHANNEL = "sheshield/guardian"
    private val GUARDIAN_EVENTS = "sheshield/guardian_events"

    private val SMS_PERMISSION_REQUEST = 1001
    private val GUARDIAN_PERMISSION_REQUEST = 1002

    private var permissionResult: MethodChannel.Result? = null
    private var guardianPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // ==========================================
        // EXISTING SMS CHANNEL
        // ==========================================

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SMS_CHANNEL
        ).setMethodCallHandler { call, result ->

            when (call.method) {

                "requestSmsPermission" -> {

                    if (
                        checkSelfPermission(Manifest.permission.SEND_SMS) ==
                        PackageManager.PERMISSION_GRANTED
                    ) {
                        result.success(true)
                    } else {
                        permissionResult = result

                        requestPermissions(
                            arrayOf(Manifest.permission.SEND_SMS),
                            SMS_PERMISSION_REQUEST
                        )
                    }
                }

                "sendSms" -> {

                    val phone = call.argument<String>("phone")
                    val message = call.argument<String>("message")

                    if (phone == null || message == null) {
                        result.error(
                            "INVALID_ARGUMENT",
                            "Phone number or message is missing",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    if (
                        checkSelfPermission(Manifest.permission.SEND_SMS) !=
                        PackageManager.PERMISSION_GRANTED
                    ) {
                        result.error(
                            "PERMISSION_DENIED",
                            "SMS permission not granted",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    sendSms(phone, message, result)
                }

                else -> result.notImplemented()
            }
        }

        // ==========================================
        // GUARDIAN METHOD CHANNEL
        // ==========================================

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            GUARDIAN_CHANNEL
        ).setMethodCallHandler { call, result ->

            when (call.method) {

                "requestPermissions" -> {

                    val permissions = mutableListOf(
                        Manifest.permission.RECORD_AUDIO
                    )

                    if (Build.VERSION.SDK_INT >= 33) {
                        permissions.add(
                            Manifest.permission.POST_NOTIFICATIONS
                        )
                    }

                    val missing = permissions.filter {
                        ContextCompat.checkSelfPermission(
                            this,
                            it
                        ) != PackageManager.PERMISSION_GRANTED
                    }

                    if (missing.isEmpty()) {
                        result.success(true)
                    } else {
                        guardianPermissionResult = result

                        requestPermissions(
                            missing.toTypedArray(),
                            GUARDIAN_PERMISSION_REQUEST
                        )
                    }
                }

                "updateDetectionSettings" -> {

                    GuardianMonitoringService.voiceDetectionEnabled =
                        call.argument<Boolean>("voiceDetection") ?: true

                    GuardianMonitoringService.motionDetectionEnabled =
                        call.argument<Boolean>("phoneSnatchDetection") ?: true

                    result.success(true)
                }

                "startMonitoring" -> {

                    if (
                        ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.RECORD_AUDIO
                        ) != PackageManager.PERMISSION_GRANTED
                    ) {
                        result.error(
                            "PERMISSION_DENIED",
                            "Microphone permission required",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    val serviceIntent = Intent(
                        this,
                        GuardianMonitoringService::class.java
                    ).apply {
                        action = GuardianMonitoringService.ACTION_START
                    }

                    try {
                        ContextCompat.startForegroundService(
                            this,
                            serviceIntent
                        )
                        result.success(true)
                    } catch (e: Exception) {
                        result.error(
                            "START_FAILED",
                            e.message,
                            null
                        )
                    }
                }

                "stopMonitoring" -> {

                    val serviceIntent = Intent(
                        this,
                        GuardianMonitoringService::class.java
                    ).apply {
                        action = GuardianMonitoringService.ACTION_STOP
                    }

                    startService(serviceIntent)
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }

        // ==========================================
        // GUARDIAN EVENT CHANNEL
        // ==========================================

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            GUARDIAN_EVENTS
        ).setStreamHandler(
            object : EventChannel.StreamHandler {

                override fun onListen(
                    arguments: Any?,
                    events: EventChannel.EventSink?
                ) {
                    GuardianMonitoringService.eventCallback = { type, description ->

                        runOnUiThread {
                            events?.success(
                                mapOf(
                                    "eventType" to type,
                                    "description" to description
                                )
                            )
                        }
                    }
                }

                override fun onCancel(arguments: Any?) {
                    GuardianMonitoringService.eventCallback = null
                }
            }
        )
    }

    // ==========================================
    // EXISTING SMS FUNCTION
    // ==========================================

    private fun sendSms(
        phone: String,
        message: String,
        result: MethodChannel.Result
    ) {
        try {
            val smsManager = SmsManager.getDefault()
            val parts = smsManager.divideMessage(message)

            if (parts.size > 1) {
                smsManager.sendMultipartTextMessage(
                    phone,
                    null,
                    parts,
                    null,
                    null
                )
            } else {
                smsManager.sendTextMessage(
                    phone,
                    null,
                    message,
                    null,
                    null
                )
            }

            result.success(true)

        } catch (e: Exception) {
            result.error(
                "SMS_FAILED",
                e.message,
                null
            )
        }
    }

    // ==========================================
    // PERMISSION RESULTS
    // ==========================================

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(
            requestCode,
            permissions,
            grantResults
        )

        if (requestCode == SMS_PERMISSION_REQUEST) {

            val granted =
                grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED

            permissionResult?.success(granted)
            permissionResult = null
        }

        if (requestCode == GUARDIAN_PERMISSION_REQUEST) {

            val granted =
                checkSelfPermission(Manifest.permission.RECORD_AUDIO) ==
                PackageManager.PERMISSION_GRANTED &&
                (
                    Build.VERSION.SDK_INT < 33 ||
                    checkSelfPermission(
                        Manifest.permission.POST_NOTIFICATIONS
                    ) == PackageManager.PERMISSION_GRANTED
                )

            guardianPermissionResult?.success(granted)
            guardianPermissionResult = null
        }
    }
}
