package com.sajilodesign.app

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.util.UnstableApi
import androidx.media3.common.audio.SpeedChangingAudioProcessor
import androidx.media3.common.audio.SpeedProvider
import androidx.media3.effect.BitmapOverlay
import androidx.media3.effect.OverlayEffect
import androidx.media3.effect.Presentation
import androidx.media3.effect.SpeedChangeEffect
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EditedMediaItemSequence
import androidx.media3.transformer.Effects
import java.io.File
import kotlin.math.abs

/**
 * Builds the Media3 [Composition] used for MP4 export (matching
 * `video_player_android`'s bundled Media3 1.9.2).
 *
 * Supports sequential trimmed video/image clips, per-clip mute and speed
 * changes, target output resolution (480p / 720p / 1080p), and an optional
 * transparent PNG canvas overlay composited over every frame.
 */
@UnstableApi
object VideoExporter {
    fun buildComposition(
        clips: List<Map<String, Any?>>,
        outputWidth: Int,
        outputHeight: Int,
        overlayPngPath: String?,
    ): Composition? {
        if (clips.isEmpty()) return null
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

            if (raw["image"] as? Boolean == true) {
                val durationMs = trimEndMs.coerceAtLeast(500L)
                val imageItem =
                    MediaItem.Builder()
                        .setUri(Uri.fromFile(file))
                        .setImageDurationMs(durationMs)
                        .build()
                editedItems.add(
                    EditedMediaItem.Builder(imageItem)
                        .setFrameRate(30)
                        .setEffects(Effects(emptyList(), listOf(presentation)))
                        .build(),
                )
                continue
            }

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

        if (editedItems.isEmpty()) return null

        val sequence = EditedMediaItemSequence.withAudioAndVideoFrom(editedItems)
        val compositionBuilder = Composition.Builder(sequence)
        if (overlayEffect != null) {
            compositionBuilder.setEffects(Effects(emptyList(), listOf(overlayEffect)))
        }
        return compositionBuilder.build()
    }

    fun cleanupOverlayFile(path: String?) {
        if (path.isNullOrEmpty()) return
        try {
            File(path).delete()
        } catch (_: Exception) {}
    }
}
