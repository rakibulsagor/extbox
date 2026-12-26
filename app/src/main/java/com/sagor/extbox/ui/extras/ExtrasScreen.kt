package com.sagor.extbox.ui.extras

import android.app.Application
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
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
import com.sagor.extbox.ui.common.BenchSnackbarHost
import com.sagor.extbox.ui.common.BenchTopBar
import com.sagor.extbox.ui.common.DuotoneIcon
import com.sagor.extbox.ui.common.extLabel
import com.sagor.extbox.ui.common.formatBytes
import com.sagor.extbox.ui.common.hueForExt
import com.sagor.extbox.ui.common.iconKeyForExt
import com.sagor.extbox.ui.theme.LocalBenchPalette
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import uniffi.extbox_core.ExtraGroup

data class ExtrasUiState(
    val groups: List<ExtraGroup> = emptyList(),
    val loading: Boolean = true,
    val error: String? = null,
)

class ExtrasViewModel(private val repo: ExtBoxRepository) : ViewModel() {
    private val _state = MutableStateFlow(ExtrasUiState())
    val state = _state.asStateFlow()

    fun refresh() {
        viewModelScope.launch {
            try {
                val groups = repo.extraGroups()
                _state.update { it.copy(groups = groups, loading = false, error = null) }
            } catch (e: Exception) {
                _state.update { it.copy(loading = false, error = e.userMessage()) }
            }
        }
    }

    init {
        refresh()
    }

    companion object {
        fun factory(app: Application): ViewModelProvider.Factory = viewModelFactory {
            initializer { ExtrasViewModel((app as ExtBoxApp).repository) }
        }
    }
}

@Composable
fun ExtrasScreen(
    onBack: () -> Unit,
    onOpenCategory: (String) -> Unit,
    onPromote: (String) -> Unit,
    bottomBar: @Composable () -> Unit,
    viewModel: ExtrasViewModel = viewModel(
        factory = ExtrasViewModel.factory(
            LocalContext.current.applicationContext as Application
        )
    ),
) {
    val state by viewModel.state.collectAsStateWithLifecycle()
    val snackbarHostState = remember { SnackbarHostState() }
    val palette = LocalBenchPalette.current

    LaunchedEffect(Unit) { viewModel.refresh() }
    LaunchedEffect(state.error) {
        val err = state.error
        if (err != null) snackbarHostState.showSnackbar(err)
    }

    Scaffold(
        containerColor = palette.bench,
        topBar = { BenchTopBar(title = "Extras", onBack = onBack) },
        bottomBar = bottomBar,
        snackbarHost = { BenchSnackbarHost(snackbarHostState) },
    ) { padding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding),
        ) {
            when {
                state.loading && state.groups.isEmpty() -> {
                    CircularProgressIndicator(modifier = Modifier.align(Alignment.Center))
                }
                state.groups.isEmpty() -> {
                    Text(
                        text = "No other files. Files with formats you have not set up appear here.",
                        style = MaterialTheme.typography.bodyLarge,
                        color = palette.ink2,
                        modifier = Modifier
                            .align(Alignment.Center)
                            .padding(24.dp),
                    )
                }
                else -> LazyColumn(
                    modifier = Modifier.fillMaxSize(),
                    contentPadding = PaddingValues(horizontal = 12.dp, vertical = 8.dp),
                ) {
                    items(state.groups, key = { it.ext }) { group ->
                        val hue = hueForExt(group.ext)
                        Card(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(vertical = 4.dp)
                                .clickable { onOpenCategory(group.ext) },
                            shape = MaterialTheme.shapes.small,
                            colors = CardDefaults.cardColors(containerColor = palette.surface),
                            border = BorderStroke(1.dp, palette.line),
                            elevation = CardDefaults.cardElevation(defaultElevation = 0.dp),
                        ) {
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(start = 14.dp, top = 10.dp, bottom = 10.dp, end = 8.dp),
                                verticalAlignment = Alignment.CenterVertically,
                            ) {
                                DuotoneIcon(
                                    key = iconKeyForExt(group.ext),
                                    accent = hue,
                                    modifier = Modifier.size(32.dp),
                                )
                                Spacer(Modifier.width(12.dp))
                                Column(modifier = Modifier.weight(1f)) {
                                    Text(
                                        text = extLabel(group.ext),
                                        style = MaterialTheme.typography.bodyMedium.copy(
                                            fontWeight = FontWeight.SemiBold,
                                            fontSize = 14.sp,
                                            lineHeight = 18.sp,
                                        ),
                                    )
                                    Text(
                                        text = "${if (group.count == 1L) "1 file" else "${group.count} files"} · ${formatBytes(group.totalBytes)}",
                                        style = MaterialTheme.typography.bodySmall.copy(
                                            fontFamily = FontFamily.Monospace,
                                            fontSize = 12.5.sp,
                                        ),
                                        color = palette.ink2,
                                    )
                                }
                                if (group.ext.isNotEmpty()) {
                                    TextButton(onClick = { onPromote(group.ext) }) {
                                        Text("Promote")
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
