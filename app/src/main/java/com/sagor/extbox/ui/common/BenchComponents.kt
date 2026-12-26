package com.sagor.extbox.ui.common

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBars
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.ArrowBack
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.painterResource
import androidx.compose.foundation.Image
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.sagor.extbox.ui.theme.LocalBenchPalette
import com.sagor.extbox.R

@Composable
fun BrandMark(modifier: Modifier = Modifier) {
    Image(
        painter = painterResource(id = R.drawable.logo),
        contentDescription = "ExtBox",
        modifier = modifier.size(28.dp),
    )
}

@Composable
fun BenchTopBar(
    title: String,
    onBack: (() -> Unit)? = null,
    showBrand: Boolean = false,
    subtitle: String? = null,
    showLocalPill: Boolean = false,
    actions: @Composable RowScope.() -> Unit = {},
) {
    val palette = LocalBenchPalette.current
    Surface(color = palette.surface) {
        Column {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .windowInsetsPadding(WindowInsets.statusBars)
                    .height(52.dp)
                    .padding(start = if (onBack != null) 4.dp else 14.dp, end = 4.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                if (onBack != null) {
                    IconButton(onClick = onBack) {
                        Icon(
                            imageVector = Icons.AutoMirrored.Outlined.ArrowBack,
                            contentDescription = "Back",
                            tint = palette.ink,
                        )
                    }
                } else if (showBrand) {
                    BrandMark()
                    Spacer(Modifier.width(10.dp))
                }
                Text(
                    text = title,
                    style = MaterialTheme.typography.titleMedium,
                    color = palette.ink,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    modifier = Modifier.weight(1f),
                )
                if (subtitle != null) {
                    Text(
                        text = subtitle,
                        style = MaterialTheme.typography.labelMedium.copy(
                            fontFamily = FontFamily.Monospace
                        ),
                        color = palette.inkMuted,
                        maxLines = 1,
                    )
                    Spacer(Modifier.width(8.dp))
                }
                if (showLocalPill) {
                    LocalPill()
                    Spacer(Modifier.width(4.dp))
                }
                actions()
            }
            HorizontalDivider(color = palette.line)
        }
    }
}

@Composable
fun AppChip(label: String, selected: Boolean, modifier: Modifier = Modifier, onClick: () -> Unit) {
    val palette = LocalBenchPalette.current
    val shape = RoundedCornerShape(6.dp)
    Box(
        modifier = modifier
            .height(28.dp)
            .clip(shape)
            .background(if (selected) palette.mark else palette.surface)
            .border(1.dp, if (selected) palette.mark else palette.line, shape)
            .clickable(onClick = onClick)
            .padding(horizontal = 12.dp),
        contentAlignment = Alignment.Center,
    ) {
        Text(
            text = label,
            style = MaterialTheme.typography.labelMedium,
            color = if (selected) palette.markInk else palette.ink2,
        )
    }
}

@Composable
fun BenchSnackbarHost(hostState: SnackbarHostState, modifier: Modifier = Modifier) {
    val palette = LocalBenchPalette.current
    SnackbarHost(hostState = hostState, modifier = modifier) { data ->
        Surface(
            color = palette.surface2,
            contentColor = palette.ink,
            shape = RoundedCornerShape(8.dp),
            border = BorderStroke(1.dp, palette.line),
        ) {
            Text(
                text = data.visuals.message,
                style = MaterialTheme.typography.bodyMedium,
                modifier = Modifier.padding(horizontal = 14.dp, vertical = 10.dp),
            )
        }
    }
}

@Composable
fun FileBadge(
    ext: String,
    color: Color,
    modifier: Modifier = Modifier,
    iconKey: String = iconKeyForExt(ext),
) {
    DuotoneIcon(
        key = iconKey,
        accent = color,
        modifier = modifier.size(30.dp),
    )
}

@Composable
fun SheetDragHandle() {
    val palette = LocalBenchPalette.current
    Box(
        modifier = Modifier
            .padding(top = 10.dp, bottom = 6.dp)
            .size(width = 36.dp, height = 4.dp)
            .clip(RoundedCornerShape(2.dp))
            .background(palette.lineStrong),
    )
}
