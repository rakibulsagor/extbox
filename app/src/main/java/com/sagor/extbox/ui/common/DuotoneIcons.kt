package com.sagor.extbox.ui.common

import androidx.compose.foundation.Canvas
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.RoundRect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.lerp
import com.sagor.extbox.ui.theme.LocalBenchPalette
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

private data class IconSpec(
    val s: Float,
    val ox: Float,
    val oy: Float,
    val stroke: Color,
    val face: Color,
    val back: Color,
    val accent: Color,
    val pen: Stroke,
) {
    fun x(v: Float) = ox + v * s
    fun y(v: Float) = oy + v * s
    fun d(v: Float) = v * s
    fun pt(vx: Float, vy: Float) = Offset(x(vx), y(vy))
}

@Composable
fun DuotoneIcon(
    key: String,
    accent: Color,
    modifier: Modifier = Modifier,
) {
    val palette = LocalBenchPalette.current
    val face = if (palette.isDark) palette.surface2 else palette.surface
    val back = lerp(face, accent, if (palette.isDark) 0.34f else 0.24f)
    val strokeColor = palette.ink

    Canvas(modifier = modifier) {
        val dim = size.minDimension
        val s = dim / 32f
        val spec = IconSpec(
            s = s,
            ox = (size.width - dim) / 2f,
            oy = (size.height - dim) / 2f,
            stroke = strokeColor,
            face = face,
            back = back,
            accent = accent,
            pen = Stroke(width = 1.65f * s, cap = StrokeCap.Round, join = StrokeJoin.Round),
        )
        drawIconByKey(key, spec)
    }
}

private fun DrawScope.drawIconByKey(key: String, c: IconSpec) {
    when (key) {
        "pdf" -> drawPdf(c)
        "text" -> drawTextDoc(c)
        "doc" -> drawDoc(c)
        "note" -> drawNote(c)
        "image" -> drawImage(c)
        "photo" -> drawPhoto(c)
        "table" -> drawTable(c)
        "sheet" -> drawSheet(c)
        "slides" -> drawSlides(c)
        "video" -> drawVideo(c)
        "movie" -> drawMovie(c)
        "audio" -> drawAudio(c)
        "music" -> drawMusic(c)
        "zip" -> drawZip(c)
        "archive" -> drawArchive(c)
        "apk" -> drawApk(c)
        "book" -> drawBook(c)
        "code" -> drawCode(c)
        "folder" -> drawFolder(c)
        "design" -> drawDesign(c)
        "map" -> drawMap(c)
        "mail" -> drawMail(c)
        "calendar" -> drawCalendar(c)
        "database" -> drawDatabase(c)
        "font" -> drawFont(c)
        "game" -> drawGame(c)
        "key" -> drawKey(c)
        "package" -> drawPackage(c)
        "print" -> drawPrint(c)
        "settings" -> drawSettings(c)
        "star" -> drawStar(c)
        else -> drawFile(c)
    }
}

private fun roundBoxPath(
    c: IconSpec,
    l: Float,
    t: Float,
    r: Float,
    b: Float,
    rad: Float,
    dx: Float = 0f,
    dy: Float = 0f,
): Path = Path().apply {
    addRoundRect(
        RoundRect(
            rect = Rect(c.x(l + dx), c.y(t + dy), c.x(r + dx), c.y(b + dy)),
            cornerRadius = CornerRadius(c.d(rad)),
        )
    )
}

private fun foldedDocPath(
    c: IconSpec,
    l: Float,
    t: Float,
    r: Float,
    b: Float,
    fold: Float,
    rad: Float,
    dx: Float = 0f,
    dy: Float = 0f,
): Path = Path().apply {
    val x0 = c.x(l + dx)
    val y0 = c.y(t + dy)
    val x1 = c.x(r + dx)
    val y1 = c.y(b + dy)
    val cr = c.d(rad)
    val fd = c.d(fold)
    moveTo(x0 + cr, y0)
    lineTo(x1 - fd, y0)
    lineTo(x1, y0 + fd)
    lineTo(x1, y1 - cr)
    quadraticTo(x1, y1, x1 - cr, y1)
    lineTo(x0 + cr, y1)
    quadraticTo(x0, y1, x0, y1 - cr)
    lineTo(x0, y0 + cr)
    quadraticTo(x0, y0, x0 + cr, y0)
    close()
}

