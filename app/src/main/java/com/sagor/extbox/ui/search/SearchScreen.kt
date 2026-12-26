package com.sagor.extbox.ui.search

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Close
import androidx.compose.material.icons.outlined.Search
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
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
import com.sagor.extbox.intents.FileIntents
import com.sagor.extbox.ui.common.AppTextField
import com.sagor.extbox.ui.common.BenchSnackbarHost
import com.sagor.extbox.ui.common.BenchTopBar
import com.sagor.extbox.ui.common.FileBadge
import com.sagor.extbox.ui.common.formatBytes
import com.sagor.extbox.ui.common.formatDate
import com.sagor.extbox.ui.common.hueForExt
import com.sagor.extbox.ui.common.parentFolderName
import com.sagor.extbox.ui.theme.LocalBenchPalette
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import uniffi.extbox_core.FileEntry
import java.io.File

data class SearchUiState(
    val query: String = "",
    val results: List<FileEntry> = emptyList(),
    val loading: Boolean = false,
    val searched: Boolean = false,
)

class SearchViewModel(private val repo: ExtBoxRepository) : ViewModel() {
    private val _state = MutableStateFlow(SearchUiState())
    val state = _state.asStateFlow()
    private var job: Job? = null
    private var token = 0

    fun onQueryChange(query: String) {
        _state.update { it.copy(query = query) }
        job?.cancel()
        if (query.isBlank()) {
            token++
            _state.update { it.copy(results = emptyList(), loading = false, searched = false) }
            return
        }
        job = viewModelScope.launch {
            delay(250)
            val myToken = ++token
            _state.update { it.copy(loading = true) }
            try {
                val results = repo.searchFiles(query.trim(), 200)
                if (myToken == token) {
                    _state.update { it.copy(results = results, loading = false, searched = true) }
                }
            } catch (_: Exception) {
                if (myToken == token) {
                    _state.update { it.copy(results = emptyList(), loading = false, searched = true) }
                }
            }
        }
    }

    companion object {
        fun factory(app: android.app.Application): ViewModelProvider.Factory = viewModelFactory {
            initializer { SearchViewModel((app as ExtBoxApp).repository) }
        }
    }
}

@Composable
fun SearchScreen(
    repo: ExtBoxRepository,
    onBack: () -> Unit,
    viewModel: SearchViewModel = viewModel(
        factory = SearchViewModel.factory(
            LocalContext.current.applicationContext as android.app.Application
        )
    ),
) {
    val state by viewModel.state.collectAsStateWithLifecycle()
    val palette = LocalBenchPalette.current
    val context = LocalContext.current
    val snackbarHostState = remember { SnackbarHostState() }
    val scope = rememberCoroutineScope()

    Scaffold(
        containerColor = palette.bench,
        topBar = { BenchTopBar(title = "Search", onBack = onBack) },
        snackbarHost = { BenchSnackbarHost(snackbarHostState) },
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding),
        ) {
            AppTextField(
                value = state.query,
                onValueChange = viewModel::onQueryChange,
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 12.dp, vertical = 6.dp),
                placeholder = "Search all files",
                leadingIcon = { Icon(Icons.Outlined.Search, contentDescription = null) },
                trailingIcon = {
                    if (state.query.isNotEmpty()) {
                        IconButton(onClick = { viewModel.onQueryChange("") }) {
                            Icon(Icons.Outlined.Close, contentDescription = "Clear search")
                        }
                    }
                },
            )
            Box(modifier = Modifier.fillMaxSize()) {
                when {
                    state.loading && state.results.isEmpty() -> {
                        CircularProgressIndicator(modifier = Modifier.align(Alignment.Center))
                    }
                    state.results.isEmpty() && state.searched -> {
                        Text(
                            text = "No files match your search.",
                            style = MaterialTheme.typography.bodyLarge,
                            color = palette.ink2,
                            modifier = Modifier
                                .align(Alignment.Center)
                                .padding(24.dp),
                        )
                    }
                    state.results.isEmpty() && state.query.isBlank() -> {
                        Text(
                            text = "Type a file name to search your index.",
                            style = MaterialTheme.typography.bodyLarge,
                            color = palette.ink2,
                            modifier = Modifier
                                .align(Alignment.Center)
                                .padding(24.dp),
                        )
                    }
                    else -> LazyColumn(modifier = Modifier.fillMaxSize()) {
                        items(state.results, key = { it.path }) { file ->
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clickable {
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
                                            scope.launch {
                                                try {
                                                    repo.forgetFile(file.path)
                                                    viewModel.onQueryChange(state.query)
                                                } catch (_: Exception) {
                                                }
                                            }
                                        }
                                    }
                                    .padding(horizontal = 16.dp, vertical = 10.dp),
                                verticalAlignment = Alignment.CenterVertically,
                            ) {
                                FileBadge(ext = file.ext, color = hueForExt(file.ext))
                                Spacer(Modifier.width(12.dp))
                                Column(modifier = Modifier.weight(1f)) {
                                    Text(
                                        text = file.name,
                                        style = MaterialTheme.typography.bodyLarge,
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis,
                                    )
                                    Text(
                                        text = "${formatBytes(file.sizeBytes)} · ${formatDate(file.modifiedAt)}",
                                        style = MaterialTheme.typography.bodySmall.copy(
                                            fontFamily = FontFamily.Monospace
                                        ),
                                        color = palette.inkMuted,
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis,
                                    )
                                    Text(
                                        text = parentFolderName(file.path),
                                        style = MaterialTheme.typography.bodySmall,
                                        color = palette.ink2,
                                        maxLines = 1,
                                        overflow = TextOverflow.Ellipsis,
                                    )
                                }
                            }
                            HorizontalDivider(color = palette.line)
                        }
                    }
                }
            }
        }
    }
}
