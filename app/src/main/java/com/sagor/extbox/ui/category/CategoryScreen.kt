@file:OptIn(androidx.compose.foundation.ExperimentalFoundationApi::class)

package com.sagor.extbox.ui.category

import androidx.compose.foundation.clickable
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.ArrowBack
import androidx.compose.material.icons.automirrored.outlined.Sort
import androidx.compose.material.icons.outlined.Close
import androidx.compose.material.icons.outlined.MoreVert
import androidx.compose.material.icons.outlined.Search
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ListItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.sagor.extbox.data.userMessage
import com.sagor.extbox.intents.FileIntents
import com.sagor.extbox.ui.common.AppTextField
import com.sagor.extbox.ui.common.BenchSnackbarHost
import com.sagor.extbox.ui.common.BenchTopBar
import com.sagor.extbox.ui.common.FileBadge
import com.sagor.extbox.ui.common.SheetDragHandle
import com.sagor.extbox.ui.common.categoryColor
import com.sagor.extbox.ui.common.hueForExt
import com.sagor.extbox.ui.common.extTitle
import com.sagor.extbox.ui.common.formatBytes
import com.sagor.extbox.ui.common.formatDate
import com.sagor.extbox.ui.common.parentFolderName
import com.sagor.extbox.ui.theme.LocalBenchPalette
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.launch
import uniffi.extbox_core.FileEntry
import uniffi.extbox_core.SortDir
import uniffi.extbox_core.SortField
import java.io.File

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun CategoryScreen(
    repo: com.sagor.extbox.data.ExtBoxRepository,
    ext: String,
    onBack: () -> Unit,
) {
    val app = LocalContext.current.applicationContext as android.app.Application
    val viewModel: CategoryViewModel = viewModel(
        key = "category-$ext",
        factory = CategoryViewModel.factory(app, ext),
    )
    val state by viewModel.state.collectAsStateWithLifecycle()
    val context = LocalContext.current
    val snackbarHostState = remember { SnackbarHostState() }
    val scope = rememberCoroutineScope()
    val listState = rememberLazyListState()
    val palette = LocalBenchPalette.current
    var selected by remember { mutableStateOf<FileEntry?>(null) }
    var detailsOf by remember { mutableStateOf<FileEntry?>(null) }
    var renameOf by remember { mutableStateOf<FileEntry?>(null) }
    var deleteOf by remember { mutableStateOf<FileEntry?>(null) }
    var sortMenuOpen by remember { mutableStateOf(false) }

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

    val shouldLoadMore by remember {
        derivedStateOf {
            val last = listState.layoutInfo.visibleItemsInfo.lastOrNull()?.index ?: -1
            state.items.isNotEmpty() && last >= state.items.size - 20
        }
    }
    LaunchedEffect(listState, state.items.size) {
        snapshotFlow { shouldLoadMore }
            .distinctUntilChanged()
            .collect { if (it) viewModel.loadMore() }
    }

    Scaffold(
        containerColor = palette.bench,
        topBar = {
            Column {
                BenchTopBar(
                    title = extTitle(ext),
                    onBack = onBack,
                    subtitle = if (state.total == 1L) "1 file" else "${state.total} files",
                )
                AppTextField(
                    value = state.query,
                    onValueChange = viewModel::onQueryChange,
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 12.dp, vertical = 6.dp),
                    placeholder = "Search in this format",
                    leadingIcon = { Icon(Icons.Outlined.Search, contentDescription = null) },
                    trailingIcon = {
                        if (state.query.isNotEmpty()) {
                            IconButton(onClick = { viewModel.onQueryChange("") }) {
                                Icon(Icons.Outlined.Close, contentDescription = "Clear search")
                            }
                        }
                    },
                )
            }
        },
        snackbarHost = { BenchSnackbarHost(snackbarHostState) },
    ) { padding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding),
        ) {
            when {
                state.loading && state.items.isEmpty() -> {
                    CircularProgressIndicator(modifier = Modifier.align(Alignment.Center))
                }
                state.items.isEmpty() -> {
                    Text(
                        text = if (state.query.isBlank()) {
                            "No files in this format yet."
                        } else {
                            "No files match your search."
                        },
                        style = MaterialTheme.typography.bodyLarge,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier
                            .align(Alignment.Center)
                            .padding(24.dp),
                    )
                }
                else -> {
                    LazyColumn(
                        state = listState,
                        modifier = Modifier.fillMaxSize(),
                    ) {
                        items(state.items, key = { it.path }) { file ->
                            FileRow(
                                file = file,
                                color = state.catColor?.let { categoryColor(it) } ?: hueForExt(file.ext),
                                onClick = {
                                    if (File(file.path).exists()) {
                                        val ok = FileIntents.open(context, file.path)
                                        if (!ok) {
                                            scope.launch {
                                                snackbarHostState.showSnackbar("No app can open this file")
                                            }
                                        }
                                    } else {
                                        scope.launch {
                                            snackbarHostState.showSnackbar("File no longer found. It was removed from the index.")
                                        }
                                        viewModel.forget(file.path)
                                    }
                                },
                                onLongClick = { selected = file },
                                onOverflow = { selected = file },
                            )
                            HorizontalDivider()
                        }
                        if (state.loadingMore) {
                            item(key = "loadingMore") {
                                Box(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .padding(16.dp),
                                    contentAlignment = Alignment.Center,
                                ) {
                                    CircularProgressIndicator(modifier = Modifier.width(28.dp))
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    val file = selected
    if (file != null) {
        ModalBottomSheet(
            onDismissRequest = { selected = null },
            containerColor = palette.surface,
            shape = RoundedCornerShape(topStart = 14.dp, topEnd = 14.dp),
            dragHandle = { SheetDragHandle() },
        ) {
            ListItem(
                headlineContent = {
                    Text(file.name, maxLines = 2, overflow = TextOverflow.Ellipsis)
                },
                supportingContent = { Text(file.path, maxLines = 2, overflow = TextOverflow.Ellipsis) },
            )
            ActionItem("Open") {
                selected = null
                if (File(file.path).exists()) {
                    val ok = FileIntents.open(context, file.path)
                    if (!ok) {
                        scope.launch { snackbarHostState.showSnackbar("No app can open this file") }
                    }
                } else {
                    scope.launch {
                        snackbarHostState.showSnackbar("File no longer found. It was removed from the index.")
                    }
                    viewModel.forget(file.path)
                }
            }
            ActionItem("Share") {
                selected = null
                if (File(file.path).exists()) {
                    val ok = FileIntents.share(context, file.path)
                    if (!ok) {
                        scope.launch { snackbarHostState.showSnackbar("No app can share this file") }
                    }
                } else {
                    scope.launch {
                        snackbarHostState.showSnackbar("File no longer found. It was removed from the index.")
                    }
                    viewModel.forget(file.path)
                }
            }
            ActionItem("Rename") {
                selected = null
                renameOf = file
            }
            ActionItem("Delete") {
                selected = null
                deleteOf = file
            }
            ActionItem("Details") {
                selected = null
                detailsOf = file
            }
            Spacer(Modifier.height(24.dp))
        }
    }

    val details = detailsOf
    if (details != null) {
        AlertDialog(
            onDismissRequest = { detailsOf = null },
            title = { Text("Details") },
            text = {
                Column {
                    DetailLine("Name", details.name)
                    DetailLine("Path", details.path)
                    DetailLine("Size", "${details.sizeBytes} bytes (${formatBytes(details.sizeBytes)})", mono = true)
                    DetailLine("Modified", formatDate(details.modifiedAt), mono = true)
                    DetailLine("Extension", if (details.ext.isEmpty()) "none" else ".${details.ext}", mono = true)
                }
            },
            confirmButton = {
                TextButton(onClick = { detailsOf = null }) { Text("Close") }
            },
        )
    }

    val rename = renameOf
    if (rename != null) {
        var newName by remember(rename.path) { mutableStateOf(rename.name) }
        var errorText by remember(rename.path) { mutableStateOf<String?>(null) }
        var working by remember(rename.path) { mutableStateOf(false) }
        AlertDialog(
            onDismissRequest = { if (!working) renameOf = null },
            title = { Text("Rename file") },
            text = {
                AppTextField(
                    value = newName,
                    onValueChange = {
                        newName = it
                        errorText = null
                    },
                    label = "File name",
                    isError = errorText != null,
                    supportingText = errorText,
                    modifier = Modifier.fillMaxWidth(),
                )
            },
            confirmButton = {
                TextButton(
                    enabled = !working,
                    onClick = {
                        val name = newName.trim()
                        if (name.isEmpty()) {
                            errorText = "File name cannot be empty"
                        } else if (name.contains('/')) {
                            errorText = "File name cannot contain a slash"
                        } else {
                            working = true
                            scope.launch {
                                val result = viewModel.rename(rename.path, name)
                                working = false
                                result.onSuccess { entry ->
                                    FileIntents.mediaScan(context, listOf(rename.path, entry.path))
                                    renameOf = null
                                }.onFailure { e ->
                                    val msg = e.userMessage()
                                    errorText = msg
                                }
                            }
                        }
                    },
                ) { Text("Rename") }
            },
            dismissButton = {
                TextButton(enabled = !working, onClick = { renameOf = null }) { Text("Cancel") }
            },
        )
    }

    val delete = deleteOf
    if (delete != null) {
        var working by remember(delete.path) { mutableStateOf(false) }
        AlertDialog(
            onDismissRequest = { if (!working) deleteOf = null },
            title = { Text("Delete file?") },
            text = { Text("${delete.name} will be permanently deleted. This cannot be undone.") },
            confirmButton = {
                TextButton(
                    enabled = !working,
                    onClick = {
                        working = true
                        scope.launch {
                            val ok = viewModel.delete(delete.path)
                            working = false
                            if (ok) {
                                FileIntents.mediaScan(context, listOf(delete.path))
                                deleteOf = null
                            }
                        }
                    },
                ) { Text("Delete") }
            },
            dismissButton = {
                TextButton(enabled = !working, onClick = { deleteOf = null }) { Text("Cancel") }
            },
        )
    }
}

@Composable
private fun SortMenuItem(label: String, selected: Boolean, onClick: () -> Unit) {
    DropdownMenuItem(
        text = { Text(if (selected) "$label  ✓" else label) },
        onClick = onClick,
    )
}

@Composable
private fun ActionItem(label: String, onClick: () -> Unit) {
    ListItem(
        headlineContent = { Text(label) },
        modifier = Modifier.clickable(onClick = onClick),
    )
}

@Composable
private fun DetailLine(label: String, value: String, mono: Boolean = false) {
    val style = if (mono) {
        MaterialTheme.typography.bodyMedium.copy(fontFamily = FontFamily.Monospace)
    } else {
        MaterialTheme.typography.bodyMedium
    }
    Column(modifier = Modifier.padding(vertical = 4.dp)) {
        Text(label, style = MaterialTheme.typography.labelMedium, color = LocalBenchPalette.current.inkMuted)
        Text(value, style = style)
    }
}

@Composable
private fun FileRow(
    file: FileEntry,
    color: androidx.compose.ui.graphics.Color,
    onClick: () -> Unit,
    onLongClick: () -> Unit,
    onOverflow: () -> Unit,
) {
    val palette = LocalBenchPalette.current
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .combinedClickable(onClick = onClick, onLongClick = onLongClick)
            .padding(start = 16.dp, end = 4.dp, top = 10.dp, bottom = 10.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        FileBadge(ext = file.ext, color = color)
        Spacer(Modifier.width(12.dp))
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = file.name,
                style = MaterialTheme.typography.bodyLarge.copy(fontWeight = androidx.compose.ui.text.font.FontWeight.Medium),
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
            Text(
                text = "${formatBytes(file.sizeBytes)} · ${formatDate(file.modifiedAt)}",
                style = MaterialTheme.typography.bodySmall.copy(fontFamily = FontFamily.Monospace),
                color = palette.ink2,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
            Text(
                text = parentFolderName(file.path),
                style = MaterialTheme.typography.bodySmall,
                color = palette.inkMuted,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
        }
        IconButton(onClick = onOverflow) {
            Icon(
                imageVector = Icons.Outlined.MoreVert,
                contentDescription = "File actions",
                tint = palette.ink2,
            )
        }
    }
}
