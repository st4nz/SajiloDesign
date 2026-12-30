package com.sajilodesign.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.MediaStore
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.UnstableApi
import androidx.media3.transformer.Composition
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.ProgressHolder
import androidx.media3.transformer.Transformer
import java.io.File

/** Immutable hand-off between MainActivity and [ExportService]. */
object ExportRequest {
    var clips: List<Map<String, Any?>> = emptyList()
    var outputWidth: Int = 1080
    var outputHeight: Int = 1920
    var overlayPngPath: String? = null
    var outputPath: String? = null
}

/** Shared status polled from Flutter while the export runs in background. */
object VideoExportState {
    @Volatile var state: String = "idle"
    @Volatile var progress: Float = 0f
    @Volatile var outputPath: String? = null
    @Volatile var error: String? = null
    @Volatile var savedToGallery: Boolean = false
    var cancel: (() -> Unit)? = null

    fun start(outputPath: String) {
        state = "running"
        progress = 0f
        this.outputPath = outputPath
        error = null
        savedToGallery = false
        cancel = null
    }
}

/** Runs the Media3 MP4 export as a foreground service so it survives the
 * activity being closed or backgrounded. */
@UnstableApi
class ExportService : Service() {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var transformer: Transformer? = null
    private var progressRunnable: Runnable? = null
    private var outputFile: File? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        ensureChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_CANCEL) {
            cancelRunning()
            return START_NOT_STICKY
        }
        startForeground(NOTIFICATION_ID, buildNotification(0))
        startExport()
        return START_NOT_STICKY
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    "Video downloads",
                    NotificationManager.IMPORTANCE_LOW,
                ),
            )
        }
    }

    private fun buildNotification(progress: Int): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setContentTitle("Downloading video")
            .setContentText("$progress%")
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setProgress(100, progress, false)
            .setOngoing(true)
            .build()
    }

    private fun startExport() {
        val clips = ExportRequest.clips
        val outPath = ExportRequest.outputPath
        if (clips.isEmpty() || outPath.isNullOrEmpty()) {
            fail("No clips to export.")
            return
        }
        val composition =
            VideoExporter.buildComposition(
                clips = clips,
                outputWidth = ExportRequest.outputWidth,
                outputHeight = ExportRequest.outputHeight,
                overlayPngPath = ExportRequest.overlayPngPath,
            )
        if (composition == null) {
            fail("Could not find source media files.")
            return
        }
        val outFile = File(outPath)
        outFile.parentFile?.mkdirs()
        outputFile = outFile
        VideoExportState.start(outPath)

        val listener =
            object : Transformer.Listener {
                override fun onCompleted(
                    composition: Composition,
                    exportResult: ExportResult,
                ) {
                    val saved = saveToGallery(outFile)
                    VideoExportState.progress = 1f
                    VideoExportState.outputPath = outFile.absolutePath
                    VideoExportState.savedToGallery = saved
                    VideoExportState.state = "done"
                    cleanup()
                    stopSelf()
                }

                override fun onError(
                    composition: Composition,
                    exportResult: ExportResult,
                    exportException: ExportException,
                ) {
                    if (VideoExportState.state == "canceled") return
                    outFile.delete()
                    fail(exportException.message ?: "MP4 export failed.")
                }
            }
        val built =
            Transformer.Builder(this)
                .setVideoMimeType(MimeTypes.VIDEO_H264)
                .addListener(listener)
                .build()
        transformer = built
        VideoExportState.cancel = { cancelRunning() }
        try {
            built.start(composition, outFile.absolutePath)
        } catch (e: Exception) {
            outFile.delete()
            fail(e.message ?: "Could not start export.")
            return
        }
        pollProgress()
    }

    private fun fail(message: String) {
        VideoExportState.state = "failed"
        VideoExportState.error = message
        videoExporterCleanup()
        cleanup()
        stopSelf()
    }

    private fun videoExporterCleanup() {
        VideoExporter.cleanupOverlayFile(ExportRequest.overlayPngPath)
        ExportRequest.overlayPngPath = null
    }

    private fun pollProgress() {
        val current = transformer ?: return
        val holder = ProgressHolder()
        val runnable =
            object : Runnable {
                override fun run() {
                    if (VideoExportState.state != "running") return
                    if (current.getProgress(holder) == Transformer.PROGRESS_STATE_AVAILABLE) {
                        val percent = holder.progress.coerceIn(0, 100)
                        VideoExportState.progress = percent / 100f
                        val manager =
                            getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                        manager.notify(NOTIFICATION_ID, buildNotification(percent))
                    }
                    mainHandler.postDelayed(this, 300)
                }
            }
        progressRunnable = runnable
        mainHandler.post(runnable)
    }

    private fun cancelRunning() {
        if (VideoExportState.state != "running") return
        transformer?.cancel()
        VideoExportState.state = "canceled"
        outputFile?.delete()
        videoExporterCleanup()
        cleanup()
        stopSelf()
    }

    private fun cleanup() {
        progressRunnable?.let { mainHandler.removeCallbacks(it) }
        progressRunnable = null
        transformer = null
        VideoExportState.cancel = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.cancel(NOTIFICATION_ID)
    }

    private fun saveToGallery(file: File): Boolean {
        if (!file.exists()) return false
        return try {
            val resolver = contentResolver
            val values =
                ContentValues().apply {
                    put(MediaStore.Video.Media.DISPLAY_NAME, file.name)
                    put(MediaStore.Video.Media.MIME_TYPE, "video/mp4")
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        put(
                            MediaStore.Video.Media.RELATIVE_PATH,
                            Environment.DIRECTORY_MOVIES + "/SajiloDesign",
                        )
                        put(MediaStore.Video.Media.IS_PENDING, 1)
                    }
                }
            val collection =
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    MediaStore.Video.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
                } else {
                    MediaStore.Video.Media.EXTERNAL_CONTENT_URI
                }
            val uri = resolver.insert(collection, values) ?: return false
            resolver.openOutputStream(uri)?.use { out ->
                file.inputStream().use { it.copyTo(out) }
            } ?: return false
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                values.clear()
                values.put(MediaStore.Video.Media.IS_PENDING, 0)
                resolver.update(uri, values, null, null)
            } else {
                MediaScannerConnection.scanFile(
                    this,
                    arrayOf(file.absolutePath),
                    arrayOf("video/mp4"),
                    null,
                )
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    companion object {
        const val ACTION_START = "com.sajilodesign.app.action.START_EXPORT"
        const val ACTION_CANCEL = "com.sajilodesign.app.action.CANCEL_EXPORT"
        private const val CHANNEL_ID = "video_export"
        private const val NOTIFICATION_ID = 4201
    }
}
