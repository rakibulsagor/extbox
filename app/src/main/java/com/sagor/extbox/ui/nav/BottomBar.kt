package com.sagor.extbox.ui.nav

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Folder
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.outlined.Folder
import androidx.compose.material.icons.outlined.Home
import androidx.compose.material.icons.outlined.Settings
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.unit.dp
import com.sagor.extbox.ui.theme.LocalBenchPalette

@Composable
fun AppBottomBar(
    currentRoute: String,
    onNavigate: (String) -> Unit,
    onCenterClick: () -> Unit,
) {
    val palette = LocalBenchPalette.current
    Surface(color = palette.surface) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .navigationBarsPadding(),
        ) {
            HorizontalDivider(color = palette.line)
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(64.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                BarItem(
                    label = "Home",
                    active = currentRoute == "home",
                    icon = Icons.Outlined.Home,
                    activeIcon = Icons.Filled.Home,
                    onClick = { onNavigate("home") },
                )
                BarItem(
                    label = "Extras",
                    active = currentRoute == "extras",
                    icon = Icons.Outlined.Folder,
                    activeIcon = Icons.Filled.Folder,
                    onClick = { onNavigate("extras") },
                )
                Box(
                    modifier = Modifier.weight(1f),
                    contentAlignment = Alignment.Center,
                ) {
                    Box(
                        modifier = Modifier
                            .size(48.dp)
                            .clip(CircleShape)
                            .background(palette.mark)
                            .border(1.dp, palette.line, CircleShape)
                            .clickable(onClick = onCenterClick),
                        contentAlignment = Alignment.Center,
                    ) {
                        Icon(
                            imageVector = Icons.Filled.Add,
                            contentDescription = "Add",
                            tint = palette.markInk,
                            modifier = Modifier.size(24.dp),
                        )
                    }
                }
                BarItem(
                    label = "Settings",
                    active = currentRoute == "settings",
                    icon = Icons.Outlined.Settings,
                    activeIcon = Icons.Filled.Settings,
                    onClick = { onNavigate("settings") },
                )
            }
        }
    }
}

@Composable
private fun RowScope.BarItem(
    label: String,
    active: Boolean,
    icon: ImageVector,
    activeIcon: ImageVector,
    onClick: () -> Unit,
) {
    val palette = LocalBenchPalette.current
    val interactionSource = remember { MutableInteractionSource() }
    Box(
        modifier = Modifier
            .weight(1f)
            .fillMaxHeight()
            .clickable(
                interactionSource = interactionSource,
                indication = androidx.compose.material3.ripple(color = palette.ink),
                onClick = onClick,
            ),
    ) {
        if (active) {
            Box(
                modifier = Modifier
                    .align(Alignment.TopCenter)
                    .padding(horizontal = 0.dp)
                    .size(width = 28.dp, height = 2.dp)
                    .background(palette.mark),
            )
        }
        Column(
            modifier = Modifier.align(Alignment.Center),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Icon(
                imageVector = if (active) activeIcon else icon,
                contentDescription = label,
                tint = if (active) palette.ink else palette.ink2,
                modifier = Modifier.size(22.dp),
            )
            Spacer(Modifier.height(2.dp))
            Text(
                text = label,
                style = MaterialTheme.typography.labelSmall,
                color = if (active) palette.ink else palette.ink2,
            )
        }
    }
}
