package com.sagor.extbox.ui.settings

import android.app.Application
import android.content.Context
import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import com.sagor.extbox.BuildConfig
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.lifecycle.viewmodel.initializer
import androidx.lifecycle.viewmodel.viewModelFactory
import com.sagor.extbox.ExtBoxApp
import com.sagor.extbox.data.ExtBoxRepository
import com.sagor.extbox.data.scanRoots
import com.sagor.extbox.data.userMessage
import com.sagor.extbox.intents.FileIntents
import com.sagor.extbox.ui.common.AppChip
import com.sagor.extbox.ui.common.BenchSnackbarHost
import com.sagor.extbox.ui.common.BenchTopBar
import com.sagor.extbox.ui.common.extTitle
import com.sagor.extbox.ui.theme.LocalBenchPalette
import com.sagor.extbox.ui.theme.THEME_DARK
import com.sagor.extbox.ui.theme.THEME_LIGHT
import com.sagor.extbox.ui.theme.THEME_SYSTEM
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import uniffi.extbox_core.Category
import uniffi.extbox_core.ImportMode
import uniffi.extbox_core.ImportSummary
import java.io.File

data class SettingsUiState(
    val hidden: List<Category> = emptyList(),
    val loading: Boolean = true,
    val message: String? = null,
    val errorDialog: String? = null,
    val pendingJson: String? = null,
    val preview: ImportSummary? = null,
    val theme: String = THEME_SYSTEM,
    val motion: Boolean = true,
)

class SettingsViewModel(
    private val repo: ExtBoxRepository,
    private val appContext: Context,
    initialTheme: String,
    initialMotion: Boolean,
    private val onThemeChange: (String) -> Unit,
    private val onMotionChange: (Boolean) -> Unit,
) : ViewModel() {
    private val _state = MutableStateFlow(
        SettingsUiState(theme = initialTheme, motion = initialMotion)
    )
    val state = _state.asStateFlow()

    init {
        loadHidden()
    }

    fun loadHidden() {
        viewModelScope.launch {
            try {
                val hidden = repo.hiddenCategories()
                _state.update { it.copy(hidden = hidden, loading = false) }
            } catch (e: Exception) {
                _state.update { it.copy(loading = false, errorDialog = e.userMessage()) }
            }
        }
    }

    fun unhide(cat: Category) {
        viewModelScope.launch {
            try {
                repo.setHidden(cat.id, false)
                loadHidden()
            } catch (e: Exception) {
                _state.update { it.copy(errorDialog = e.userMessage()) }
            }
        }
    }

    fun resetOrder() {
        viewModelScope.launch {
            try {
                repo.resetOrder()
                _state.update { it.copy(message = "Order, pins and hidden categories were reset") }
                loadHidden()
            } catch (e: Exception) {
                _state.update { it.copy(errorDialog = e.userMessage()) }
            }
        }
    }

    fun setTheme(value: String) {
        _state.update { it.copy(theme = value) }
        onThemeChange(value)
        viewModelScope.launch {
            try {
                repo.setSetting("theme", value)
            } catch (e: Exception) {
                _state.update { it.copy(errorDialog = e.userMessage()) }
            }
        }
    }

    fun setMotion(enabled: Boolean) {
        _state.update { it.copy(motion = enabled) }
        onMotionChange(enabled)
        viewModelScope.launch {
            try {
                repo.setSetting("motion", if (enabled) "on" else "off")
            } catch (e: Exception) {
                _state.update { it.copy(errorDialog = e.userMessage()) }
            }
        }
    }

    fun export() {
        viewModelScope.launch {
            try {
                val json = repo.exportSettings()
                val file = File(appContext.cacheDir, "extbox-settings.json")
                withContext(Dispatchers.IO) {
                    file.writeText(json)
                }
                val ok = FileIntents.shareJson(appContext, file)
                if (!ok) {
                    _state.update { it.copy(message = "No app can share the settings file") }
                }
            } catch (e: Exception) {
                _state.update { it.copy(errorDialog = e.userMessage()) }
            }
        }
    }

    fun readAndPreview(uri: Uri) {
        viewModelScope.launch {
            try {
                val text = withContext(Dispatchers.IO) {
                    appContext.contentResolver.openInputStream(uri)?.bufferedReader()?.use { it.readText() }
                        ?: throw IllegalStateException("Cannot read the file")
                }
                val summary = repo.previewImport(text)
                _state.update { it.copy(pendingJson = text, preview = summary) }
            } catch (e: Exception) {
                _state.update { it.copy(errorDialog = e.userMessage()) }
            }
        }
    }

    fun applyPending(mode: ImportMode) {
        val json = _state.value.pendingJson ?: return
        viewModelScope.launch {
            try {
                repo.applyImport(json, mode)
                val importedTheme = repo.getSetting("theme")
                if (importedTheme != null) {
                    _state.update { it.copy(theme = importedTheme) }
                    onThemeChange(importedTheme)
                }
                _state.update { it.copy(pendingJson = null, preview = null, message = "Settings imported") }
                repo.startScan(scanRoots(appContext))
            } catch (e: Exception) {
                _state.update { it.copy(pendingJson = null, preview = null, errorDialog = e.userMessage()) }
            }
        }
    }

    fun dismissPreview() {
        _state.update { it.copy(pendingJson = null, preview = null) }
    }

    fun clearMessage() {
        _state.update { it.copy(message = null) }
    }

    fun clearError() {
        _state.update { it.copy(errorDialog = null) }
    }

    companion object {
        fun factory(app: Application): ViewModelProvider.Factory = viewModelFactory {
            initializer {
                val extBox = app as ExtBoxApp
                SettingsViewModel(
                    repo = extBox.repository,
                    appContext = app.applicationContext,
                    initialTheme = extBox.theme.value,
                    initialMotion = extBox.motion.value,
                    onThemeChange = { extBox.setTheme(it) },
                    onMotionChange = { extBox.setMotion(it) },
                )
            }
        }
    }
}

