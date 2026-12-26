package com.sagor.extbox.ui.format

import android.app.Application
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.ArrowBack
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.unit.dp
import androidx.compose.ui.platform.LocalContext
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.lifecycle.viewmodel.initializer
import androidx.lifecycle.viewmodel.viewModelFactory
import com.sagor.extbox.ExtBoxApp
import com.sagor.extbox.data.ExtBoxRepository
import com.sagor.extbox.data.userMessage
import com.sagor.extbox.ui.common.AppTextField
import com.sagor.extbox.ui.common.BenchSnackbarHost
import com.sagor.extbox.ui.common.BenchTopBar
import com.sagor.extbox.ui.common.DuotoneIcon
import com.sagor.extbox.ui.common.FORMAT_COLORS
import com.sagor.extbox.ui.common.FORMAT_ICON_KEYS
import com.sagor.extbox.ui.common.colorLong
import com.sagor.extbox.ui.theme.LocalBenchPalette
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

data class FormatUiState(
    val mode: String = "add",
    val categoryId: Long = -1,
    val isBuiltin: Boolean = false,
    val name: String = "",
    val ext: String = "",
    val icon: String = "file",
    val color: Long = FORMAT_COLORS.first(),
    val extLocked: Boolean = false,
    val loading: Boolean = false,
    val saving: Boolean = false,
    val nameError: String? = null,
    val extError: String? = null,
    val error: String? = null,
    val done: Boolean = false,
)

class FormatViewModel(private val repo: ExtBoxRepository) : ViewModel() {
    private val _state = MutableStateFlow(FormatUiState())
    val state = _state.asStateFlow()
    private var initialized = false

    fun init(mode: String, ext: String, id: Long) {
        if (initialized) return
        initialized = true
        when (mode) {
            "edit" -> {
                _state.update { it.copy(mode = mode, loading = true, categoryId = id, extLocked = true) }
                viewModelScope.launch {
                    try {
                        val all = repo.visibleCategories().map { it.category } + repo.hiddenCategories()
                        val cat = all.firstOrNull { it.id == id }
                        if (cat == null) {
                            _state.update { it.copy(loading = false, error = "Category not found") }
                        } else {
                            _state.update {
                                it.copy(
                                    loading = false,
                                    isBuiltin = cat.isBuiltin,
                                    name = cat.name,
                                    ext = cat.ext,
                                    icon = cat.icon,
                                    color = cat.color,
                                )
                            }
                        }
                    } catch (e: Exception) {
                        _state.update { it.copy(loading = false, error = e.userMessage()) }
                    }
                }
            }
            "promote" -> {
                _state.update {
                    it.copy(
                        mode = mode,
                        name = ext.uppercase(),
                        ext = ext,
                        extLocked = true,
                    )
                }
            }
            else -> {
                _state.update { it.copy(mode = "add", extLocked = false) }
            }
        }
    }

    fun setName(value: String) = _state.update { it.copy(name = value, nameError = null, error = null) }
    fun setExt(value: String) = _state.update { it.copy(ext = value, extError = null, error = null) }
    fun setIcon(value: String) = _state.update { it.copy(icon = value) }
    fun setColor(value: Long) = _state.update { it.copy(color = value) }
    fun clearError() = _state.update { it.copy(error = null) }

    fun save() {
        val s = _state.value
        if (s.saving) return
        _state.update { it.copy(saving = true, nameError = null, extError = null, error = null) }
        viewModelScope.launch {
            try {
                if (s.mode == "edit") {
                    repo.updateCategory(s.categoryId, s.name, s.icon, s.color)
                } else {
                    repo.addCategory(s.name, s.ext, s.icon, s.color)
                }
                _state.update { it.copy(saving = false, done = true) }
            } catch (e: Exception) {
                val msg = e.userMessage()
                val extRelated = msg.contains("Extension", ignoreCase = true) ||
                    msg.contains("Use ", ignoreCase = true) ||
                    msg.contains(".ext") || msg.contains("format for", ignoreCase = true)
                _state.update {
                    it.copy(
                        saving = false,
                        extError = if (extRelated) msg else it.extError,
                        nameError = if (msg.contains("Name", ignoreCase = true)) msg else it.nameError,
                        error = if (!extRelated && !msg.contains("Name", ignoreCase = true)) msg else null,
                    )
                }
            }
        }
    }

    fun delete() {
        val s = _state.value
        if (s.mode != "edit" || s.isBuiltin || s.saving) return
        _state.update { it.copy(saving = true, error = null) }
        viewModelScope.launch {
            try {
                repo.deleteCategory(s.categoryId)
                _state.update { it.copy(saving = false, done = true) }
            } catch (e: Exception) {
                _state.update { it.copy(saving = false, error = e.userMessage()) }
            }
        }
    }