private fun DrawScope.drawOffset(
    c: IconSpec,
    dx: Float = 2.2f,
    dy: Float = 2.2f,
    build: (Float, Float) -> Path,
    inner: DrawScope.() -> Unit = {},
) {
    val backPath = build(dx, dy)
    drawPath(backPath, color = c.back)
    drawPath(backPath, color = c.stroke, style = c.pen)

    val frontPath = build(0f, 0f)
    drawPath(frontPath, color = c.face)
    inner()
    drawPath(frontPath, color = c.stroke, style = c.pen)
}

private fun DrawScope.drawFoldCorner(c: IconSpec, r: Float, t: Float, fold: Float) {
    val p = Path().apply {
        moveTo(c.x(r - fold), c.y(t))
        lineTo(c.x(r - fold), c.y(t + fold))
        lineTo(c.x(r), c.y(t + fold))
        close()
    }
    drawPath(p, color = c.back)
    drawLine(c.stroke, c.pt(r - fold, t), c.pt(r - fold, t + fold), c.pen.width, StrokeCap.Round)
    drawLine(c.stroke, c.pt(r - fold, t + fold), c.pt(r, t + fold), c.pen.width, StrokeCap.Round)
}

private fun DrawScope.line(c: IconSpec, x1: Float, y1: Float, x2: Float, y2: Float) {
    drawLine(c.stroke, c.pt(x1, y1), c.pt(x2, y2), c.pen.width, StrokeCap.Round)
}

private fun DrawScope.drawFile(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> foldedDocPath(c, 5.5f, 3.5f, 23.5f, 26.5f, 5.5f, 2.5f, dx, dy) }) {
        val fold = Path().apply {
            moveTo(c.x(18f), c.y(3.5f))
            lineTo(c.x(18f), c.y(9f))
            lineTo(c.x(23.5f), c.y(9f))
            close()
        }
        drawPath(fold, color = c.accent)
        line(c, 18f, 3.5f, 18f, 9f)
        line(c, 18f, 9f, 23.5f, 9f)
        line(c, 9.5f, 15f, 19.5f, 15f)
        line(c, 9.5f, 19.5f, 17f, 19.5f)
    }
}

private fun DrawScope.drawPdf(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> foldedDocPath(c, 5.5f, 3.5f, 23.5f, 26.5f, 5.5f, 2.5f, dx, dy) }) {
        drawFoldCorner(c, 23.5f, 3.5f, 5.5f)
        drawRect(c.accent, c.pt(5.5f, 12.5f), Size(c.d(18f), c.d(6f)))
        line(c, 5.5f, 12.5f, 23.5f, 12.5f)
        line(c, 5.5f, 18.5f, 23.5f, 18.5f)
        line(c, 9.5f, 15.5f, 15.5f, 15.5f)
        line(c, 9.5f, 22.2f, 19.5f, 22.2f)
    }
}

private fun DrawScope.drawTextDoc(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 5.5f, 3.5f, 23.5f, 26.5f, 2.8f, dx, dy) }) {
        val pill = roundBoxPath(c, 8.8f, 7f, 16.2f, 10.4f, 1.0f)
        drawPath(pill, color = c.accent)
        drawPath(pill, color = c.stroke, style = c.pen)
        line(c, 8.8f, 14f, 20.2f, 14f)
        line(c, 8.8f, 17.8f, 20.2f, 17.8f)
        line(c, 8.8f, 21.6f, 17f, 21.6f)
    }
}

private fun topBandPath(
    c: IconSpec,
    l: Float,
    t: Float,
    r: Float,
    b: Float,
    rad: Float,
): Path = Path().apply {
    val cr = CornerRadius(c.d(rad))
    addRoundRect(
        RoundRect(
            rect = Rect(c.x(l), c.y(t), c.x(r), c.y(b)),
            topLeft = cr,
            topRight = cr,
        )
    )
}

