package com.example.scanner_app

import android.graphics.Bitmap
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(
            messenger,
            "scanner_app/scan_image",
            StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue()
        ).setMethodCallHandler { call, result ->
            if (call.method != "encodeWebp") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val width = call.argument<Int>("width")
            val height = call.argument<Int>("height")
            val pixels = call.argument<ByteArray>("pixels")
            if (width == null || height == null || pixels == null ||
                width <= 0 || height <= 0 ||
                width.toLong() * height * 4 != pixels.size.toLong()
            ) {
                result.error("invalid_image", "Invalid RGBA image", null)
                return@setMethodCallHandler
            }
            try {
                result.success(encodeWebp(pixels, width, height))
            } catch (error: Exception) {
                result.error("webp_failed", error.message, null)
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun encodeWebp(pixels: ByteArray, width: Int, height: Int): ByteArray {
        val argb = IntArray(width * height)
        for (index in argb.indices) {
            val offset = index * 4
            argb[index] = ((pixels[offset + 3].toInt() and 0xff) shl 24) or
                ((pixels[offset].toInt() and 0xff) shl 16) or
                ((pixels[offset + 1].toInt() and 0xff) shl 8) or
                (pixels[offset + 2].toInt() and 0xff)
        }
        val bitmap = Bitmap.createBitmap(argb, width, height, Bitmap.Config.ARGB_8888)
        try {
            val format = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                Bitmap.CompressFormat.WEBP_LOSSY
            } else {
                Bitmap.CompressFormat.WEBP
            }
            return ByteArrayOutputStream().use { output ->
                check(bitmap.compress(format, 85, output)) { "Android could not encode WebP" }
                output.toByteArray()
            }
        } finally {
            bitmap.recycle()
        }
    }
}
