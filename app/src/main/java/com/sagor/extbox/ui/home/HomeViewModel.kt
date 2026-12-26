package com.sagor.extbox.ui.home

import android.app.Application
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.initializer
import androidx.lifecycle.viewmodel.viewModelFactory
import com.sagor.extbox.ExtBoxApp
import com.sagor.extbox.data.ExtBoxRepository
import com.sagor.extbox.data.ScanState
import com.sagor.extbox.data.scanRoots
import com.sagor.extbox.data.userMessage
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import uniffi.extbox_core.CategoryWithCount

data class HomeUiState(
    val categories: List<CategoryWithCount> = emptyList(),
    val extrasCount: Long = 0,
    val loading: Boolean = true,
    val error: String? = null,
    val message: String? = null,
    val reorderMode: Boolean = false,
)

class HomeViewModel(
    private val repo: ExtBoxRepository,
    private val rootsProvider: () -> List<String>,
) : ViewModel() {
    private val _state = MutableStateFlow(HomeUiState())
    val state: StateFlow<HomeUiState> = _state.asStateFlow()
    val scanState: StateFlow<ScanState> = repo.scanState
    private var autoScanTried = false
    private var loadedOnce = false

    init {
        viewModelScope.launch {
            repo.scanState.collect { scan ->
                if (scan is ScanState.Done && loadedOnce) load()
            }
        }
        load()
    }

    private var firstResume = true

    fun onResume() {
        if (firstResume) {
            firstResume = false
            return
        }
        load()
    }

    fun load() {
        viewModelScope.launch {
            try {
                val (cats, extras) = coroutineScope {
                    val c = async { repo.visibleCategories() }
                    val e = async { repo.extrasCount() }
                    c.await() to e.await()
                }
                loadedOnce = true
                _state.update {
                    it.copy(
                        categories = cats,
                        extrasCount = extras,
                        loading = false,
                        error = null,
                    )
                }
                val total = cats.sumOf { it.count } + extras
                if (!autoScanTried && total == 0L) {
                    autoScanTried = true
                    startScan()
                }
            } catch (e: Exception) {
                _state.update { it.copy(loading = false, error = e.userMessage()) }
            }
        }
    }

    fun startScan() {
        viewModelScope.launch {
            try {
                repo.startScan(rootsProvider())
            } catch (e: Exception) {
                _state.update { it.copy(message = e.userMessage()) }
            }
        }
    }

    private fun mutate(action: suspend () -> Unit) {
        viewModelScope.launch {
            try {
                action()
                load()
            } catch (e: Exception) {
                _state.update { it.copy(message = e.userMessage()) }
            }
        }
    }

    fun togglePin(cat: CategoryWithCount) = mutate {
        repo.setPinned(cat.category.id, !cat.category.isPinned)
    }

    fun hide(cat: CategoryWithCount) = mutate {
        repo.setHidden(cat.category.id, true)
    }

    fun setReorderMode(enabled: Boolean) {
        _state.update { it.copy(reorderMode = enabled) }
    }

    fun moveCategory(fromId: Long, toId: Long) {
        val list = _state.value.categories.toMutableList()
        val fromIndex = list.indexOfFirst { it.category.id == fromId }
        val toIndex = list.indexOfFirst { it.category.id == toId }
        if (fromIndex < 0 || toIndex < 0 || fromIndex == toIndex) return
        // Dragging inside the pinned group or inside the unpinned group only.
        if (list[fromIndex].category.isPinned != list[toIndex].category.isPinned) return
        val item = list.removeAt(fromIndex)
        list.add(toIndex, item)
        _state.update { it.copy(categories = list) }
    }

    fun saveOrder() {
        val ids = _state.value.categories.map { it.category.id }
        viewModelScope.launch {
            try {
                repo.saveOrder(ids)
                load()
            } catch (e: Exception) {
                _state.update { it.copy(message = e.userMessage()) }
            }
        }
    }

    fun clearMessage() {
        _state.update { it.copy(message = null) }
    }

    companion object {
        fun factory(app: Application): ViewModelProvider.Factory = viewModelFactory {
            initializer {
                val appContext = app.applicationContext
                HomeViewModel((app as ExtBoxApp).repository) { scanRoots(appContext) }
            }
        }
    }
}