private fun leftBandPath(
    c: IconSpec,
    l: Float,
    t: Float,
    r: Float,
    b: Float,
    rad: Float,
): Path = Path().apply {
    val cr = CornerRadius(c.d(rad))
    addRoundRect(
        RoundRect(
            rect = Rect(c.x(l), c.y(t), c.x(r), c.y(b)),
            topLeft = cr,
            bottomLeft = cr,
        )
    )
}

private fun DrawScope.drawDoc(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 5.5f, 3.5f, 23.5f, 26.5f, 2.8f, dx, dy) }) {
        drawPath(topBandPath(c, 5.5f, 3.5f, 23.5f, 10.5f, 2.8f), color = c.accent)
        line(c, 5.5f, 10.5f, 23.5f, 10.5f)
        line(c, 9f, 14.5f, 20f, 14.5f)
        line(c, 9f, 18.5f, 20f, 18.5f)
        line(c, 9f, 22.5f, 15.5f, 22.5f)
    }
}

private fun DrawScope.drawNote(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 5f, 4.5f, 24.5f, 25f, 2.6f, dx, dy) }) {
        drawPath(topBandPath(c, 5f, 4.5f, 24.5f, 9.8f, 2.6f), color = c.accent)
        line(c, 5f, 9.8f, 24.5f, 9.8f)
        line(c, 8.8f, 14f, 20.5f, 14f)
        line(c, 8.8f, 18f, 20.5f, 18f)
        line(c, 8.8f, 21.8f, 16f, 21.8f)
    }
}

private fun DrawScope.drawImage(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 4.5f, 4.5f, 25f, 25f, 3f, dx, dy) }) {
        val hills = Path().apply {
            moveTo(c.x(4.5f), c.y(22.2f))
            lineTo(c.x(10.5f), c.y(15.5f))
            lineTo(c.x(14.5f), c.y(19.2f))
            lineTo(c.x(19.2f), c.y(13.2f))
            lineTo(c.x(25f), c.y(20.5f))
            lineTo(c.x(25f), c.y(22.5f))
            quadraticTo(c.x(25f), c.y(25f), c.x(22.2f), c.y(25f))
            lineTo(c.x(7.2f), c.y(25f))
            quadraticTo(c.x(4.5f), c.y(25f), c.x(4.5f), c.y(22.2f))
            close()
        }
        drawPath(hills, color = c.back)
        line(c, 4.5f, 22f, 10.5f, 15.5f)
        line(c, 10.5f, 15.5f, 14.5f, 19.2f)
        line(c, 14.5f, 19.2f, 19.2f, 13.2f)
        line(c, 19.2f, 13.2f, 25f, 20.5f)

        drawCircle(c.accent, radius = c.d(2.2f), center = c.pt(10.2f, 10.4f))
        drawCircle(c.stroke, radius = c.d(2.2f), center = c.pt(10.2f, 10.4f), style = c.pen)
    }
}

private fun DrawScope.drawPhoto(c: IconSpec) {
    fun camPath(dx: Float, dy: Float) = Path().apply {
        val r = c.d(2.5f)
        moveTo(c.x(4.5f + dx), c.y(10.5f + dy))
        quadraticTo(c.x(4.5f + dx), c.y(8.5f + dy), c.x(6.8f + dx), c.y(8.5f + dy))
        lineTo(c.x(10.2f + dx), c.y(8.5f + dy))
        lineTo(c.x(11.6f + dx), c.y(5.8f + dy))
        lineTo(c.x(18.4f + dx), c.y(5.8f + dy))
        lineTo(c.x(19.8f + dx), c.y(8.5f + dy))
        lineTo(c.x(23.2f + dx), c.y(8.5f + dy))
        quadraticTo(c.x(25.5f + dx), c.y(8.5f + dy), c.x(25.5f + dx), c.y(10.5f + dy))
        lineTo(c.x(25.5f + dx), c.y(24f + dy) - r)
        quadraticTo(c.x(25.5f + dx), c.y(24f + dy), c.x(25.5f + dx) - r, c.y(24f + dy))
        lineTo(c.x(4.5f + dx) + r, c.y(24f + dy))
        quadraticTo(c.x(4.5f + dx), c.y(24f + dy), c.x(4.5f + dx), c.y(24f + dy) - r)
        close()
    }
    drawOffset(c, build = ::camPath) {
        drawCircle(c.accent, radius = c.d(4.1f), center = c.pt(15f, 16.2f))
        drawCircle(c.stroke, radius = c.d(4.1f), center = c.pt(15f, 16.2f), style = c.pen)
        drawCircle(c.stroke, radius = c.d(1.0f), center = c.pt(21.5f, 12f))
    }
}

