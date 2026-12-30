package com.sajilodesign.app

import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import android.provider.Settings
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private val channelName = "com.sajilodesign.app/updater"
    private val shareChannelName = "com.sajilodesign.app/share"
    private val videoChannelName = "com.sajilodesign.app/video"
    private val sharedMediaChannelName = "com.sajilodesign.app/shared_media"
    private var sharedMediaChannel: MethodChannel? = null
    private var shareIntentHandled = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val mediaChannel =
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, sharedMediaChannelName)
        mediaChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getSharedMedia" -> {
                    val sharedIntent = intent
                    if (sharedIntent != null &&
                        sharedIntent.isMediaShareIntent() &&
                        !shareIntentHandled
                    ) {
                        shareIntentHandled = true
                        copySharedMedia(sharedIntent) { media ->
                            runOnUiThread { result.success(media) }
                        }
                    } else {
                        result.success(emptyList<Map<String, Any>>())
                    }
                }
                else -> result.notImplemented()
            }
        }
        sharedMediaChannel = mediaChannel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "abi" -> result.success(Build.SUPPORTED_ABIS.firstOrNull() ?: "arm64-v8a")
                    "install" -> installApk(call.argument<String>("path"), result)
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, shareChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "installedApps" -> {
                        val packages = call.argument<List<String>>("packages") ?: emptyList()
                        val installed = packages.filter { pkg -> isAppInstalled(pkg) }
                        result.success(installed)
                    }
                    "shareToPackage" -> shareToPackage(
                        path = call.argument<String>("path"),
                        mimeType = call.argument<String>("mimeType") ?: "image/png",
                        targetPackage = call.argument<String>("packageName"),
                        result = result,
                    )
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, videoChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "probeAndThumbnails" -> {
                        val path = call.argument<String>("path")
                        val count = (call.argument<Int>("count") ?: 6).coerceIn(1, 12)
                        if (path == null) {
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        Thread {
                            val payload = extractVideoMetadata(path, count)
                            runOnUiThread { result.success(payload) }
                        }.start()
                    }
                    "startExportMp4" -> {
                        val rawClips = call.argument<List<Any?>>("clips") ?: emptyList()
                        val clips = rawClips.mapNotNull { entry ->
                            (entry as? Map<*, *>)?.entries?.associate { (k, v) ->
                                (k as? String ?: "") to v
                            }
                        }
                        val outW = call.argument<Int>("outputWidth") ?: 1080
                        val outH = call.argument<Int>("outputHeight") ?: 1920
                        val overlayPngPath = call.argument<String>("overlayPngPath")
                        if (clips.isEmpty()) {
                            result.error("no_clips", "No clips to export.", null)
                            return@setMethodCallHandler
                        }
                        if (VideoExportState.state == "running") {
                            result.error("busy", "A download is already running.", null)
                            return@setMethodCallHandler
                        }
                        val outDir = File(cacheDir, "exports").apply { mkdirs() }
                        val outFile = File(outDir, "sajilo_${System.currentTimeMillis()}.mp4")
                        ExportRequest.clips = clips
                        ExportRequest.outputWidth = outW
                        ExportRequest.outputHeight = outH
                        ExportRequest.overlayPngPath = overlayPngPath
                        ExportRequest.outputPath = outFile.absolutePath
                        VideoExportState.start(outFile.absolutePath)
                        ContextCompat.startForegroundService(
                            this,
                            Intent(this, ExportService::class.java).setAction(ExportService.ACTION_START),
                        )
                        result.success(true)
                    }
                    "getExportStatus" -> {
                        result.success(
                            mapOf<String, Any?>(
                                "state" to VideoExportState.state,
                                "progress" to VideoExportState.progress.toDouble(),
                                "outputPath" to VideoExportState.outputPath,
                                "error" to VideoExportState.error,
                                "savedToGallery" to VideoExportState.savedToGallery,
                            ),
                        )
                    }
                    "cancelExport" -> {
                        VideoExportState.cancel?.invoke()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (!intent.isMediaShareIntent()) return
        val channel = sharedMediaChannel
        if (channel == null) {
            shareIntentHandled = false
            return
        }
        shareIntentHandled = true
        copySharedMedia(intent) { media ->
            runOnUiThread { channel.invokeMethod("onSharedMedia", media) }
        }
    }

    private fun Intent.isMediaShareIntent(): Boolean =
        action == Intent.ACTION_SEND && type?.let {
            it.startsWith("image/") || it.startsWith("video/")
        } == true

    private fun copySharedMedia(intent: Intent, onDone: (List<Map<String, Any>>) -> Unit) {
        @Suppress("DEPRECATION")
        val uri = intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
        if (uri == null) {
            onDone(emptyList())
            return
        }
        Thread {
            val media =
                try {
                    copySharedUri(uri, intent.type)
                } catch (_: Exception) {
                    null
                }
            onDone(listOfNotNull(media))
        }.start()
    }

    private fun copySharedUri(uri: Uri, declaredMime: String?): Map<String, Any>? {
        val resolver = contentResolver
        val mime =
            declaredMime?.takeIf { it.contains('/') && it != "*/*" }
                ?: resolver.getType(uri)
                ?: return null
        val isVideo = mime.startsWith("video/")
        if (!isVideo && !mime.startsWith("image/")) return null
        val uploads = File(filesDir, "uploads").apply { mkdirs() }
        val rawName = queryDisplayName(uri) ?: uri.lastPathSegment.orEmpty()
        val stem =
            rawName.substringBeforeLast('.', rawName)
                .replace(Regex("[^A-Za-z0-9_-]+"), "_")
                .trim('_')
                .take(40)
                .ifEmpty { if (isVideo) "video" else "photo" }
        val extension = extensionForMime(mime, isVideo)
        val dest = File(uploads, "${System.currentTimeMillis() * 1000L}_$stem.$extension")
        val input = resolver.openInputStream(uri) ?: return null
        input.use { source ->
            FileOutputStream(dest).use { sink -> source.copyTo(sink) }
        }
        var width = 0
        var height = 0
        if (!isVideo) {
            val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            try {
                resolver.openInputStream(uri)?.use {
                    BitmapFactory.decodeStream(it, null, options)
                }
                width = options.outWidth.coerceAtLeast(0)
                height = options.outHeight.coerceAtLeast(0)
            } catch (_: Exception) {}
        }
        return mapOf(
            "path" to dest.absolutePath,
            "mimeType" to mime,
            "width" to width,
            "height" to height,
        )
    }

    private fun queryDisplayName(uri: Uri): String? {
        return try {
            contentResolver
                .query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { cursor ->
                    if (!cursor.moveToFirst()) return@use null
                    val index = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (index >= 0) cursor.getString(index) else null
                }
        } catch (_: Exception) {
            null
        }
    }

    private fun extensionForMime(mime: String, isVideo: Boolean): String {
        val lower = mime.lowercase()
        val byMime =
            mapOf(
                "image/jpeg" to "jpg",
                "image/jpg" to "jpg",
                "image/png" to "png",
                "image/webp" to "webp",
                "image/gif" to "gif",
                "video/mp4" to "mp4",
                "video/quicktime" to "mov",
                "video/webm" to "webm",
                "video/x-matroska" to "mkv",
            )
        byMime[lower]?.let { return it }
        val subtype =
            lower
                .substringAfter('/')
                .substringBefore(';')
                .substringBefore('+')
        return subtype.takeIf { it.matches(Regex("[a-z0-9]+")) }
            ?: if (isVideo) "mp4" else "jpg"
    }

    private fun extractVideoMetadata(path: String, count: Int): Map<String, Any>? {
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(path)
            val durationMs =
                retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
                    ?.toLongOrNull() ?: 0L
            val rawWidth =
                retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)
                    ?.toIntOrNull() ?: 0
            val rawHeight =
                retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)
                    ?.toIntOrNull() ?: 0
            val rotation =
                retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)
                    ?.toIntOrNull() ?: 0
            val rotated = rotation == 90 || rotation == 270
            val width = if (rotated) rawHeight else rawWidth
            val height = if (rotated) rawWidth else rawHeight
            val outDir = File(cacheDir, "video_thumbs").apply { mkdirs() }
            val stamp = path.hashCode().toUInt().toString(16)
            val thumbs = mutableListOf<String>()
            val step = if (count <= 1 || durationMs <= 0L) 0L else durationMs / count
            for (i in 0 until count) {
                val rawTimeMs = if (durationMs <= 0L) 0L else (i * step + step / 2).coerceIn(0L, durationMs)
                val timeUs = rawTimeMs * 1000L
                val raw = retriever.getFrameAtTime(timeUs, MediaMetadataRetriever.OPTION_CLOSEST_SYNC)
                    ?: continue
                val maxSide = 160
                val scale = maxSide.toFloat() / maxOf(raw.width, raw.height).coerceAtLeast(1)
                val bmp = if (scale < 1f) {
                    Bitmap.createScaledBitmap(
                        raw,
                        (raw.width * scale).toInt().coerceAtLeast(1),
                        (raw.height * scale).toInt().coerceAtLeast(1),
                        true,
                    )
                } else {
                    raw
                }
                val file = File(outDir, "${stamp}_$i.jpg")
                FileOutputStream(file).use { bmp.compress(Bitmap.CompressFormat.JPEG, 72, it) }
                if (bmp !== raw) bmp.recycle()
                raw.recycle()
                thumbs.add(file.absolutePath)
            }
            mapOf(
                "durationMs" to durationMs,
                "width" to width,
                "height" to height,
                "thumbnails" to thumbs,
            )
        } catch (_: Exception) {
            null
        } finally {
            try {
                retriever.release()
            } catch (_: Exception) {}
        }
    }

    private fun isAppInstalled(pkg: String): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(pkg, PackageManager.PackageInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(pkg, 0)
            }
            true
        } catch (_: PackageManager.NameNotFoundException) {
            false
        }
    }

    private fun shareToPackage(
        path: String?,
        mimeType: String,
        targetPackage: String?,
        result: MethodChannel.Result,
    ) {
        if (path == null || targetPackage == null) {
            result.success(false)
            return
        }
        try {
            val uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                File(path),
            )
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = mimeType
                putExtra(Intent.EXTRA_STREAM, uri)
                setPackage(targetPackage)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            if (intent.resolveActivity(packageManager) == null) {
                result.success(false)
                return
            }
            startActivity(intent)
            result.success(true)
        } catch (_: Exception) {
            result.success(false)
        }
    }

    private fun installApk(path: String?, result: MethodChannel.Result) {
        if (path == null) {
            result.error("args", "Missing APK path", null)
            return
        }
        if (!packageManager.canRequestPackageInstalls()) {
            try {
                startActivity(
                    Intent(
                        Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                        Uri.parse("package:$packageName"),
                    ),
                )
                result.success("permission")
            } catch (error: Exception) {
                result.error("permission", error.message ?: "Cannot open install settings", null)
            }
            return
        }
        try {
            val uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                File(path),
            )
            startActivity(
                Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(uri, "application/vnd.android.package-archive")
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                },
            )
            result.success("opened")
        } catch (error: Exception) {
            result.error("install", error.message, null)
        }
    }
}
