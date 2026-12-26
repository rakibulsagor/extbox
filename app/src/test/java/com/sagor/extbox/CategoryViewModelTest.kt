package com.sagor.extbox

import com.sagor.extbox.ui.category.CategoryViewModel
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.TestDispatcher
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TestWatcher
import org.junit.runner.Description
import uniffi.extbox_core.FileEntry
import uniffi.extbox_core.SortDir
import uniffi.extbox_core.SortField

@OptIn(ExperimentalCoroutinesApi::class)
class MainDispatcherRule(
    val dispatcher: TestDispatcher = StandardTestDispatcher(),
) : TestWatcher() {
    override fun starting(description: Description) {
        Dispatchers.setMain(dispatcher)
    }

    override fun finished(description: Description) {
        Dispatchers.resetMain()
    }
}

@OptIn(ExperimentalCoroutinesApi::class)
class CategoryViewModelTest {
    @get:Rule
    val mainRule = MainDispatcherRule()

    private fun file(id: Int, name: String, size: Long = id.toLong(), modified: Long = 1000L + id): FileEntry =
        FileEntry(
            id = id.toLong(),
            path = "/sdcard/$name",
            name = name,
            ext = name.substringAfterLast('.').lowercase(),
            sizeBytes = size,
            modifiedAt = modified,
        )

    @Test
    fun queryChangeResetsPaging() = runTest(mainRule.dispatcher.scheduler) {
        val repo = FakeRepository()
        for (i in 0 until 450) {
            repo.files.add(file(i + 1, "file$i.pdf"))
        }
        val vm = CategoryViewModel(repo, "pdf")
        advanceUntilIdle()
        assertEquals(200, vm.state.value.items.size)
        assertEquals(450L, vm.state.value.total)

        vm.loadMore()
        advanceUntilIdle()
        assertEquals(400, vm.state.value.items.size)

        vm.onQueryChange("file1")
        assertTrue(vm.state.value.query == "file1")
        advanceUntilIdle()
        // Back to the first page with the filtered result.
        val items = vm.state.value.items
        assertEquals(0L, repo.lastOffset)
        assertTrue(items.isNotEmpty())
        assertTrue(items.size <= CategoryViewModel.PAGE_SIZE)
        assertTrue(items.all { it.name.contains("file1") })
    }

    @Test
    fun sortStateSavesAndReorders() = runTest(mainRule.dispatcher.scheduler) {
        val repo = FakeRepository()
        repo.files.add(file(1, "b.pdf", size = 5, modified = 100))
        repo.files.add(file(2, "a.pdf", size = 50, modified = 200))
        val vm = CategoryViewModel(repo, "pdf")
        advanceUntilIdle()
        assertEquals(SortField.DATE, vm.state.value.sort)
        assertEquals(SortDir.DESC, vm.state.value.dir)
        assertEquals(listOf("a.pdf", "b.pdf"), vm.state.value.items.map { it.name })

        vm.setSort(SortField.NAME)
        advanceUntilIdle()
        assertEquals(SortField.NAME, vm.state.value.sort)
        assertEquals("name", repo.settings["default_sort"])
        // Direction is still descending after a sort field change.
        assertEquals(listOf("b.pdf", "a.pdf"), vm.state.value.items.map { it.name })

        vm.toggleDir()
        advanceUntilIdle()
        assertEquals(SortDir.ASC, vm.state.value.dir)
        assertEquals("asc", repo.settings["default_sort_dir"])
        assertEquals(listOf("a.pdf", "b.pdf"), vm.state.value.items.map { it.name })

        vm.setSort(SortField.SIZE)
        advanceUntilIdle()
        // Still ascending -> small file first.
        assertEquals(listOf("b.pdf", "a.pdf"), vm.state.value.items.map { it.name })
        assertEquals("size", repo.settings["default_sort"])

        // New ViewModel reads the saved choice.
        val second = CategoryViewModel(repo, "pdf")
        advanceUntilIdle()
        assertEquals(SortField.SIZE, second.state.value.sort)
        assertEquals(SortDir.ASC, second.state.value.dir)
    }
}