private fun DrawScope.drawTable(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 4f, 5.5f, 25.5f, 24.5f, 2.8f, dx, dy) }) {
        drawPath(topBandPath(c, 4f, 5.5f, 25.5f, 11.5f, 2.8f), color = c.accent)
        line(c, 4f, 11.5f, 25.5f, 11.5f)
        line(c, 4f, 18f, 25.5f, 18f)
        line(c, 12.2f, 11.5f, 12.2f, 24.5f)
    }
}

private fun DrawScope.drawSheet(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 4f, 5.5f, 25.5f, 24.5f, 2.8f, dx, dy) }) {
        drawPath(leftBandPath(c, 4f, 5.5f, 10.5f, 24.5f, 2.8f), color = c.accent)
        line(c, 10.5f, 5.5f, 10.5f, 24.5f)
        line(c, 18f, 5.5f, 18f, 24.5f)
        line(c, 4f, 11.8f, 25.5f, 11.8f)
        line(c, 4f, 18.2f, 25.5f, 18.2f)
    }
}

private fun DrawScope.drawSlides(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 3.8f, 6.2f, 26f, 23f, 2.8f, dx, dy) }) {
        val block = roundBoxPath(c, 7.5f, 9.8f, 16f, 19.2f, 1.4f)
        drawPath(block, color = c.accent)
        drawPath(block, color = c.stroke, style = c.pen)
        line(c, 18.5f, 11.5f, 22.5f, 11.5f)
        line(c, 18.5f, 15f, 22.5f, 15f)
        line(c, 18.5f, 18.5f, 21f, 18.5f)
    }
}

private fun DrawScope.drawVideo(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 3.5f, 6.5f, 26f, 23.5f, 4.2f, dx, dy) }) {
        val tri = Path().apply {
            moveTo(c.x(12.2f), c.y(10.8f))
            lineTo(c.x(19.2f), c.y(15f))
            lineTo(c.x(12.2f), c.y(19.2f))
            close()
        }
        drawPath(tri, color = c.accent)
        drawPath(tri, color = c.stroke, style = c.pen)
    }
}

private fun DrawScope.drawMovie(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 4f, 5.5f, 25.5f, 24.5f, 2.8f, dx, dy) }) {
        drawPath(topBandPath(c, 4f, 5.5f, 25.5f, 11.2f, 2.8f), color = c.accent)
        line(c, 4f, 11.2f, 25.5f, 11.2f)
        line(c, 9.5f, 5.5f, 12.2f, 11.2f)
        line(c, 16f, 5.5f, 18.7f, 11.2f)
        line(c, 11.5f, 17.8f, 18f, 17.8f)
    }
}

private fun DrawScope.drawAudio(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 4.5f, 4.5f, 25f, 25f, 3.2f, dx, dy) }) {
        val bars = listOf(
            Triple(9.2f, 12.5f, 17.5f),
            Triple(12.8f, 8.8f, 20.8f),
            Triple(16.4f, 11f, 18.6f),
            Triple(20f, 13.2f, 16.5f),
        )
        bars.forEach { (bx, top, bot) ->
            val p = roundBoxPath(c, bx - 0.9f, top, bx + 0.9f, bot, 0.8f)
            drawPath(p, color = c.accent)
            drawPath(p, color = c.stroke, style = c.pen)
        }
    }
}

private fun DrawScope.drawMusic(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 4.5f, 4.5f, 25f, 25f, 3.2f, dx, dy) }) {
        drawCircle(c.accent, radius = c.d(2.6f), center = c.pt(12.2f, 19.2f))
        drawCircle(c.stroke, radius = c.d(2.6f), center = c.pt(12.2f, 19.2f), style = c.pen)
        line(c, 14.8f, 19.2f, 14.8f, 9.2f)
        line(c, 14.8f, 9.2f, 19.8f, 10.8f)
    }
}