@Composable
private fun SectionDivider() {
    val palette = LocalBenchPalette.current
    Spacer(Modifier.height(20.dp))
    HorizontalDivider(color = palette.line)
    Spacer(Modifier.height(16.dp))
}

@Composable
fun SettingsScreen(
    onBack: () -> Unit,
    bottomBar: @Composable () -> Unit,
    viewModel: SettingsViewModel = viewModel(
        factory = SettingsViewModel.factory(
            LocalContext.current.applicationContext as Application
        )
    ),
) {
    val state by viewModel.state.collectAsStateWithLifecycle()
    val snackbarHostState = remember { SnackbarHostState() }
    var confirmReset by remember { mutableStateOf(false) }
    val palette = LocalBenchPalette.current

    val importLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.OpenDocument()
    ) { uri ->
        if (uri != null) viewModel.readAndPreview(uri)
    }

    LaunchedEffect(state.message) {
        val msg = state.message
        if (msg != null) {
            snackbarHostState.showSnackbar(msg)
            viewModel.clearMessage()
        }
    }

    Scaffold(
        containerColor = palette.bench,
        topBar = { BenchTopBar(title = "Settings", onBack = onBack) },
        bottomBar = bottomBar,
        snackbarHost = { BenchSnackbarHost(snackbarHostState) },
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 16.dp, vertical = 14.dp),
        ) {
            Text("Appearance", style = MaterialTheme.typography.titleMedium)
            Spacer(Modifier.height(10.dp))
            Text("Theme", style = MaterialTheme.typography.bodyLarge)
            Spacer(Modifier.height(6.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                AppChip("System", state.theme == THEME_SYSTEM) { viewModel.setTheme(THEME_SYSTEM) }
                AppChip("Light", state.theme == THEME_LIGHT) { viewModel.setTheme(THEME_LIGHT) }
                AppChip("Dark", state.theme == THEME_DARK) { viewModel.setTheme(THEME_DARK) }
            }
            Spacer(Modifier.height(16.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Column(modifier = Modifier.weight(1f)) {
                    Text("Motion", style = MaterialTheme.typography.bodyLarge)
                    Text(
                        text = "Fades between screens.",
                        style = MaterialTheme.typography.bodySmall,
                        color = palette.ink2,
                    )
                }
                Switch(
                    checked = state.motion,
                    onCheckedChange = { viewModel.setMotion(it) },
                    colors = SwitchDefaults.colors(
                        checkedThumbColor = palette.markInk,
                        checkedTrackColor = palette.mark,
                        checkedBorderColor = palette.mark,
                        uncheckedThumbColor = palette.ink2,
                        uncheckedTrackColor = palette.surface2,
                        uncheckedBorderColor = palette.lineStrong,
                    ),
                )
            }

            SectionDivider()

            Text("Hidden categories", style = MaterialTheme.typography.titleMedium)
            Spacer(Modifier.height(8.dp))
            if (state.hidden.isEmpty()) {
                Text(
                    text = "No hidden categories.",
                    style = MaterialTheme.typography.bodyMedium,
                    color = palette.ink2,
                )
            } else {
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = MaterialTheme.shapes.small,
                    colors = CardDefaults.cardColors(containerColor = palette.surface),
                    border = BorderStroke(1.dp, palette.line),
                    elevation = CardDefaults.cardElevation(defaultElevation = 0.dp),
                ) {
                    Column {
                        state.hidden.forEach { cat ->
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(start = 14.dp, end = 8.dp, top = 4.dp, bottom = 4.dp),
                                verticalAlignment = Alignment.CenterVertically,
                            ) {
                                Column(modifier = Modifier.weight(1f)) {
                                    Text(cat.name, style = MaterialTheme.typography.bodyLarge)
                                    Text(
                                        extTitle(cat.ext),
                                        style = MaterialTheme.typography.bodySmall,
                                        color = palette.inkMuted,
                                    )
                                }
                                TextButton(onClick = { viewModel.unhide(cat) }) { Text("Unhide") }
                            }
                        }
                    }
                }
            }

            SectionDivider()

            Text("Home layout", style = MaterialTheme.typography.titleMedium)
            Spacer(Modifier.height(6.dp))
            Text(
                text = "Put built-in formats back in the default order. Pins and hidden flags are cleared.",
                style = MaterialTheme.typography.bodyMedium,
                color = palette.ink2,
            )
            Spacer(Modifier.height(10.dp))
            OutlinedButton(
                onClick = { confirmReset = true },
                shape = MaterialTheme.shapes.small,
                modifier = Modifier.fillMaxWidth(),
            ) { Text("Reset order") }

            SectionDivider()

            Text("Backup", style = MaterialTheme.typography.titleMedium)
            Spacer(Modifier.height(6.dp))
            Text(
                text = "Move your formats and layout to another device with one JSON file.",
                style = MaterialTheme.typography.bodyMedium,
                color = palette.ink2,
            )
            Spacer(Modifier.height(10.dp))
            Button(
                onClick = { viewModel.export() },
                shape = MaterialTheme.shapes.small,
                modifier = Modifier.fillMaxWidth(),
            ) { Text("Export settings") }
            Spacer(Modifier.height(8.dp))
            OutlinedButton(
                onClick = {
                    importLauncher.launch(
                        arrayOf("application/json", "text/plain", "application/octet-stream")
                    )
                },
                shape = MaterialTheme.shapes.small,
                modifier = Modifier.fillMaxWidth(),
            ) { Text("Import settings") }

            SectionDivider()

            Text("About", style = MaterialTheme.typography.titleMedium)
            Spacer(Modifier.height(8.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text("Version", style = MaterialTheme.typography.bodyLarge)
                Text(
                    text = "v${BuildConfig.VERSION_NAME}",
                    style = MaterialTheme.typography.bodyMedium.copy(fontFamily = FontFamily.Monospace),
                    color = palette.ink2,
                )
            }
            Spacer(Modifier.height(24.dp))
        }
    }

    if (confirmReset) {
        AlertDialog(
            onDismissRequest = { confirmReset = false },
            title = { Text("Reset order?") },
            text = { Text("Built-in formats return to the default order. Custom formats go after them. All pins and hidden flags are cleared.") },
            confirmButton = {
                TextButton(
                    onClick = {
                        confirmReset = false
                        viewModel.resetOrder()
                    },
                ) { Text("Reset") }
            },
            dismissButton = {
                TextButton(onClick = { confirmReset = false }) { Text("Cancel") }
            },
        )
    }

    val preview = state.preview
    if (preview != null) {
        AlertDialog(
            onDismissRequest = { viewModel.dismissPreview() },
            title = { Text("Import settings?") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text("Custom formats: ${preview.custom}")
                    Text("Pinned: ${preview.pinned}")
                    Text("Hidden: ${preview.hidden}")
                    Text("Edited built-ins: ${preview.edits}")
                    Spacer(Modifier.height(8.dp))
                    Text(
                        text = "Merge adds to your current setup. Replace drops your custom formats and rebuilds the layout from the file.",
                        style = MaterialTheme.typography.bodySmall,
                        color = palette.ink2,
                    )
                }
            },
            confirmButton = {
                Row {
                    TextButton(onClick = { viewModel.applyPending(ImportMode.MERGE) }) { Text("Merge") }
                    TextButton(onClick = { viewModel.applyPending(ImportMode.REPLACE) }) { Text("Replace") }
                }
            },
            dismissButton = {
                TextButton(onClick = { viewModel.dismissPreview() }) { Text("Cancel") }
            },
        )
    }

    val errorDialog = state.errorDialog
    if (errorDialog != null) {
        AlertDialog(
            onDismissRequest = { viewModel.clearError() },
            title = { Text("Something went wrong") },
            text = { Text(errorDialog) },
            confirmButton = {
                TextButton(onClick = { viewModel.clearError() }) { Text("OK") }
            },
        )
    }
}
