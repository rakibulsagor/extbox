@file:OptIn(androidx.compose.foundation.ExperimentalFoundationApi::class)

package com.sagor.extbox.ui.home

import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.grid.rememberLazyGridState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.DragHandle
import androidx.compose.material.icons.outlined.BrightnessAuto
import androidx.compose.material.icons.outlined.DarkMode
import androidx.compose.material.icons.outlined.LightMode
import androidx.compose.material.icons.outlined.PushPin
import androidx.compose.material.icons.outlined.Reorder
import androidx.compose.material.icons.outlined.Search
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLifecycleOwner
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.sagor.extbox.data.ExtBoxRepository
import com.sagor.extbox.data.ScanState
import com.sagor.extbox.ui.common.BenchSnackbarHost
import com.sagor.extbox.ui.common.BenchTopBar
import com.sagor.extbox.ui.common.DuotoneIcon
import com.sagor.extbox.ui.common.categoryColor
import com.sagor.extbox.ui.common.hueForExt
import com.sagor.extbox.ui.theme.CategoryHues
import com.sagor.extbox.ui.theme.LocalBenchPalette
import com.sagor.extbox.ui.theme.THEME_DARK
import com.sagor.extbox.ui.theme.THEME_LIGHT
import com.sagor.extbox.ui.theme.themeLabel
import sh.calvin.reorderable.ReorderableItem
import sh.calvin.reorderable.rememberReorderableLazyGridState
import uniffi.extbox_core.CategoryWithCount

private fun themeIcon(theme: String) = when (theme) {
    THEME_LIGHT -> Icons.Outlined.LightMode
    THEME_DARK -> Icons.Outlined.DarkMode
    else -> Icons.Outlined.BrightnessAuto
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HomeScreen(
    repo: ExtBoxRepository,
    theme: String,
    onOpenCategory: (String) -> Unit,
    onOpenExtras: () -> Unit,
    onEditFormat: (Long) -> Unit,
    onCycleTheme: () -> Unit,
    onSearch: () -> Unit,
    bottomBar: @Composable () -> Unit,
    viewModel: HomeViewModel = viewModel(
        factory = HomeViewModel.factory(
            LocalContext.current.applicationContext as android.app.Application
        )
    ),
) {
    val state by viewModel.state.collectAsStateWithLifecycle()
    val scanState by viewModel.scanState.collectAsStateWithLifecycle()
    val snackbarHostState = remember { androidx.compose.material3.SnackbarHostState() }
    val palette = LocalBenchPalette.current

    val lifecycleOwner = LocalLifecycleOwner.current
    DisposableEffect(lifecycleOwner) {
        val observer = LifecycleEventObserver { _, event ->
            if (event == Lifecycle.Event.ON_RESUME) viewModel.onResume()
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        onDispose { lifecycleOwner.lifecycle.removeObserver(observer) }
    }

    LaunchedEffect(state.message) {
        val msg = state.message
        if (msg != null) {
            snackbarHostState.showSnackbar(msg)
            viewModel.clearMessage()
        }
    }
    LaunchedEffect(state.error) {
        val err = state.error
        if (err != null) snackbarHostState.showSnackbar(err)
    }

    ScaffoldWithBar(
        palette = palette,
        topBar = {
            BenchTopBar(
                title = if (state.reorderMode) "Reorder" else "ExtBox",
                showBrand = !state.reorderMode,
                showLocalPill = !state.reorderMode,
                actions = {
                    if (state.reorderMode) {
                        TextButton(onClick = { viewModel.setReorderMode(false) }) {
                            Text("Done", color = palette.ink)
                        }
                    } else {
                        IconButton(onClick = onCycleTheme) {
                            Icon(
                                imageVector = themeIcon(theme),
                                contentDescription = "Theme: ${themeLabel(theme)}",
                                tint = palette.ink,
                            )
                        }
                        IconButton(onClick = onSearch) {
                            Icon(
                                imageVector = Icons.Outlined.Search,
                                contentDescription = "Search",
                                tint = palette.ink,
                            )
                        }
                        IconButton(onClick = { viewModel.setReorderMode(true) }) {
                            Icon(
                                imageVector = Icons.Outlined.Reorder,
                                contentDescription = "Reorder",
                                tint = palette.ink,
                            )
                        }
                    }
                },
            )
        },
        bottomBar = bottomBar,
        snackbarHostState = snackbarHostState,
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding),
        ) {
            ScanBanner(scanState)
            if (state.reorderMode) {
                Text(
                    text = "Drag a card by its handle. Pinned and unpinned cards move in their own group.",
                    style = MaterialTheme.typography.bodySmall,
                    color = palette.ink2,
                    modifier = Modifier.padding(horizontal = 16.dp, vertical = 8.dp),
                )
            }
            PullToRefreshBox(
                isRefreshing = scanState is ScanState.Running,
                onRefresh = { viewModel.startScan() },
                modifier = Modifier.fillMaxSize(),
            ) {
                if (state.loading) {
                    Box(
                        modifier = Modifier.fillMaxSize(),
                        contentAlignment = Alignment.Center,
                    ) {
                        CircularProgressIndicator()
                    }
                } else {
                    HomeGrid(
                        state = state,
                        onOpenCategory = onOpenCategory,
                        onOpenExtras = onOpenExtras,
                        onPin = { viewModel.togglePin(it) },
                        onHide = { viewModel.hide(it) },
                        onEdit = { onEditFormat(it.category.id) },
                        onReorder = { viewModel.setReorderMode(true) },
                        onMove = { from, to -> viewModel.moveCategory(from, to) },
                        onDrop = { viewModel.saveOrder() },
                    )
                }
            }
        }
    }
}

