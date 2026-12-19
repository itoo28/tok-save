package com.toksave.tiktok_downloader

import android.content.ContentValues
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    companion object {
        private const val MEDIA_CHANNEL = "com.toksave.tiktok_downloader/media_store"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MEDIA_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getCacheDir" -> {
                        result.success(applicationContext.cacheDir.absolutePath)
                    }
                    "saveAudioToMusic" -> {
                        val sourcePath = call.argument<String>("sourcePath")
                        val fileName = call.argument<String>("fileName")
                        if (sourcePath.isNullOrBlank() || fileName.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "sourcePath dan fileName wajib diisi.", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val savedLocation = saveAudioFile(sourcePath, fileName)
                            result.success(savedLocation)
                        } catch (e: Exception) {
                            result.error("SAVE_FAILED", e.message ?: "Gagal menyimpan audio.", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun saveAudioFile(sourcePath: String, fileName: String): String {
        val sourceFile = File(sourcePath)
        if (!sourceFile.exists()) {
            throw IllegalStateException("File sementara audio tidak ditemukan.")
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = applicationContext.contentResolver
            val values = ContentValues().apply {
                put(MediaStore.Audio.Media.DISPLAY_NAME, fileName)
                put(MediaStore.Audio.Media.MIME_TYPE, "audio/mpeg")
                put(
                    MediaStore.Audio.Media.RELATIVE_PATH,
                    "${Environment.DIRECTORY_MUSIC}/TokSave"
                )
                put(MediaStore.Audio.Media.IS_PENDING, 1)
            }

            val collection = MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
            val itemUri = resolver.insert(collection, values)
                ?: throw IllegalStateException("Tidak dapat membuat entri MediaStore untuk audio.")

            try {
                resolver.openOutputStream(itemUri)?.use { outStream ->
                    FileInputStream(sourceFile).use { inStream ->
                        inStream.copyTo(outStream)
                    }
                } ?: throw IllegalStateException("Gagal membuka stream penyimpanan audio.")

                values.clear()
                values.put(MediaStore.Audio.Media.IS_PENDING, 0)
                resolver.update(itemUri, values, null, null)
                return "Music/TokSave/$fileName"
            } catch (e: Exception) {
                resolver.delete(itemUri, null, null)
                throw e
            }
        } else {
            @Suppress("DEPRECATION")
            val musicDir = File(
                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_MUSIC),
                "TokSave"
            )
            if (!musicDir.exists() && !musicDir.mkdirs()) {
                throw IllegalStateException("Gagal membuat folder Music/TokSave.")
            }

            val destinationFile = File(musicDir, fileName)
            FileInputStream(sourceFile).use { inStream ->
                FileOutputStream(destinationFile).use { outStream ->
                    inStream.copyTo(outStream)
                }
            }

            MediaScannerConnection.scanFile(
                applicationContext,
                arrayOf(destinationFile.absolutePath),
                arrayOf("audio/mpeg"),
                null
            )
            return destinationFile.absolutePath
        }
    }
}
