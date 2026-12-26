package com.sagor.extbox.data

import android.content.Context
import android.os.Build
import android.os.Environment
import android.os.storage.StorageManager
import java.io.File

fun scanRoots(context: Context): List<String> {
    val roots = mutableListOf<String>()
    val primary = Environment.getExternalStorageDirectory()
    if (primary != null) roots.add(primary.path)

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
        val sm = context.getSystemService(StorageManager::class.java)
        sm?.storageVolumes?.forEach { volume ->
            if (volume.isPrimary) return@forEach
            if (volume.state != Environment.MEDIA_MOUNTED) return@forEach
            @Suppress("DEPRECATION")
            val dir = volume.directory
            if (dir != null && dir.path !in roots) roots.add(dir.path)
        }
    } else {
        @Suppress("DEPRECATION")
        File("/storage").listFiles()?.forEach { f ->
            if (f.name != "emulated" && f.name != "self" && f.isDirectory && f.path !in roots) {
                roots.add(f.path)
            }
        }
    }
    return roots
}