    companion object {
        fun factory(app: Application): ViewModelProvider.Factory = viewModelFactory {
            initializer { FormatViewModel((app as ExtBoxApp).repository) }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun FormatScreen(
    mode: String,
    extArg: String,
    idArg: Long,
    onBack: () -> Unit,
    viewModel: FormatViewModel = viewModel(
        factory = FormatViewModel.factory(
            LocalContext.current.applicationContext as Application
        )
    ),
) {
    viewModel.init(mode, extArg, idArg)
    val state by viewModel.state.collectAsStateWithLifecycle()
    val snackbarHostState = remember { SnackbarHostState() }
    var confirmDelete by remember { mutableStateOf(false) }
    val palette = LocalBenchPalette.current

    LaunchedEffect(state.done) {
        if (state.done) onBack()
    }
    LaunchedEffect(state.error) {
        val err = state.error
        if (err != null) {
            snackbarHostState.showSnackbar(err)
            viewModel.clearError()
        }
    }

    val title = when (state.mode) {
        "edit" -> "Edit format"
        "promote" -> "Promote format"
        else -> "Add format"
    }

    Scaffold(
        containerColor = palette.bench,
        topBar = { BenchTopBar(title = title, onBack = onBack) },
        snackbarHost = { BenchSnackbarHost(snackbarHostState) },
    ) { padding ->
        if (state.loading) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding),
                contentAlignment = Alignment.Center,
            ) {
                CircularProgressIndicator()
            }
        } else {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .verticalScroll(rememberScrollState())
                    .padding(16.dp),
            ) {
                AppTextField(
                    value = state.name,
                    onValueChange = viewModel::setName,
                    label = "Name",
                    enabled = !state.isBuiltin,
                    isError = state.nameError != null,
                    supportingText = state.nameError ?: "Up to 20 characters",
                    modifier = Modifier.fillMaxWidth(),
                )
                Spacer(Modifier.height(8.dp))
                AppTextField(
                    value = state.ext,
                    onValueChange = viewModel::setExt,
                    label = "Extension",
                    prefix = ".",
                    enabled = !state.extLocked,
                    isError = state.extError != null,
                    supportingText = state.extError
                        ?: if (state.extLocked) "Locked for this format" else "Letters a-z and digits 0-9",
                    modifier = Modifier.fillMaxWidth(),
                )
                Spacer(Modifier.height(16.dp))
                Text("Icon", style = MaterialTheme.typography.titleMedium)
                Spacer(Modifier.height(8.dp))
                IconGrid(
                    selected = state.icon,
                    accent = colorLong(state.color),
                    onSelect = viewModel::setIcon,
                )
                Spacer(Modifier.height(16.dp))
                Text("Color", style = MaterialTheme.typography.titleMedium)
                Spacer(Modifier.height(8.dp))
                ColorPalette(selected = state.color, onSelect = viewModel::setColor)
                Spacer(Modifier.height(24.dp))
                Button(
                    onClick = { viewModel.save() },
                    enabled = !state.saving,
                    shape = MaterialTheme.shapes.small,
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(48.dp),
                ) {
                    Text(if (state.mode == "edit") "Save changes" else "Save")
                }
                if (state.mode == "edit" && !state.isBuiltin) {
                    Spacer(Modifier.height(8.dp))
                    TextButton(
                        onClick = { confirmDelete = true },
                        enabled = !state.saving,
                        shape = MaterialTheme.shapes.small,
                        modifier = Modifier.fillMaxWidth(),
                    ) {
                        Text("Delete format", color = MaterialTheme.colorScheme.error)
                    }
                }
            }
        }
    }

    if (confirmDelete) {
        AlertDialog(
            onDismissRequest = { confirmDelete = false },
            title = { Text("Delete format?") },
            text = { Text("The format is removed from Home. Files stay on your device and move to Extras.") },
            confirmButton = {
                TextButton(
                    onClick = {
                        confirmDelete = false
                        viewModel.delete()
                    },
                ) { Text("Delete") }
            },
            dismissButton = {
                TextButton(onClick = { confirmDelete = false }) { Text("Cancel") }
            },
        )
    }
}

@Composable
private fun IconGrid(
    selected: String,
    accent: androidx.compose.ui.graphics.Color,
    onSelect: (String) -> Unit,
) {
    val palette = LocalBenchPalette.current
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        FORMAT_ICON_KEYS.chunked(6).forEach { row ->
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
            ) {
                row.forEach { key ->
                    val active = key == selected
                    Box(
                        modifier = Modifier
                            .size(48.dp)
                            .clip(RoundedCornerShape(6.dp))
                            .background(
                                if (active) palette.surface2
                                else palette.surface
                            )
                            .border(
                                width = if (active) 2.dp else 1.dp,
                                color = if (active) palette.mark
                                else palette.line,
                                shape = RoundedCornerShape(6.dp),
                            )
                            .clickable { onSelect(key) },
                        contentAlignment = Alignment.Center,
                    ) {
                        DuotoneIcon(
                            key = key,
                            accent = accent,
                            modifier = Modifier.size(30.dp),
                        )
                    }
                }
                repeat(6 - row.size) { Spacer(Modifier.size(48.dp)) }
            }
        }
    }
}

@Composable
private fun ColorPalette(selected: Long, onSelect: (Long) -> Unit) {
    val palette = LocalBenchPalette.current
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        FORMAT_COLORS.chunked(6).forEach { row ->
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
            ) {
                row.forEach { color ->
                    val active = color == selected
                    Box(
                        modifier = Modifier
                            .size(44.dp)
                            .clip(CircleShape)
                            .border(
                                width = if (active) 3.dp else 1.dp,
                                color = if (active) palette.ring else palette.line,
                                shape = CircleShape,
                            )
                            .padding(4.dp)
                            .clip(CircleShape)
                            .background(colorLong(color))
                            .clickable { onSelect(color) },
                    )
                }
                repeat(6 - row.size) { Spacer(Modifier.size(44.dp)) }
            }
        }
    }
}
