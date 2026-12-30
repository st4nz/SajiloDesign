package com.sajilodesign.app

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.audio.SpeedChangingAudioProcessor
import androidx.media3.common.audio.SpeedProvider
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.BitmapOverlay
import androidx.media3.effect.OverlayEffect
import androidx.media3.effect.Presentation
import androidx.media3.effect.SpeedChangeEffect
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EditedMediaItemSequence
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.Transformer
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.math.abs
import kotlin.math.roundToInt

/**
 * Hardware-accelerated MP4 exporter built on Jetpack Media3 Transformer
 * (matching `video_player_android`'s bundled Media3 1.9.2).
 *
 * Supports sequential trimmed clips, per-clip mute and speed changes, target
 * output resolution (480p / 720p / 1080p), and an optional transparent PNG
 * canvas overlay composited over every frame.
 */
@UnstableApi
object VideoExporter {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var activeTransformer: Transformer? = null

    fun export(
        context: Context,
        clips: List<Map<String, Any?>>,
        outputWidth: Int,
        outputHeight: Int,
        overlayPngPath: String?,
        result: MethodChannel.Result,
    ) {
        if (clips.isEmpty()) {
            result.error("no_clips", "No video clips to export.", null)
            return
        }
        val safeW = ((outputWidth.coerceIn(240, 2160) + 1) / 2) * 2
        val safeH = ((outputHeight.coerceIn(240, 2160) + 1) / 2) * 2

        val overlayBitmap: Bitmap? = overlayPngPath
            ?.takeIf { it.isNotEmpty() && File(it).exists() }
            ?.let { BitmapFactory.decodeFile(it) }

        val overlayEffect: OverlayEffect? = overlayBitmap?.let { bmp ->
            OverlayEffect(listOf(BitmapOverlay.createStaticBitmapOverlay(bmp)))
        }

        val presentation = Presentation.createForWidthAndHeight(
            safeW,
            safeH,
            Presentation.LAYOUT_SCALE_TO_FIT,
        )

        val editedItems = mutableListOf<EditedMediaItem>()
        for (raw in clips) {
            val path = raw["path"] as? String ?: continue
            if (path.isEmpty()) continue
            val file = File(path)
            if (!file.exists()) continue

            val trimStartMs = (raw["trimStartMs"] as? Number)?.toLong()?.coerceAtLeast(0L) ?: 0L
            val trimEndMs = (raw["trimEndMs"] as? Number)?.toLong() ?: 0L
            val muted = raw["muted"] as? Boolean ?: false
            val speed = ((raw["speed"] as? Number)?.toFloat() ?: 1f).coerceIn(0.25f, 4f)

            val mediaItemBuilder = MediaItem.Builder().setUri(Uri.fromFile(file))
            if (trimStartMs > 0L || trimEndMs > trimStartMs) {
                val clipCfg = MediaItem.ClippingConfiguration.Builder()
                    .setStartPositionMs(trimStartMs)
                if (trimEndMs > trimStartMs) {
                    clipCfg.setEndPositionMs(trimEndMs)
                }
                mediaItemBuilder.setClippingConfiguration(clipCfg.build())
            }

            val videoEffects = mutableListOf<androidx.media3.common.Effect>()
            val audioProcessors = mutableListOf<androidx.media3.common.audio.AudioProcessor>()
            if (abs(speed - 1f) > 0.01f) {
                val speedProvider = object : SpeedProvider {
                    override fun getSpeed(timeUs: Long): Float = speed
                    override fun getNextSpeedChangeTimeUs(timeUs: Long): Long = C.TIME_UNSET
                }
                videoEffects.add(SpeedChangeEffect(speedProvider))
                if (!muted) {
                    audioProcessors.add(SpeedChangingAudioProcessor(speedProvider))
                }
            }
            videoEffects.add(presentation)

            editedItems.add(
                EditedMediaItem.Builder(mediaItemBuilder.build())
                    .setRemoveAudio(muted)
                    .setEffects(Effects(audioProcessors, videoEffects))
                    .build(),
            )
        }

        if (editedItems.isEmpty()) {
            overlayBitmap?.recycle()
            cleanupOverlayFile(overlayPngPath)
            result.error("missing_files", "Could not find source video files.", null)
            return
        }

        val outDir = File(context.cacheDir, "exports").apply { mkdirs() }
        val outFile = File(outDir, "sajilo_${System.currentTimeMillis()}.mp4")
        val sequence = EditedMediaItemSequence.withAudioAndVideoFrom(editedItems)
        val compositionBuilder = Composition.Builder(sequence)
        if (overlayEffect != null) {
            compositionBuilder.setEffects(Effects(emptyList(), listOf(overlayEffect)))
        }
        val composition = compositionBuilder.build()

        mainHandler.post {
            activeTransformer?.cancel()
            var settled = false
            fun finishCleanup() {
                activeTransformer = null
                overlayBitmap?.recycle()
                cleanupOverlayFile(overlayPngPath)
            }

            val transformer = Transformer.Builder(context)
                .setVideoMimeType(MimeTypes.VIDEO_H264)
                .addListener(
                    object : Transformer.Listener {
                        override fun onCompleted(
                            composition: Composition,
                            exportResult: ExportResult,
                        ) {
                            if (settled) return
                            settled = true
                            finishCleanup()
                            result.success(outFile.absolutePath)
                        }

                        override fun onError(
                            composition: Composition,
                            exportResult: ExportResult,
                            exportException: ExportException,
                        ) {
                            if (settled) return
                            settled = true
                            finishCleanup()
                            outFile.delete()
                            result.error(
                                "export_failed",
                                exportException.message ?: "MP4 export failed.",
                                exportException.errorCodeName,
                            )
                        }
                    },
                )
                .build()

            activeTransformer = transformer
            try {
                transformer.start(composition, outFile.absolutePath)
            } catch (e: Exception) {
                if (!settled) {
                    settled = true
                    finishCleanup()
                    outFile.delete()
                    result.error("export_start_failed", e.message ?: "Could not start export.", null)
                }
            }
        }
    }