private fun DrawScope.drawZip(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 5.5f, 3.5f, 23.5f, 26.5f, 2.8f, dx, dy) }) {
        drawRect(c.accent, c.pt(12.5f, 3.5f), Size(c.d(4f), c.d(16.5f)))
        line(c, 14.5f, 3.5f, 14.5f, 18.5f)
        line(c, 12.2f, 7.5f, 14.5f, 7.5f)
        line(c, 14.5f, 10.5f, 16.8f, 10.5f)
        line(c, 12.2f, 13.5f, 14.5f, 13.5f)
        val pull = roundBoxPath(c, 12f, 18.5f, 17f, 22.8f, 1.2f)
        drawPath(pull, color = c.accent)
        drawPath(pull, color = c.stroke, style = c.pen)
    }
}

private fun DrawScope.drawArchive(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 4.5f, 5.5f, 25f, 24.5f, 2.6f, dx, dy) }) {
        drawPath(topBandPath(c, 4.5f, 5.5f, 25f, 11.5f, 2.6f), color = c.accent)
        line(c, 4.5f, 11.5f, 25f, 11.5f)
        val clasp = roundBoxPath(c, 11.5f, 15.2f, 18f, 18.4f, 1.0f)
        drawPath(clasp, color = c.accent)
        drawPath(clasp, color = c.stroke, style = c.pen)
    }
}

private fun DrawScope.drawApk(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 4.5f, 5.5f, 25f, 24.5f, 3.2f, dx, dy) }) {
        val dome = Path().apply {
            moveTo(c.x(9.2f), c.y(14.5f))
            arcTo(
                rect = Rect(c.x(9.2f), c.y(9f), c.x(20.3f), c.y(20f)),
                startAngleDegrees = 180f,
                sweepAngleDegrees = 180f,
                forceMoveTo = false,
            )
            close()
        }
        drawPath(dome, color = c.accent)
        drawPath(dome, color = c.stroke, style = c.pen)
        line(c, 11.5f, 9.8f, 10.2f, 7.6f)
        line(c, 18f, 9.8f, 19.3f, 7.6f)
        line(c, 9.2f, 18.2f, 20.3f, 18.2f)
        line(c, 11.2f, 21.2f, 18.3f, 21.2f)
    }
}

private fun DrawScope.drawBook(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 5.5f, 3.8f, 23.5f, 26.2f, 2.5f, dx, dy) }) {
        drawPath(leftBandPath(c, 5.5f, 3.8f, 10.2f, 26.2f, 2.5f), color = c.accent)
        line(c, 10.2f, 3.8f, 10.2f, 26.2f)
        line(c, 13.5f, 10.2f, 20f, 10.2f)
        line(c, 13.5f, 14f, 18.5f, 14f)
    }
}

private fun DrawScope.drawCode(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 3.5f, 6f, 26f, 24f, 3f, dx, dy) }) {
        line(c, 3.5f, 10.8f, 26f, 10.8f)
        drawCircle(c.accent, radius = c.d(1.05f), center = c.pt(6.8f, 8.4f))
        drawCircle(c.stroke, radius = c.d(1.05f), center = c.pt(6.8f, 8.4f), style = c.pen)
        drawCircle(c.accent, radius = c.d(1.05f), center = c.pt(9.8f, 8.4f))
        drawCircle(c.stroke, radius = c.d(1.05f), center = c.pt(9.8f, 8.4f), style = c.pen)
        // <
        line(c, 10.5f, 14.8f, 7.8f, 17.5f)
        line(c, 7.8f, 17.5f, 10.5f, 20.2f)
        // >
        line(c, 19f, 14.8f, 21.7f, 17.5f)
        line(c, 21.7f, 17.5f, 19f, 20.2f)
        // accent slash
        val slash = Path().apply {
            moveTo(c.x(15.6f), c.y(13.6f))
            lineTo(c.x(17.1f), c.y(13.6f))
            lineTo(c.x(14.1f), c.y(21.2f))
            lineTo(c.x(12.6f), c.y(21.2f))
            close()
        }
        drawPath(slash, color = c.accent)
        drawPath(slash, color = c.stroke, style = c.pen)
    }
}

