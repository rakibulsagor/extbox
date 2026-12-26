package com.sagor.extbox.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

const val THEME_SYSTEM = "system"
const val THEME_LIGHT = "light"
const val THEME_DARK = "dark"

fun nextTheme(current: String): String = when (current) {
    THEME_SYSTEM -> THEME_LIGHT
    THEME_LIGHT -> THEME_DARK
    else -> THEME_SYSTEM
}

fun themeLabel(theme: String): String = when (theme) {
    THEME_LIGHT -> "Light"
    THEME_DARK -> "Dark"
    else -> "System"
}

// Toolbench tokens. Components use these through LocalBenchPalette, not raw hex.
data class BenchPalette(
    val isDark: Boolean,
    val bench: Color,
    val surface: Color,
    val surface2: Color,
    val line: Color,
    val lineStrong: Color,
    val ink: Color,
    val ink2: Color,
    val inkMuted: Color,
    val mark: Color,
    val markInk: Color,
    val ring: Color,
    val ok: Color,
    val warn: Color,
    val danger: Color,
    val statusLocalBg: Color,
    val statusLocalText: Color,
    val dropBg: Color,
    val dropBorder: Color,
)

private val LightPalette = BenchPalette(
    isDark = false,
    bench = Color(0xFFF3F2EE),
    surface = Color(0xFFFBFAF7),
    surface2 = Color(0xFFECEAE5),
    line = Color(0xFFD8D5CD),
    lineStrong = Color(0xFF8F8B82),
    ink = Color(0xFF1A1917),
    ink2 = Color(0xFF5F5D58),
    inkMuted = Color(0xFF7A7873),
    mark = Color(0xFFE5C76B),
    markInk = Color(0xFF141310),
    ring = Color(0xFF8A6A12),
    ok = Color(0xFF2F7A57),
    warn = Color(0xFF8A5A08),
    danger = Color(0xFFB54A43),
    statusLocalBg = Color(0xFFE7F3EC),
    statusLocalText = Color(0xFF2F7A57),
    dropBg = Color(0xFFF4F0E6),
    dropBorder = Color(0xFFD8CFAF),
)

private val DarkPalette = BenchPalette(
    isDark = true,
    bench = Color(0xFF111110),
    surface = Color(0xFF1C1C1A),
    surface2 = Color(0xFF242421),
    line = Color(0xFF2A2A27),
    lineStrong = Color(0xFF6A6A64),
    ink = Color(0xFFF4F4F1),
    ink2 = Color(0xFF9E9E98),
    inkMuted = Color(0xFF666660),
    mark = Color(0xFFE5C76B),
    markInk = Color(0xFF141310),
    ring = Color(0xFFE5C76B),
    ok = Color(0xFF6EE7B7),
    warn = Color(0xFFF0C46C),
    danger = Color(0xFFFF9A93),
    statusLocalBg = Color(0xFF1D3326),
    statusLocalText = Color(0xFF6EE7B7),
    dropBg = Color(0xFF232018),
    dropBorder = Color(0xFF4A4433),
)

val LocalBenchPalette = staticCompositionLocalOf { LightPalette }

// Category hue tints (small icon tint or badge only, never a text fill).
object CategoryHues {
    val pdf = Color(0xFFB0892B)      // 55
    val image = Color(0xFFC0703C)    // 25
    val files = Color(0xFF5C7FD6)    // 235
    val security = Color(0xFFB0555A) // 355
    val text = Color(0xFF2F8F85)     // 175
    val data = Color(0xFF6E8F3A)     // 85
    val business = Color(0xFF8A6FC7) // 295
    val utility = Color(0xFF7B78D1)  // 265
    val neutral = Color(0xFF77766F)

    val palette: List<Color> = listOf(
        pdf, image, business, text, files, utility, security, data, neutral,
        Color(0xFF4F8FA8), Color(0xFF9A6A9E), Color(0xFFA07A55),
    )

    // Same swatches as ARGB Long, for the color stored in the database.
    val paletteArgb: List<Long> = listOf(
        0xFFB0892B, 0xFFC0703C, 0xFF8A6FC7, 0xFF2F8F85, 0xFF5C7FD6, 0xFF7B78D1,
        0xFFB0555A, 0xFF6E8F3A, 0xFF77766F, 0xFF4F8FA8, 0xFF9A6A9E, 0xFFA07A55,
    )
}

private val LightColors = lightColorScheme(
    primary = Color(0xFF1A1917),
    onPrimary = Color(0xFFF4F4F1),
    primaryContainer = Color(0xFFE5C76B),
    onPrimaryContainer = Color(0xFF141310),
    inversePrimary = Color(0xFFE5C76B),
    secondary = Color(0xFF5F5D58),
    onSecondary = Color(0xFFFBFAF7),
    secondaryContainer = Color(0xFFECEAE5),
    onSecondaryContainer = Color(0xFF1A1917),
    tertiary = Color(0xFF8A6A12),
    onTertiary = Color(0xFFFBFAF7),
    tertiaryContainer = Color(0xFFF4F0E6),
    onTertiaryContainer = Color(0xFF141310),
    background = Color(0xFFF3F2EE),
    onBackground = Color(0xFF1A1917),
    surface = Color(0xFFFBFAF7),
    onSurface = Color(0xFF1A1917),
    surfaceVariant = Color(0xFFECEAE5),
    onSurfaceVariant = Color(0xFF5F5D58),
    surfaceTint = Color(0xFFFBFAF7),
    inverseSurface = Color(0xFF1A1917),
    inverseOnSurface = Color(0xFFF4F4F1),
    outline = Color(0xFF8F8B82),
    outlineVariant = Color(0xFFD8D5CD),
    error = Color(0xFFB54A43),
    onError = Color(0xFFFBFAF7),
    errorContainer = Color(0xFFF3DCD9),
    onErrorContainer = Color(0xFF5C2420),
    scrim = Color(0xFF000000),
    surfaceBright = Color(0xFFFBFAF7),
    surfaceDim = Color(0xFFF3F2EE),
    surfaceContainerLowest = Color(0xFFFBFAF7),
    surfaceContainerLow = Color(0xFFFBFAF7),
    surfaceContainer = Color(0xFFFBFAF7),
    surfaceContainerHigh = Color(0xFFECEAE5),
    surfaceContainerHighest = Color(0xFFECEAE5),
)

