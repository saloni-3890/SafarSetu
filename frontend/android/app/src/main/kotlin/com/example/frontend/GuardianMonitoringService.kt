
package com.example.frontend

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.util.Log
import kotlin.math.sqrt

class GuardianMonitoringService : Service(), SensorEventListener {

    companion object {

        const val ACTION_START = "GUARDIAN_START"
        const val ACTION_STOP = "GUARDIAN_STOP"

        private const val CHANNEL_ID = "guardian_monitoring"
        private const val NOTIFICATION_ID = 771

        @Volatile
        var eventCallback: ((String, String) -> Unit)? = null

        @Volatile
        var voiceDetectionEnabled = true

        @Volatile
        var motionDetectionEnabled = true

        fun emitEvent(type: String, description: String) {
            eventCallback?.invoke(type, description)
        }
    }

    private val handler = Handler(Looper.getMainLooper())

    private var speechRecognizer: SpeechRecognizer? = null
    private var sensorManager: SensorManager? = null
    private var accelerometer: Sensor? = null

    private var listening = false
    private var monitoringStarted = false

    private var lastVoiceAlert = 0L
    private var lastMotionAlert = 0L

    private val voiceCooldown = 20000L
    private val motionCooldown = 20000L

    private val restartSpeech = Runnable {
        if (monitoringStarted && voiceDetectionEnabled) {
            startVoiceRecognition()
        }
    }

    override fun onCreate() {
        super.onCreate()

        createNotificationChannel()
        startGuardianForeground()

        monitoringStarted = true

        startMotionMonitoring()
        startVoiceRecognition()
    }

    override fun onStartCommand(
        intent: Intent?,
        flags: Int,
        startId: Int
    ): Int {

        when (intent?.action) {

            ACTION_STOP -> {
                stopMonitoring()
                stopSelf()
                return START_NOT_STICKY
            }

            ACTION_START -> {
                if (!monitoringStarted) {
                    monitoringStarted = true
                    startMotionMonitoring()
                    startVoiceRecognition()
                }
            }
        }

        return START_STICKY
    }