private fun DrawScope.drawFolder(c: IconSpec) {
    val tab = Path().apply {
        moveTo(c.x(4f), c.y(10.5f))
        lineTo(c.x(4f), c.y(7.4f))
        quadraticTo(c.x(4f), c.y(5.5f), c.x(6f), c.y(5.5f))
        lineTo(c.x(12.2f), c.y(5.5f))
        lineTo(c.x(14.5f), c.y(8.5f))
        lineTo(c.x(22.5f), c.y(8.5f))
        quadraticTo(c.x(24.5f), c.y(8.5f), c.x(24.5f), c.y(10.5f))
        close()
    }
    drawPath(tab, color = c.accent)
    drawPath(tab, color = c.stroke, style = c.pen)
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 4f, 10f, 25.5f, 24.5f, 2.6f, dx, dy) })
}

private fun DrawScope.drawDesign(c: IconSpec) {
    fun palettePath(dx: Float, dy: Float) = Path().apply {
        moveTo(c.x(15.2f + dx), c.y(5.2f + dy))
        cubicTo(
            c.x(21.8f + dx), c.y(5.2f + dy),
            c.x(25.8f + dx), c.y(9.2f + dy),
            c.x(25.2f + dx), c.y(14.5f + dy),
        )
        cubicTo(
            c.x(24.8f + dx), c.y(18.2f + dy),
            c.x(20.8f + dx), c.y(18.4f + dy),
            c.x(19.6f + dx), c.y(20.5f + dy),
        )
        cubicTo(
            c.x(18.4f + dx), c.y(22.5f + dy),
            c.x(18.6f + dx), c.y(25f + dy),
            c.x(14.5f + dx), c.y(25f + dy),
        )
        cubicTo(
            c.x(8.2f + dx), c.y(25f + dy),
            c.x(4f + dx), c.y(20.6f + dy),
            c.x(4f + dx), c.y(15f + dy),
        )
        cubicTo(
            c.x(4f + dx), c.y(9.2f + dy),
            c.x(9f + dx), c.y(5.2f + dy),
            c.x(15.2f + dx), c.y(5.2f + dy),
        )
        close()
    }
    drawOffset(c, dx = 2.0f, dy = 2.0f, build = ::palettePath) {
        val dots = listOf(
            Triple(9.5f, 11.5f, false),
            Triple(14.2f, 9.4f, false),
            Triple(19.4f, 11.2f, false),
            Triple(9.4f, 17f, true),
        )
        dots.forEach { (cx, cy, solid) ->
            drawCircle(if (solid) c.accent else c.back, radius = c.d(1.7f), center = c.pt(cx, cy))
            drawCircle(c.stroke, radius = c.d(1.7f), center = c.pt(cx, cy), style = c.pen)
        }
    }
    val brush = Path().apply {
        moveTo(c.x(17.5f), c.y(24.5f))
        lineTo(c.x(25.5f), c.y(12.2f))
        lineTo(c.x(27f), c.y(13.2f))
        lineTo(c.x(19.2f), c.y(25.5f))
        close()
    }
    drawPath(brush, color = c.accent)
    drawPath(brush, color = c.stroke, style = c.pen)
}

private fun DrawScope.drawMap(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 4.5f, 5f, 25f, 24.5f, 2.8f, dx, dy) }) {
        line(c, 8.5f, 21f, 14.2f, 15.8f)
        line(c, 14.2f, 15.8f, 18.8f, 19.2f)
        line(c, 18.8f, 19.2f, 21.5f, 14.5f)
        drawCircle(c.accent, radius = c.d(3.1f), center = c.pt(14.8f, 11.6f))
        drawCircle(c.stroke, radius = c.d(3.1f), center = c.pt(14.8f, 11.6f), style = c.pen)
        drawCircle(c.face, radius = c.d(1.0f), center = c.pt(14.8f, 11.6f))
    }
}