    /**
     * Renders a still image as a silent [durationMs] H.264 MP4 clip using
     * Media3 Transformer's image input support.
     */
    @UnstableApi
    fun imageToClip(
        context: Context,
        imagePath: String,
        durationMs: Long,
        result: MethodChannel.Result,
    ) {
        val file = File(imagePath)
        if (!file.exists()) {
            result.error("missing_file", "Image file not found.", null)
            return
        }
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(imagePath, bounds)
        val srcW = bounds.outWidth.coerceAtLeast(1)
        val srcH = bounds.outHeight.coerceAtLeast(1)
        val scale = minOf(1f, 1080f / maxOf(srcW, srcH))
        val outW = (((srcW * scale).roundToInt().coerceAtLeast(2) + 1) / 2) * 2
        val outH = (((srcH * scale).roundToInt().coerceAtLeast(2) + 1) / 2) * 2
        val presentation =
            Presentation.createForWidthAndHeight(
                outW,
                outH,
                Presentation.LAYOUT_SCALE_TO_FIT,
            )
        val mediaItem =
            MediaItem.Builder()
                .setUri(Uri.fromFile(file))
                .setImageDurationMs(durationMs)
                .build()
        val editedItem =
            EditedMediaItem.Builder(mediaItem)
                .setFrameRate(30)
                .setEffects(Effects(emptyList(), listOf(presentation)))
                .build()
        val sequence = EditedMediaItemSequence.withAudioAndVideoFrom(listOf(editedItem))
        val composition = Composition.Builder(sequence).build()
        val uploads = File(context.filesDir, "uploads").apply { mkdirs() }
        val outFile = File(uploads, "sajilo_image_${System.currentTimeMillis()}.mp4")

        mainHandler.post {
            var settled = false
            val transformer =
                Transformer.Builder(context)
                    .setVideoMimeType(MimeTypes.VIDEO_H264)
                    .addListener(
                        object : Transformer.Listener {
                            override fun onCompleted(
                                composition: Composition,
                                exportResult: ExportResult,
                            ) {
                                if (settled) return
                                settled = true
                                result.success(outFile.absolutePath)
                            }

                            override fun onError(
                                composition: Composition,
                                exportResult: ExportResult,
                                exportException: ExportException,
                            ) {
                                if (settled) return
                                settled = true
                                outFile.delete()
                                result.error(
                                    "image_clip_failed",
                                    exportException.message ?: "Could not create image clip.",
                                    exportException.errorCodeName,
                                )
                            }
                        },
                    )
                    .build()
            try {
                transformer.start(composition, outFile.absolutePath)
            } catch (e: Exception) {
                if (!settled) {
                    settled = true
                    outFile.delete()
                    result.error(
                        "image_clip_start_failed",
                        e.message ?: "Could not start image clip export.",
                        null,
                    )
                }
            }
        }
    }

    private fun cleanupOverlayFile(path: String?) {
        if (path.isNullOrEmpty()) return
        try {
            File(path).delete()
        } catch (_: Exception) {}
    }
}
