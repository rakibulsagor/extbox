package com.sagor.extbox.ui.common

import androidx.compose.ui.graphics.Color
import com.sagor.extbox.ui.theme.CategoryHues
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

val FORMAT_ICON_KEYS: List<String> = listOf(
    "file", "pdf", "image", "photo", "table", "sheet", "doc", "text", "note",
    "slides", "video", "movie", "audio", "music", "zip", "archive", "apk",
    "book", "code", "folder", "design", "map", "mail", "calendar",
    "database", "font", "game", "key", "package", "print", "settings", "star"
)

val FORMAT_COLORS: List<Long> = CategoryHues.paletteArgb

fun formatBytes(bytes: Long): String {
    if (bytes < 1024) return "$bytes B"
    val units = listOf("KB", "MB", "GB", "TB")
    var value = bytes.toDouble() / 1024.0
    var index = 0
    while (value >= 1024.0 && index < units.size - 1) {
        value /= 1024.0
        index++
    }
    return if (value >= 100.0) {
        String.format(Locale.US, "%.0f %s", value, units[index])
    } else {
        String.format(Locale.US, "%.1f %s", value, units[index])
    }
}

fun formatDate(epochMs: Long): String {
    if (epochMs <= 0) return "Unknown"
    return try {
        SimpleDateFormat("yyyy-MM-dd HH:mm", Locale.getDefault()).format(Date(epochMs))
    } catch (_: Exception) {
        "Unknown"
    }
}

fun parentFolderName(path: String): String {
    val parent = path.substringBeforeLast('/', "")
    val name = parent.substringAfterLast('/')
    return name.ifEmpty { "/" }
}

fun extLabel(ext: String): String = if (ext.isEmpty()) "No extension" else ".${ext.lowercase(Locale.US)}"

fun extTitle(ext: String): String = extLabel(ext)

fun colorLong(argb: Long): androidx.compose.ui.graphics.Color =
    androidx.compose.ui.graphics.Color(argb.toInt())

fun categoryColor(argb: Long): androidx.compose.ui.graphics.Color =
    androidx.compose.ui.graphics.Color(argb.toInt())

fun iconKeyForExt(ext: String): String = when (ext.lowercase(Locale.US)) {
    "pdf" -> "pdf"
    "png", "jpg", "jpeg" -> "image"
    "csv" -> "table"
    "docx" -> "doc"
    "xlsx" -> "sheet"
    "pptx" -> "slides"
    "txt" -> "text"
    "mp4" -> "video"
    "mp3" -> "audio"
    "zip" -> "zip"
    "apk" -> "apk"
    else -> "file"
}

fun hueForExt(ext: String): Color = when (ext.lowercase(Locale.US)) {
    "pdf" -> CategoryHues.pdf
    "png", "jpg", "jpeg" -> CategoryHues.image
    "csv" -> CategoryHues.data
    "txt" -> CategoryHues.text
    "docx", "xlsx", "pptx" -> CategoryHues.business
    "mp4", "mp3" -> CategoryHues.files
    "zip", "apk" -> CategoryHues.utility
    else -> CategoryHues.neutral
}