private fun DrawScope.drawMail(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 3.5f, 6.5f, 26f, 23f, 2.8f, dx, dy) }) {
        val flap = Path().apply {
            moveTo(c.x(4.2f), c.y(7.4f))
            lineTo(c.x(14.8f), c.y(15.8f))
            lineTo(c.x(25.3f), c.y(7.4f))
            lineTo(c.x(24.5f), c.y(6.5f))
            lineTo(c.x(5f), c.y(6.5f))
            close()
        }
        drawPath(flap, color = c.accent)
        line(c, 4.2f, 7.4f, 14.8f, 15.8f)
        line(c, 14.8f, 15.8f, 25.3f, 7.4f)
    }
}

private fun DrawScope.drawCalendar(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 4.5f, 6.2f, 25f, 25f, 2.8f, dx, dy) }) {
        drawPath(topBandPath(c, 4.5f, 6.2f, 25f, 11.8f, 2.8f), color = c.accent)
        line(c, 4.5f, 11.8f, 25f, 11.8f)
        line(c, 10.2f, 4f, 10.2f, 8f)
        line(c, 19.3f, 4f, 19.3f, 8f)
        val dot = c.d(1.2f)
        drawCircle(c.stroke, dot, c.pt(10.2f, 16.2f))
        drawCircle(c.stroke, dot, c.pt(14.8f, 16.2f))
        drawCircle(c.stroke, dot, c.pt(19.3f, 16.2f))
        drawCircle(c.stroke, dot, c.pt(10.2f, 20.5f))
        drawCircle(c.accent, c.d(1.6f), c.pt(14.8f, 20.5f))
    }
}

private fun DrawScope.drawDatabase(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 5.2f, 4.5f, 24.2f, 25.5f, 3.2f, dx, dy) }) {
        drawPath(topBandPath(c, 5.2f, 4.5f, 24.2f, 11.2f, 3.2f), color = c.accent)
        line(c, 5.2f, 11.2f, 24.2f, 11.2f)
        line(c, 5.2f, 18.2f, 24.2f, 18.2f)
        drawCircle(c.stroke, c.d(1.0f), c.pt(9.2f, 14.8f))
        drawCircle(c.stroke, c.d(1.0f), c.pt(9.2f, 21.8f))
    }
}

private fun DrawScope.drawFont(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 4.5f, 4.5f, 25f, 25f, 2.8f, dx, dy) }) {
        val bar = roundBoxPath(c, 8f, 8.2f, 21.5f, 11.2f, 0.9f)
        drawPath(bar, color = c.accent)
        drawPath(bar, color = c.stroke, style = c.pen)
        line(c, 14.8f, 11.2f, 14.8f, 21.5f)
        line(c, 11.8f, 21.5f, 17.8f, 21.5f)
    }
}

private fun DrawScope.drawGame(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 3.5f, 7f, 26f, 23f, 5.5f, dx, dy) }) {
        // D-pad
        line(c, 9.8f, 12.2f, 9.8f, 17.8f)
        line(c, 7f, 15f, 12.6f, 15f)
        // Action buttons
        drawCircle(c.accent, radius = c.d(1.5f), center = c.pt(18.4f, 13.5f))
        drawCircle(c.stroke, radius = c.d(1.5f), center = c.pt(18.4f, 13.5f), style = c.pen)
        drawCircle(c.accent, radius = c.d(1.5f), center = c.pt(21.4f, 16.5f))
        drawCircle(c.stroke, radius = c.d(1.5f), center = c.pt(21.4f, 16.5f), style = c.pen)
    }
}

private fun DrawScope.drawKey(c: IconSpec) {
    fun shieldPath(dx: Float, dy: Float) = Path().apply {
        moveTo(c.x(14.8f + dx), c.y(4.2f + dy))
        lineTo(c.x(24f + dx), c.y(7.4f + dy))
        lineTo(c.x(24f + dx), c.y(14.8f + dy))
        cubicTo(
            c.x(24f + dx), c.y(20.6f + dy),
            c.x(19.6f + dx), c.y(24.2f + dy),
            c.x(14.8f + dx), c.y(26f + dy),
        )
        cubicTo(
            c.x(10f + dx), c.y(24.2f + dy),
            c.x(5.6f + dx), c.y(20.6f + dy),
            c.x(5.6f + dx), c.y(14.8f + dy),
        )
        lineTo(c.x(5.6f + dx), c.y(7.4f + dy))
        close()
    }
    drawOffset(c, build = ::shieldPath) {
        drawCircle(c.accent, radius = c.d(2.6f), center = c.pt(14.8f, 12.8f))
        drawCircle(c.stroke, radius = c.d(2.6f), center = c.pt(14.8f, 12.8f), style = c.pen)
        line(c, 14.8f, 15.4f, 14.8f, 20.5f)
        line(c, 14.8f, 18.8f, 17.2f, 18.8f)
    }
}