private val DarkColors = darkColorScheme(
    primary = Color(0xFFE5C76B),
    onPrimary = Color(0xFF141310),
    primaryContainer = Color(0xFFE5C76B),
    onPrimaryContainer = Color(0xFF141310),
    inversePrimary = Color(0xFF1A1917),
    secondary = Color(0xFF9E9E98),
    onSecondary = Color(0xFF141310),
    secondaryContainer = Color(0xFF242421),
    onSecondaryContainer = Color(0xFFF4F4F1),
    tertiary = Color(0xFFE5C76B),
    onTertiary = Color(0xFF141310),
    tertiaryContainer = Color(0xFF232018),
    onTertiaryContainer = Color(0xFFE5C76B),
    background = Color(0xFF111110),
    onBackground = Color(0xFFF4F4F1),
    surface = Color(0xFF1C1C1A),
    onSurface = Color(0xFFF4F4F1),
    surfaceVariant = Color(0xFF242421),
    onSurfaceVariant = Color(0xFF9E9E98),
    surfaceTint = Color(0xFF1C1C1A),
    inverseSurface = Color(0xFFF4F4F1),
    inverseOnSurface = Color(0xFF1C1C1A),
    outline = Color(0xFF6A6A64),
    outlineVariant = Color(0xFF2A2A27),
    error = Color(0xFFFF9A93),
    onError = Color(0xFF141310),
    errorContainer = Color(0xFF3A1F1D),
    onErrorContainer = Color(0xFFFF9A93),
    scrim = Color(0xFF000000),
    surfaceBright = Color(0xFF242421),
    surfaceDim = Color(0xFF111110),
    surfaceContainerLowest = Color(0xFF111110),
    surfaceContainerLow = Color(0xFF1C1C1A),
    surfaceContainer = Color(0xFF1C1C1A),
    surfaceContainerHigh = Color(0xFF242421),
    surfaceContainerHighest = Color(0xFF242421),
)

private val AppTypography = Typography(
    headlineMedium = TextStyle(
        fontFamily = FontFamily.Default,
        fontWeight = FontWeight.Bold,
        fontSize = 26.sp,
        lineHeight = 31.sp,
        letterSpacing = (-0.5).sp,
    ),
    headlineSmall = TextStyle(
        fontFamily = FontFamily.Default,
        fontWeight = FontWeight.Bold,
        fontSize = 22.sp,
        lineHeight = 27.sp,
        letterSpacing = (-0.3).sp,
    ),
    titleLarge = TextStyle(
        fontFamily = FontFamily.Default,
        fontWeight = FontWeight.SemiBold,
        fontSize = 22.sp,
        lineHeight = 28.sp,
        letterSpacing = (-0.2).sp,
    ),
    titleMedium = TextStyle(
        fontFamily = FontFamily.Default,
        fontWeight = FontWeight.SemiBold,
        fontSize = 17.sp,
        lineHeight = 23.sp,
        letterSpacing = (-0.1).sp,
    ),
    titleSmall = TextStyle(
        fontFamily = FontFamily.Default,
        fontWeight = FontWeight.SemiBold,
        fontSize = 15.sp,
        lineHeight = 22.sp,
    ),
    bodyLarge = TextStyle(
        fontFamily = FontFamily.Default,
        fontSize = 15.sp,
        lineHeight = 23.sp,
    ),
    bodyMedium = TextStyle(
        fontFamily = FontFamily.Default,
        fontSize = 15.sp,
        lineHeight = 23.sp,
    ),
    bodySmall = TextStyle(
        fontFamily = FontFamily.Default,
        fontSize = 13.sp,
        lineHeight = 19.sp,
    ),
    labelLarge = TextStyle(
        fontFamily = FontFamily.Default,
        fontWeight = FontWeight.SemiBold,
        fontSize = 15.sp,
        lineHeight = 20.sp,
    ),
    labelMedium = TextStyle(
        fontFamily = FontFamily.Default,
        fontWeight = FontWeight.Medium,
        fontSize = 12.sp,
        lineHeight = 16.sp,
    ),
    labelSmall = TextStyle(
        fontFamily = FontFamily.Default,
        fontWeight = FontWeight.Medium,
        fontSize = 11.sp,
        lineHeight = 15.sp,
    ),
)

private val AppShapes = Shapes(
    extraSmall = RoundedCornerShape(6.dp),
    small = RoundedCornerShape(8.dp),
    medium = RoundedCornerShape(12.dp),
    large = RoundedCornerShape(14.dp),
    extraLarge = RoundedCornerShape(14.dp),
)

@Composable
fun ExtBoxTheme(theme: String = THEME_SYSTEM, content: @Composable () -> Unit) {
    val dark = when (theme) {
        THEME_LIGHT -> false
        THEME_DARK -> true
        else -> isSystemInDarkTheme()
    }
    val palette = if (dark) DarkPalette else LightPalette
    CompositionLocalProvider(LocalBenchPalette provides palette) {
        MaterialTheme(
            colorScheme = if (dark) DarkColors else LightColors,
            typography = AppTypography,
            shapes = AppShapes,
            content = content,
        )
    }
}
