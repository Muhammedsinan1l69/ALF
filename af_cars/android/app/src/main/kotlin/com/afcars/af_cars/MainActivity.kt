package com.afcars.af_cars

import android.content.ClipData
import android.content.Intent
import android.net.Uri
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val whatsappChannel = "com.afcars.af_cars/whatsapp"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, whatsappChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "shareToWhatsApp" -> {
                        val packageName = call.argument<String>("package")
                        val message = call.argument<String>("message") ?: ""
                        val photoPath = call.argument<String>("photoPath")
                        result.success(shareToWhatsApp(packageName, message, photoPath))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Launches the exact WhatsApp app (normal or Business) with the vehicle
     * details as the caption and the compressed photo attached when present.
     * Returns false when the target app is not installed or no activity can
     * handle the intent, so Dart can fall back to the wa.me text link.
     */
    private fun shareToWhatsApp(targetPackage: String?, message: String, photoPath: String?): Boolean {
        return try {
            val intent = Intent(Intent.ACTION_SEND)
            var photoAttached = false
            if (!photoPath.isNullOrEmpty()) {
                val photo = File(photoPath)
                if (photo.exists() && photo.length() > 0) {
                    val uri: Uri = FileProvider.getUriForFile(
                        this,
                        "com.afcars.af_cars.fileprovider",
                        photo
                    )
                    // 1. Attach the image stream.
                    intent.putExtra(Intent.EXTRA_STREAM, uri)

                    // 2. Critical: set ClipData so Android grants read
                    // permission to WhatsApp on Android 10+.
                    intent.clipData = ClipData.newRawUri("image", uri)
                    intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)

                    // 3. Explicitly grant read permission to the target
                    // WhatsApp package.
                    if (!targetPackage.isNullOrEmpty()) {
                        grantUriPermission(
                            targetPackage,
                            uri,
                            Intent.FLAG_GRANT_READ_URI_PERMISSION
                        )
                    }
                    photoAttached = true
                }
            }
            intent.type = if (photoAttached) "image/*" else "text/plain"
            intent.putExtra(Intent.EXTRA_TEXT, message)

            if (!targetPackage.isNullOrEmpty()) {
                intent.setPackage(targetPackage)
                if (!isPackageInstalled(targetPackage)) return false
            }
            startActivity(intent)
            true
        } catch (exception: Exception) {
            false
        }
    }

    private fun isPackageInstalled(packageName: String): Boolean = try {
        packageManager.getPackageInfo(packageName, 0)
        true
    } catch (exception: Exception) {
        false
    }
}