@Composable
private fun ScaffoldWithBar(
    palette: com.sagor.extbox.ui.theme.BenchPalette,
    topBar: @Composable () -> Unit,
    bottomBar: @Composable () -> Unit,
    snackbarHostState: androidx.compose.material3.SnackbarHostState,
    content: @Composable (PaddingValues) -> Unit,
) {
    androidx.compose.material3.Scaffold(
        containerColor = palette.bench,
        topBar = topBar,
        bottomBar = bottomBar,
        snackbarHost = { BenchSnackbarHost(snackbarHostState) },
        content = content,
    )
}

@Composable
private fun ScanBanner(scanState: ScanState) {
    val palette = LocalBenchPalette.current
    when (scanState) {
        is ScanState.Running -> {
            Surface(
                color = MaterialTheme.colorScheme.secondaryContainer,
                modifier = Modifier.fillMaxWidth(),
            ) {
                Column(modifier = Modifier.padding(horizontal = 16.dp, vertical = 10.dp)) {
                    Text(
                        text = if (scanState.filesSeen > 0) {
                            "Scanning, ${scanState.filesSeen} files"
                        } else {
                            "Scanning…"
                        },
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSecondaryContainer,
                    )
                    Spacer(Modifier.height(6.dp))
                    LinearProgressIndicator(
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(4.dp),
                        color = palette.mark,
                        trackColor = palette.line,
                    )
                }
            }
        }
        is ScanState.Failed -> {
            Surface(
                color = MaterialTheme.colorScheme.errorContainer,
                modifier = Modifier.fillMaxWidth(),
            ) {
                Text(
                    text = "Scan failed: ${scanState.message}",
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onErrorContainer,
                    modifier = Modifier.padding(horizontal = 16.dp, vertical = 10.dp),
                )
            }
        }
        else -> Unit
    }
}

