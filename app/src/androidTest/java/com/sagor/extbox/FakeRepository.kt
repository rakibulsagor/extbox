package com.sagor.extbox

import com.sagor.extbox.data.ExtBoxRepository
import com.sagor.extbox.data.ScanState
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import uniffi.extbox_core.Category
import uniffi.extbox_core.CategoryWithCount
import uniffi.extbox_core.ExtraGroup
import uniffi.extbox_core.FileEntry
import uniffi.extbox_core.ImportMode
import uniffi.extbox_core.ImportSummary
import uniffi.extbox_core.SortDir
import uniffi.extbox_core.SortField

class FakeRepository : ExtBoxRepository {
    override val scanState: StateFlow<ScanState> = MutableStateFlow(ScanState.Idle)
    var categories: List<CategoryWithCount> = emptyList()
    var extrasCountValue: Long = 0

    override suspend fun startScan(roots: List<String>, showHidden: Boolean) {
        (scanState as MutableStateFlow).value = ScanState.Done(0)
    }

    override suspend fun visibleCategories(): List<CategoryWithCount> = categories
    override suspend fun hiddenCategories(): List<Category> = emptyList()
    override suspend fun extrasCount(): Long = extrasCountValue
    override suspend fun extraGroups(): List<ExtraGroup> = emptyList()
    override suspend fun listFiles(ext: String, query: String, sort: SortField, dir: SortDir, limit: Long, offset: Long): List<FileEntry> = emptyList()
    override suspend fun countFiles(ext: String, query: String): Long = 0
    override suspend fun renameFile(path: String, newName: String): FileEntry = TODO()
    override suspend fun deleteFile(path: String) = TODO()
    override suspend fun forgetFile(path: String) = TODO()
    override suspend fun searchFiles(query: String, limit: Long): List<FileEntry> = emptyList()
    override suspend fun addCategory(name: String, ext: String, icon: String, color: Long): Category = TODO()
    override suspend fun updateCategory(id: Long, name: String, icon: String, color: Long) = TODO()
    override suspend fun deleteCategory(id: Long) = TODO()
    override suspend fun setPinned(id: Long, pinned: Boolean) = TODO()
    override suspend fun setHidden(id: Long, hidden: Boolean) = TODO()
    override suspend fun saveOrder(idsInOrder: List<Long>) = TODO()
    override suspend fun resetOrder() = TODO()
    override suspend fun getSetting(key: String): String? = null
    override suspend fun setSetting(key: String, value: String) = TODO()
    override suspend fun exportSettings(): String = TODO()
    override suspend fun previewImport(json: String): ImportSummary = TODO()
    override suspend fun applyImport(json: String, mode: ImportMode) = TODO()
}
