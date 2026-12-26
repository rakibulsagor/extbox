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
    val files = mutableListOf<FileEntry>()
    val settings = mutableMapOf<String, String>()
    val savedOrders = mutableListOf<List<Long>>()
    var lastOffset: Long = -1
    var categories: List<CategoryWithCount> = emptyList()
    var extrasCountValue: Long = 0

    override suspend fun startScan(roots: List<String>, showHidden: Boolean) {
        (scanState as MutableStateFlow).value = ScanState.Done(files.size.toLong())
    }

    override suspend fun visibleCategories(): List<CategoryWithCount> = categories
    override suspend fun hiddenCategories(): List<Category> = emptyList()
    override suspend fun extrasCount(): Long = extrasCountValue
    override suspend fun extraGroups(): List<ExtraGroup> = emptyList()

    override suspend fun listFiles(
        ext: String,
        query: String,
        sort: SortField,
        dir: SortDir,
        limit: Long,
        offset: Long,
    ): List<FileEntry> {
        lastOffset = offset
        val filtered = files.filter {
            it.ext == ext && (query.isEmpty() || it.name.contains(query, ignoreCase = true))
        }
        val sorted = when (sort) {
            SortField.NAME -> if (dir == SortDir.ASC) filtered.sortedBy { it.name.lowercase() } else filtered.sortedByDescending { it.name.lowercase() }
            SortField.DATE -> if (dir == SortDir.ASC) filtered.sortedBy { it.modifiedAt } else filtered.sortedByDescending { it.modifiedAt }
            SortField.SIZE -> if (dir == SortDir.ASC) filtered.sortedBy { it.sizeBytes } else filtered.sortedByDescending { it.sizeBytes }
        }
        return sorted.drop(offset.toInt()).take(limit.toInt())
    }

    override suspend fun countFiles(ext: String, query: String): Long =
        files.count { it.ext == ext && (query.isEmpty() || it.name.contains(query, ignoreCase = true)) }.toLong()

    override suspend fun renameFile(path: String, newName: String): FileEntry = TODO()
    override suspend fun deleteFile(path: String) = TODO()
    override suspend fun forgetFile(path: String) = TODO()
    override suspend fun searchFiles(query: String, limit: Long): List<FileEntry> =
        files.filter { query.isNotBlank() && it.name.contains(query, ignoreCase = true) }.take(limit.toInt())
    override suspend fun addCategory(name: String, ext: String, icon: String, color: Long): Category = TODO()
    override suspend fun updateCategory(id: Long, name: String, icon: String, color: Long) = TODO()
    override suspend fun deleteCategory(id: Long) = TODO()
    override suspend fun setPinned(id: Long, pinned: Boolean) = TODO()
    override suspend fun setHidden(id: Long, hidden: Boolean) = TODO()

    override suspend fun saveOrder(idsInOrder: List<Long>) {
        savedOrders.add(idsInOrder)
    }

    override suspend fun resetOrder() = TODO()
    override suspend fun getSetting(key: String): String? = settings[key]

    override suspend fun setSetting(key: String, value: String) {
        settings[key] = value
    }

    override suspend fun exportSettings(): String = TODO()
    override suspend fun previewImport(json: String): ImportSummary = TODO()
    override suspend fun applyImport(json: String, mode: ImportMode) = TODO()
}