@Composable
private fun HomeGrid(
    state: HomeUiState,
    onOpenCategory: (String) -> Unit,
    onOpenExtras: () -> Unit,
    onPin: (CategoryWithCount) -> Unit,
    onHide: (CategoryWithCount) -> Unit,
    onEdit: (CategoryWithCount) -> Unit,
    onReorder: () -> Unit,
    onMove: (Long, Long) -> Unit,
    onDrop: () -> Unit,
) {
    if (state.reorderMode) {
        val gridState = rememberLazyGridState()
        val reorderState = rememberReorderableLazyGridState(gridState) { from, to ->
            onMove(from.key as Long, to.key as Long)
        }
        LazyVerticalGrid(
            columns = GridCells.Fixed(2),
            state = gridState,
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(12.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            items(state.categories, key = { it.category.id }) { item ->
                ReorderableItem(reorderState, key = item.category.id) { isDragging ->
                    val palette = LocalBenchPalette.current
                    val interactionSource = remember { MutableInteractionSource() }
                    val elevation by animateDpAsState(
                        targetValue = if (isDragging) 8.dp else 0.dp,
                        label = "cardElevation",
                    )
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = MaterialTheme.shapes.small,
                        colors = CardDefaults.cardColors(containerColor = palette.surface),
                        border = BorderStroke(1.dp, palette.line),
                        elevation = CardDefaults.cardElevation(defaultElevation = elevation),
                    ) {
                        Box {
                            CategoryCardContent(item = item)
                            Icon(
                                imageVector = Icons.Filled.DragHandle,
                                contentDescription = "Drag",
                                tint = palette.ink2,
                                modifier = Modifier
                                    .align(Alignment.TopEnd)
                                    .size(48.dp)
                                    .padding(12.dp)
                                    .draggableHandle(
                                        interactionSource = interactionSource,
                                        onDragStopped = { onDrop() },
                                    ),
                            )
                        }
                    }
                }
            }
        }
    } else {
        LazyVerticalGrid(
            columns = GridCells.Fixed(2),
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(12.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            items(state.categories, key = { it.category.id }) { item ->
                CategoryCard(
                    item = item,
                    onClick = { onOpenCategory(item.category.ext) },
                    onPin = { onPin(item) },
                    onHide = { onHide(item) },
                    onEdit = { onEdit(item) },
                    onReorder = onReorder,
                )
            }
            item(key = "extras") {
                ExtrasCard(count = state.extrasCount, onClick = onOpenExtras)
            }
        }
    }
}

@Composable
private fun CategoryCard(
    item: CategoryWithCount,
    onClick: () -> Unit,
    onPin: () -> Unit,
    onHide: () -> Unit,
    onEdit: () -> Unit,
    onReorder: () -> Unit,
) {
    var menuOpen by remember { mutableStateOf(false) }
    val palette = LocalBenchPalette.current
    val interaction = remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()
    val bg by animateColorAsState(
        targetValue = if (pressed) palette.surface2 else palette.surface,
        animationSpec = tween(110),
        label = "cardBg",
    )
    Box {
        Card(
            modifier = Modifier
                .fillMaxWidth()
                .testTag("categoryCard")
                .combinedClickable(
                    interactionSource = interaction,
                    indication = null,
                    onClick = onClick,
                    onLongClick = { menuOpen = true },
                ),
            shape = MaterialTheme.shapes.small,
            colors = CardDefaults.cardColors(containerColor = bg),
            border = BorderStroke(1.dp, palette.line),
            elevation = CardDefaults.cardElevation(defaultElevation = 0.dp),
        ) {
            CategoryCardContent(item = item)
        }
        DropdownMenu(
            expanded = menuOpen,
            onDismissRequest = { menuOpen = false },
            containerColor = palette.surface,
        ) {
            DropdownMenuItem(
                text = { Text(if (item.category.isPinned) "Unpin" else "Pin") },
                onClick = { menuOpen = false; onPin() },
            )
            DropdownMenuItem(
                text = { Text("Hide") },
                onClick = { menuOpen = false; onHide() },
            )
            DropdownMenuItem(
                text = { Text("Edit") },
                onClick = { menuOpen = false; onEdit() },
            )
            DropdownMenuItem(
                text = { Text("Reorder") },
                onClick = { menuOpen = false; onReorder() },
            )
        }
    }
}

@Composable
private fun CategoryCardContent(item: CategoryWithCount) {
    val cat = item.category
    val palette = LocalBenchPalette.current
    val tint = categoryColor(cat.color)
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 14.dp, vertical = 12.dp),
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            modifier = Modifier.fillMaxWidth(),
        ) {
            DuotoneIcon(
                key = cat.icon,
                accent = tint,
                modifier = Modifier.size(34.dp),
            )
            Spacer(Modifier.weight(1f))
            if (cat.isPinned) {
                Icon(
                    imageVector = Icons.Outlined.PushPin,
                    contentDescription = "Pinned",
                    tint = MaterialTheme.colorScheme.primary,
                    modifier = Modifier.size(16.dp),
                )
            }
        }
        Spacer(Modifier.height(8.dp))
        Text(
            text = cat.name,
            style = MaterialTheme.typography.bodyMedium.copy(
                fontWeight = FontWeight.SemiBold,
                fontSize = 14.sp,
                lineHeight = 18.sp,
            ),
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
        Spacer(Modifier.height(2.dp))
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                text = if (cat.ext.isEmpty()) "No extension" else ".${cat.ext}",
                style = MaterialTheme.typography.bodySmall.copy(
                    fontFamily = FontFamily.Monospace,
                    fontSize = 12.5.sp,
                ),
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                color = palette.ink2,
                modifier = Modifier.weight(1f),
            )
            Text(
                text = if (item.count == 1L) "1 file" else "${item.count} files",
                style = MaterialTheme.typography.bodySmall.copy(
                    fontFamily = FontFamily.Monospace,
                    fontSize = 12.5.sp,
                ),
                color = if (item.count == 0L) palette.inkMuted else palette.ink2,
            )
        }
    }
}

@Composable
private fun ExtrasCard(count: Long, onClick: () -> Unit) {
    val palette = LocalBenchPalette.current
    val interaction = remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()
    val bg by animateColorAsState(
        targetValue = if (pressed) palette.surface2 else palette.surface,
        animationSpec = tween(110),
        label = "cardBg",
    )
    val tint = hueForExt("")
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .testTag("categoryCard")
            .combinedClickable(
                interactionSource = interaction,
                indication = null,
                onClick = onClick,
                onLongClick = {},
            ),
        shape = MaterialTheme.shapes.small,
        colors = CardDefaults.cardColors(containerColor = bg),
        border = BorderStroke(1.dp, palette.line),
        elevation = CardDefaults.cardElevation(defaultElevation = 0.dp),
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 14.dp, vertical = 12.dp),
        ) {
            DuotoneIcon(
                key = "folder",
                accent = tint,
                modifier = Modifier.size(34.dp),
            )
            Spacer(Modifier.height(8.dp))
            Text(
                text = "Extras",
                style = MaterialTheme.typography.bodyMedium.copy(
                    fontWeight = FontWeight.SemiBold,
                    fontSize = 14.sp,
                    lineHeight = 18.sp,
                ),
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
            Spacer(Modifier.height(2.dp))
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(
                    text = "Other files",
                    style = MaterialTheme.typography.bodySmall.copy(fontSize = 12.5.sp),
                    color = palette.ink2,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    modifier = Modifier.weight(1f),
                )
                Text(
                    text = if (count == 1L) "1 file" else "$count files",
                    style = MaterialTheme.typography.bodySmall.copy(
                        fontFamily = FontFamily.Monospace,
                        fontSize = 12.5.sp,
                    ),
                    color = if (count == 0L) palette.inkMuted else palette.ink2,
                )
            }
        }
    }
}