private fun DrawScope.drawPackage(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 4.8f, 5f, 24.8f, 25f, 2.8f, dx, dy) }) {
        val strip = roundBoxPath(c, 12.2f, 5f, 17.4f, 13.5f, 0.6f)
        drawPath(strip, color = c.accent)
        line(c, 4.8f, 13.5f, 24.8f, 13.5f)
        line(c, 12.2f, 5f, 12.2f, 13.5f)
        line(c, 17.4f, 5f, 17.4f, 13.5f)
        line(c, 8.8f, 20.5f, 15.5f, 20.5f)
    }
}

private fun DrawScope.drawPrint(c: IconSpec) {
    val topPaper = roundBoxPath(c, 9.2f, 4f, 20.2f, 9.5f, 1.2f)
    drawPath(topPaper, color = c.back)
    drawPath(topPaper, color = c.stroke, style = c.pen)
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 4.2f, 9.5f, 25.2f, 21f, 2.6f, dx, dy) }) {
        drawCircle(c.accent, radius = c.d(1.3f), center = c.pt(21.2f, 13f))
        drawCircle(c.stroke, radius = c.d(1.3f), center = c.pt(21.2f, 13f), style = c.pen)
        val out = roundBoxPath(c, 9.2f, 16.5f, 20.2f, 25.5f, 1.2f)
        drawPath(out, color = c.accent)
        drawPath(out, color = c.stroke, style = c.pen)
        line(c, 11.8f, 20f, 17.6f, 20f)
        line(c, 11.8f, 22.8f, 16.2f, 22.8f)
    }
}

private fun DrawScope.drawSettings(c: IconSpec) {
    // Utility/calculator-style vertical panel matching the reference sheet's "utilities" icon.
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 6.2f, 3.8f, 23.2f, 26.2f, 3f, dx, dy) }) {
        val screen = roundBoxPath(c, 9.2f, 6.8f, 20.2f, 11.2f, 1.2f)
        drawPath(screen, color = c.accent)
        drawPath(screen, color = c.stroke, style = c.pen)
        val cols = listOf(10.2f, 14.7f, 19.2f)
        val rows = listOf(14.8f, 18.6f, 22.4f)
        rows.forEachIndexed { r, ry ->
            cols.forEachIndexed { col, cx ->
                val filled = col == 2 && r >= 1
                drawCircle(
                    color = if (filled) c.accent else c.face,
                    radius = c.d(1.1f),
                    center = c.pt(cx, ry),
                )
                drawCircle(
                    color = c.stroke,
                    radius = c.d(1.1f),
                    center = c.pt(cx, ry),
                    style = c.pen,
                )
            }
        }
    }
}

private fun DrawScope.drawStar(c: IconSpec) {
    drawOffset(c, build = { dx, dy -> roundBoxPath(c, 4.5f, 4.5f, 25f, 25f, 3.2f, dx, dy) }) {
        val cx = 14.75f
        val cy = 15.0f
        val outer = 6.2f
        val inner = 2.7f
        val star = Path().apply {
            for (i in 0 until 10) {
                val angle = (-90.0 + i * 36.0) * PI / 180.0
                val rad = if (i % 2 == 0) outer else inner
                val px = c.x(cx + (rad * cos(angle)).toFloat())
                val py = c.y(cy + (rad * sin(angle)).toFloat())
                if (i == 0) moveTo(px, py) else lineTo(px, py)
            }
            close()
        }
        drawPath(star, color = c.accent)
        drawPath(star, color = c.stroke, style = c.pen)
    }
}
