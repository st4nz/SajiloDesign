package com.sajilodesign.app

import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.provider.Settings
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

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
                    "exportMp4" -> {
                        @Suppress("UNCHECKED_CAST")
                        val clips = (call.argument<List<Any?>>("clips") ?: emptyList())
                            .mapNotNull { it as? Map<String, Any?> }
                        val outW = call.argument<Int>("outputWidth") ?: 1080
                        val outH = call.argument<Int>("outputHeight") ?: 1920
                        val overlayPngPath = call.argument<String>("overlayPngPath")
                        VideoExporter.export(
                            context = this,
                            clips = clips,
                            outputWidth = outW,
                            outputHeight = outH,
                            overlayPngPath = overlayPngPath,
                            result = result,
                        )
                    }
                    else -> result.notImplemented()
                }
            }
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