    private fun startGuardianForeground() {

        val notification = buildNotification()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE
            )
        } else {
            startForeground(
                NOTIFICATION_ID,
                notification
            )
        }
    }

    private fun buildNotification(): Notification {

        val openAppIntent = Intent(
            this,
            MainActivity::class.java
        )

        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            openAppIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or
                PendingIntent.FLAG_IMMUTABLE
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            Notification.Builder(this)
        }

        return builder
            .setContentTitle("AI Guardian Active")
            .setContentText(
                "Voice and motion safety monitoring is running"
            )
            .setSmallIcon(android.R.drawable.ic_lock_lock)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .build()
    }

    private fun createNotificationChannel() {

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {

            val channel = NotificationChannel(
                CHANNEL_ID,
                "AI Guardian Monitoring",
                NotificationManager.IMPORTANCE_LOW
            )

            val manager = getSystemService(
                NotificationManager::class.java
            )

            manager.createNotificationChannel(channel)
        }
    }

    private fun startMotionMonitoring() {

        if (!motionDetectionEnabled) return

        sensorManager =
            getSystemService(Context.SENSOR_SERVICE) as SensorManager

        accelerometer =
            sensorManager?.getDefaultSensor(
                Sensor.TYPE_ACCELEROMETER
            )

        if (accelerometer == null) {
            Log.e("Guardian", "Accelerometer not available")
            return
        }

        accelerometer?.let {
            sensorManager?.registerListener(
                this,
                it,
                SensorManager.SENSOR_DELAY_NORMAL
            )
        }
    }

    private fun stopMotionMonitoring() {
        sensorManager?.unregisterListener(this)
        sensorManager = null
        accelerometer = null
    }

    override fun onSensorChanged(event: SensorEvent?) {

        if (!motionDetectionEnabled || !monitoringStarted) return
        if (event == null) return

        val x = event.values[0]
        val y = event.values[1]
        val z = event.values[2]

        val acceleration = sqrt(
            x * x + y * y + z * z
        ) / SensorManager.GRAVITY_EARTH

        val now = System.currentTimeMillis()

        if (
            acceleration > 3.0 &&
            now - lastMotionAlert > motionCooldown
        ) {

            lastMotionAlert = now

            emitEvent(
                "SUDDEN_MOTION",
                "Unusual sudden phone movement detected"
            )

            Log.d(
                "Guardian",
                "Sudden movement: $acceleration"
            )
        }
    }

    override fun onAccuracyChanged(
        sensor: Sensor?,
        accuracy: Int
    ) {}

    private fun startVoiceRecognition() {

        if (!voiceDetectionEnabled || !monitoringStarted) return

        if (!SpeechRecognizer.isRecognitionAvailable(this)) {
            Log.e(
                "Guardian",
                "Speech recognition unavailable"
            )
            return
        }

        if (speechRecognizer == null) {

            speechRecognizer =
                SpeechRecognizer.createSpeechRecognizer(this)

            speechRecognizer?.setRecognitionListener(
                object : RecognitionListener {

                    override fun onReadyForSpeech(
                        params: android.os.Bundle?
                    ) {}

                    override fun onBeginningOfSpeech() {}

                    override fun onRmsChanged(rmsdB: Float) {}

                    override fun onBufferReceived(
                        buffer: ByteArray?
                    ) {}

                    override fun onEndOfSpeech() {
                        listening = false
                        scheduleRestart()
                    }

                    override fun onError(error: Int) {
                        listening = false

                        Log.d(
                            "Guardian",
                            "Speech recognition error: $error"
                        )

                        scheduleRestart()
                    }

                    override fun onResults(
                        results: android.os.Bundle?
                    ) {
                        processSpeech(results)
                        listening = false
                        scheduleRestart()
                    }

                    override fun onPartialResults(
                        partialResults: android.os.Bundle?
                    ) {
                        processSpeech(partialResults)
                    }

                    override fun onEvent(
                        eventType: Int,
                        params: android.os.Bundle?
                    ) {}
                }
            )
        }

        if (listening) return

        try {

            val intent = Intent(
                RecognizerIntent.ACTION_RECOGNIZE_SPEECH
            )

            intent.putExtra(
                RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
            )

            intent.putExtra(
                RecognizerIntent.EXTRA_LANGUAGE,
                "en-IN"
            )

            intent.putExtra(
                RecognizerIntent.EXTRA_PARTIAL_RESULTS,
                true
            )

            intent.putExtra(
                RecognizerIntent.EXTRA_MAX_RESULTS,
                5
            )

            listening = true

            speechRecognizer?.startListening(intent)

        } catch (e: Exception) {

            listening = false

            Log.e(
                "Guardian",
                "Voice start failed",
                e
            )

            scheduleRestart()
        }
    }

    private fun processSpeech(results: android.os.Bundle?) {

        if (!voiceDetectionEnabled || !monitoringStarted) return

        val phrases = results?.getStringArrayList(
            SpeechRecognizer.RESULTS_RECOGNITION
        ) ?: return

        val distressWords = listOf(
            "help",
            "bachao",
            "madad",
            "bachaao",
            "save me",
            "help me",
            "stop"
        )

        val detected = phrases.any { phrase ->

            val normalized = phrase.lowercase()

            distressWords.any { word ->
                normalized.contains(word)
            }
        }

        val now = System.currentTimeMillis()

        if (
            detected &&
            now - lastVoiceAlert > voiceCooldown
        ) {

            lastVoiceAlert = now

            emitEvent(
                "VOICE_DISTRESS",
                "Possible distress voice detected"
            )

            Log.d(
                "Guardian",
                "Possible distress phrase detected"
            )
        }
    }

    private fun scheduleRestart() {

        handler.removeCallbacks(restartSpeech)

        if (monitoringStarted && voiceDetectionEnabled) {
            handler.postDelayed(
                restartSpeech,
                1500
            )
        }
    }

    private fun stopVoiceRecognition() {

        handler.removeCallbacks(restartSpeech)

        speechRecognizer?.stopListening()
        speechRecognizer?.cancel()
        speechRecognizer?.destroy()

        speechRecognizer = null
        listening = false
    }

    private fun stopMonitoring() {

        monitoringStarted = false

        stopVoiceRecognition()
        stopMotionMonitoring()

        stopForeground(STOP_FOREGROUND_REMOVE)

        Log.d(
            "Guardian",
            "Monitoring stopped"
        )
    }

    override fun onDestroy() {
        stopMonitoring()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? {
        return null
    }
}
