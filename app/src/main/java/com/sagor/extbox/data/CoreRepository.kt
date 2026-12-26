package com.sagor.extbox.data

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.withContext
import uniffi.extbox_core.Category
import uniffi.extbox_core.CategoryWithCount
import uniffi.extbox_core.Core
import uniffi.extbox_core.CoreException
import uniffi.extbox_core.ExtraGroup
import uniffi.extbox_core.FileEntry
import uniffi.extbox_core.ImportMode
import uniffi.extbox_core.ImportSummary
import uniffi.extbox_core.ScanListener
import uniffi.extbox_core.SortDir
import uniffi.extbox_core.SortField

sealed interface ScanState {
    data object Idle : ScanState
    data class Running(val filesSeen: Long) : ScanState
    data class Done(val total: Long) : ScanState
    data class Failed(val message: String) : ScanState
}

fun Throwable.userMessage(): String = when (this) {
    is CoreException.Db -> msg
    is CoreException.Io -> msg
    is CoreException.Invalid -> msg
    is CoreException.NotFound -> msg
    is CoreException.Conflict -> msg
    else -> message ?: "Something went wrong"
}

interface ExtBoxRepository {
    val scanState: StateFlow<ScanState>

    suspend fun startScan(roots: List<String>, showHidden: Boolean = false)
    suspend fun visibleCategories(): List<CategoryWithCount>
    suspend fun hiddenCategories(): List<Category>
    suspend fun extrasCount(): Long
    suspend fun extraGroups(): List<ExtraGroup>

    suspend fun listFiles(
        ext: String,
        query: String,
        sort: SortField,
        dir: SortDir,
        limit: Long,
        offset: Long,
    ): List<FileEntry>

    suspend fun countFiles(ext: String, query: String): Long
    suspend fun renameFile(path: String, newName: String): FileEntry
    suspend fun deleteFile(path: String)
    suspend fun forgetFile(path: String)
    suspend fun searchFiles(query: String, limit: Long): List<FileEntry>

    suspend fun addCategory(name: String, ext: String, icon: String, color: Long): Category
    suspend fun updateCategory(id: Long, name: String, icon: String, color: Long)
    suspend fun deleteCategory(id: Long)
    suspend fun setPinned(id: Long, pinned: Boolean)
    suspend fun setHidden(id: Long, hidden: Boolean)
    suspend fun saveOrder(idsInOrder: List<Long>)
    suspend fun resetOrder()

    suspend fun getSetting(key: String): String?
    suspend fun setSetting(key: String, value: String)
    suspend fun exportSettings(): String
    suspend fun previewImport(json: String): ImportSummary
    suspend fun applyImport(json: String, mode: ImportMode)
}

class CoreRepository(private val core: Core) : ExtBoxRepository {
    private val _scanState = MutableStateFlow<ScanState>(ScanState.Idle)
    override val scanState: StateFlow<ScanState> = _scanState.asStateFlow()

    private val listener = object : ScanListener {
        override fun onProgress(filesSeen: Long) {
            _scanState.value = ScanState.Running(filesSeen)
        }

        override fun onDone(total: Long) {
            _scanState.value = ScanState.Done(total)
        }

        override fun onError(message: String) {
            _scanState.value = ScanState.Failed(message)
        }
    }

    override suspend fun startScan(roots: List<String>, showHidden: Boolean) {
        withContext(Dispatchers.IO) {
            _scanState.value = ScanState.Running(0)
            core.startScan(roots, showHidden, listener)
        }
    }

    override suspend fun visibleCategories(): List<CategoryWithCount> = io {
        core.visibleCategories()
    }

    override suspend fun hiddenCategories(): List<Category> = io {
        core.hiddenCategories()
    }

    override suspend fun extrasCount(): Long = io { core.extrasCount() }

    override suspend fun extraGroups(): List<ExtraGroup> = io { core.extraGroups() }

    override suspend fun listFiles(
        ext: String,
        query: String,
        sort: SortField,
        dir: SortDir,
        limit: Long,
        offset: Long,
    ): List<FileEntry> = io {
        core.listFiles(ext, query, sort, dir, limit, offset)
    }

    override suspend fun countFiles(ext: String, query: String): Long = io {
        core.countFiles(ext, query)
    }

    override suspend fun renameFile(path: String, newName: String): FileEntry = io {
        core.renameFile(path, newName)
    }

    override suspend fun deleteFile(path: String) = io { core.deleteFile(path) }

    override suspend fun forgetFile(path: String) = io { core.forgetFile(path) }

    override suspend fun searchFiles(query: String, limit: Long): List<FileEntry> = io {
        core.searchFiles(query, limit)
    }

    override suspend fun addCategory(
        name: String,
        ext: String,
        icon: String,
        color: Long,
    ): Category = io { core.addCategory(name, ext, icon, color) }

    override suspend fun updateCategory(id: Long, name: String, icon: String, color: Long) =
        io { core.updateCategory(id, name, icon, color) }

    override suspend fun deleteCategory(id: Long) = io { core.deleteCategory(id) }

    override suspend fun setPinned(id: Long, pinned: Boolean) = io {
        core.setPinned(id, pinned)
    }

    override suspend fun setHidden(id: Long, hidden: Boolean) = io {
        core.setHidden(id, hidden)
    }

    override suspend fun saveOrder(idsInOrder: List<Long>) = io {
        core.saveOrder(idsInOrder)
    }

    override suspend fun resetOrder() = io { core.resetOrder() }

    override suspend fun getSetting(key: String): String? = io { core.getSetting(key) }

    override suspend fun setSetting(key: String, value: String) = io {
        core.setSetting(key, value)
    }

    override suspend fun exportSettings(): String = io { core.exportSettings() }

    override suspend fun previewImport(json: String): ImportSummary = io {
        core.previewImport(json)
    }

    override suspend fun applyImport(json: String, mode: ImportMode) = io {
        core.applyImport(json, mode)
    }

    private suspend fun <T> io(block: () -> T): T = withContext(Dispatchers.IO) { block() }
}
