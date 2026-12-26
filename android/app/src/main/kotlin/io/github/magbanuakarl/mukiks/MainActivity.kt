package io.github.magbanuakarl.mukiks

import android.content.ContentUris
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.util.Size
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.GeneratedPluginRegistrant
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.Executors

class MainActivity : AudioServiceActivity() {
    private val channelName = "mukiks/media_store"
    private val executor = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        GeneratedPluginRegistrant.registerWith(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "querySongs" -> {
                        executor.execute {
                            try {
                                val songs = queryAudioFiles()
                                runOnUiThread { result.success(songs) }
                            } catch (e: Exception) {
                                runOnUiThread {
                                    result.error("MEDIA_STORE_ERROR", e.message, null)
                                }
                            }
                        }
                    }
                    "getAlbumArt" -> {
                        val contentUri = call.argument<String>("contentUri")
                        val albumId = call.argument<Number>("albumId")?.toLong()
                        val path = call.argument<String>("path")
                        executor.execute {
                            val bytes = loadAlbumArt(contentUri, albumId, path)
                            runOnUiThread { result.success(bytes) }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun queryAudioFiles(): List<Map<String, Any?>> {
        val songs = mutableListOf<Map<String, Any?>>()
        val collection = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
        } else {
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        }

        val projection = mutableListOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.ALBUM_ID,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.DATA,
            MediaStore.Audio.Media.DATE_ADDED
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            projection.add(MediaStore.Audio.Media.RELATIVE_PATH)
        }

        val selection = "${MediaStore.Audio.Media.IS_MUSIC} != 0"
        val sortOrder = "${MediaStore.Audio.Media.DATE_ADDED} DESC"

        contentResolver.query(
            collection,
            projection.toTypedArray(),
            selection,
            null,
            sortOrder
        )?.use { cursor ->
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val titleCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artistCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val albumCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
            val albumIdCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM_ID)
            val durationCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            val dataCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)
            val dateAddedCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_ADDED)
            val relPathCol = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                cursor.getColumnIndex(MediaStore.Audio.Media.RELATIVE_PATH)
            } else {
                -1
            }

            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                val title = cursor.getString(titleCol) ?: ""
                val artist = cursor.getString(artistCol) ?: ""
                val album = cursor.getString(albumCol) ?: ""
                val albumId = cursor.getLong(albumIdCol)
                val durationMs = cursor.getLong(durationCol)
                val dataPath = cursor.getString(dataCol) ?: ""
                val dateAddedSec = cursor.getLong(dateAddedCol)
                val contentUri = ContentUris.withAppendedId(
                    MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                    id
                ).toString()

                val folder = if (relPathCol >= 0) {
                    val rel = cursor.getString(relPathCol)?.trimEnd('/') ?: ""
                    rel.substringAfterLast('/', "").ifEmpty {
                        File(dataPath).parentFile?.name ?: "Music"
                    }
                } else {
                    File(dataPath).parentFile?.name ?: "Music"
                }

                songs.add(
                    mapOf(
                        "id" to id.toString(),
                        "title" to title,
                        "artist" to artist,
                        "album" to album,
                        "albumId" to albumId,
                        "durationMs" to durationMs,
                        "path" to dataPath,
                        "contentUri" to contentUri,
                        "dateAddedSec" to dateAddedSec,
                        "folder" to folder
                    )
                )
            }
        }
        return songs
    }

    private fun loadAlbumArt(contentUri: String?, albumId: Long?, path: String?): ByteArray? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && !contentUri.isNullOrEmpty()) {
            try {
                val bitmap = contentResolver.loadThumbnail(
                    Uri.parse(contentUri),
                    Size(512, 512),
                    null
                )
                val stream = ByteArrayOutputStream()
                bitmap.compress(Bitmap.CompressFormat.JPEG, 85, stream)
                bitmap.recycle()
                return stream.toByteArray()
            } catch (_: Exception) {
                // Fall through to MediaMetadataRetriever
            }
        }

        if (!path.isNullOrEmpty() && File(path).exists()) {
            val retriever = MediaMetadataRetriever()
            try {
                retriever.setDataSource(path)
                return retriever.embeddedPicture
            } catch (_: Exception) {
                return null
            } finally {
                try {
                    retriever.release()
                } catch (_: Exception) {}
            }
        }
        return null
    }
}
