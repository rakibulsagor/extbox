package com.sagor.extbox.ui.category

import android.app.Application
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.initializer
import androidx.lifecycle.viewmodel.viewModelFactory
import com.sagor.extbox.ExtBoxApp
import com.sagor.extbox.data.userMessage
import kotlinx.coroutines.Job
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import uniffi.extbox_core.FileEntry
import uniffi.extbox_core.SortDir
import uniffi.extbox_core.SortField

data class CategoryUiState(
    val ext: String = "",
    val query: String = "",
    val sort: SortField = SortField.DATE,
    val dir: SortDir = SortDir.DESC,
    val items: List<FileEntry> = emptyList(),
    val total: Long = 0,
    val loading: Boolean = true,
    val loadingMore: Boolean = false,
    val error: String? = null,
    val message: String? = null,
    val catColor: Long? = null,
)

class CategoryViewModel(
    private val repo: com.sagor.extbox.data.ExtBoxRepository,
    private val ext: String,
) : ViewModel() {
    private val _state = MutableStateFlow(CategoryUiState(ext = ext))
    val state: StateFlow<CategoryUiState> = _state.asStateFlow()
    private var queryJob: Job? = null
    private var loadToken = 0

    init {
        viewModelScope.launch {
            try {
                val cat = (repo.visibleCategories().map { it.category } + repo.hiddenCategories())
                    .firstOrNull { it.ext == ext }
                if (cat != null) _state.update { it.copy(catColor = cat.color) }
            } catch (_: Exception) {
            }
            val sortSetting = repo.getSetting("default_sort")
            val dirSetting = repo.getSetting("default_sort_dir")
            val sort = when (sortSetting) {
                "name" -> SortField.NAME
                "size" -> SortField.SIZE
                else -> SortField.DATE
            }
            val dir = if (dirSetting == "asc") SortDir.ASC else SortDir.DESC
            _state.update { it.copy(sort = sort, dir = dir) }
            reload()
        }
    }

    fun reload() {
        val token = ++loadToken
        val snapshot = _state.value
        _state.update { it.copy(loading = true, loadingMore = false, error = null) }
        viewModelScope.launch {
            try {
                val (total, items) = coroutineScope {
                    val countAsync = async { repo.countFiles(ext, snapshot.query) }
                    val listAsync = async {
                        repo.listFiles(
                            ext = ext,
                            query = snapshot.query,
                            sort = snapshot.sort,
                            dir = snapshot.dir,
                            limit = PAGE_SIZE.toLong(),
                            offset = 0,
                        )
                    }
                    countAsync.await() to listAsync.await()
                }
                if (token != loadToken) return@launch
                _state.update {
                    it.copy(
                        items = items,
                        total = total,
                        loading = false,
                        loadingMore = false,
                    )
                }
            } catch (e: Exception) {
                if (token != loadToken) return@launch
                _state.update { it.copy(loading = false, loadingMore = false, error = e.userMessage()) }
            }
        }
    }

    fun onQueryChange(query: String) {
        _state.update { it.copy(query = query) }
        queryJob?.cancel()
        queryJob = viewModelScope.launch {
            delay(250)
            reload()
        }
    }

    fun setSort(sort: SortField) {
        _state.update { it.copy(sort = sort) }
        viewModelScope.launch {
            try {
                repo.setSetting("default_sort", sort.name.lowercase())
            } catch (_: Exception) {
            }
        }
        reload()
    }

    fun toggleDir() {
        val newDir = if (_state.value.dir == SortDir.ASC) SortDir.DESC else SortDir.ASC
        _state.update { it.copy(dir = newDir) }
        viewModelScope.launch {
            try {
                repo.setSetting("default_sort_dir", newDir.name.lowercase())
            } catch (_: Exception) {
            }
        }
        reload()
    }

    fun loadMore() {
        val snapshot = _state.value
        if (snapshot.loading || snapshot.loadingMore) return
        if (snapshot.items.size.toLong() >= snapshot.total) return
        val token = loadToken
        _state.update { it.copy(loadingMore = true) }
        viewModelScope.launch {
            try {
                val more = repo.listFiles(
                    ext = ext,
                    query = snapshot.query,
                    sort = snapshot.sort,
                    dir = snapshot.dir,
                    limit = PAGE_SIZE.toLong(),
                    offset = snapshot.items.size.toLong(),
                )
                if (token != loadToken) return@launch
                _state.update {
                    it.copy(
                        items = it.items + more,
                        loadingMore = false,
                    )
                }
            } catch (e: Exception) {
                if (token != loadToken) return@launch
                _state.update { it.copy(loadingMore = false, message = e.userMessage()) }
            }
        }
    }

    suspend fun rename(path: String, newName: String): Result<FileEntry> {
        return try {
            val entry = repo.renameFile(path, newName)
            reload()
            Result.success(entry)
        } catch (e: Exception) {
            _state.update { it.copy(message = e.userMessage()) }
            Result.failure(e)
        }
    }

    suspend fun delete(path: String): Boolean {
        return try {
            repo.deleteFile(path)
            reload()
            true
        } catch (e: Exception) {
            _state.update { it.copy(message = e.userMessage()) }
            false
        }
    }

    fun forget(path: String) {
        viewModelScope.launch {
            try {
                repo.forgetFile(path)
                reload()
            } catch (e: Exception) {
                _state.update { it.copy(message = e.userMessage()) }
            }
        }
    }

    fun clearMessage() {
        _state.update { it.copy(message = null) }
    }

    companion object {
        const val PAGE_SIZE = 200

        fun factory(app: Application, ext: String): ViewModelProvider.Factory = viewModelFactory {
            initializer { CategoryViewModel((app as ExtBoxApp).repository, ext) }
        }
    }
}
