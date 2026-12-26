package com.sagor.extbox

import androidx.compose.ui.test.assertCountEquals
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.sagor.extbox.ui.home.HomeScreen
import com.sagor.extbox.ui.home.HomeViewModel
import com.sagor.extbox.ui.theme.ExtBoxTheme
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import uniffi.extbox_core.Category
import uniffi.extbox_core.CategoryWithCount

@RunWith(AndroidJUnit4::class)
class HomeScreenTest {
    @get:Rule
    val composeRule = createComposeRule()

    @Test
    fun homeShowsTwelveCategoriesAndExtras() {
        val repo = FakeRepository()
        val exts = listOf("pdf", "png", "jpg", "csv", "docx", "xlsx", "pptx", "txt", "mp4", "mp3", "zip", "apk")
        repo.categories = exts.mapIndexed { i, ext ->
            CategoryWithCount(
                category = Category(
                    id = i.toLong() + 1,
                    name = ext.uppercase(),
                    ext = ext,
                    icon = "file",
                    color = 0xFF112233,
                    isBuiltin = true,
                    isHidden = false,
                    isPinned = false,
                    sortIndex = i,
                ),
                count = i.toLong(),
            )
        }
        repo.extrasCountValue = 3
        val vm = HomeViewModel(repo) { emptyList() }

        composeRule.setContent {
            ExtBoxTheme {
                HomeScreen(
                    repo = repo,
                    theme = "dark",
                    onOpenCategory = {},
                    onOpenExtras = {},
                    onEditFormat = {},
                    onCycleTheme = {},
                    onSearch = {},
                    bottomBar = {},
                    viewModel = vm,
                )
            }
        }

        composeRule.waitUntil(timeoutMillis = 5000) {
            composeRule.onAllNodesWithTag("categoryCard").fetchSemanticsNodes().size == 13
        }
        composeRule.onAllNodesWithTag("categoryCard").assertCountEquals(13)
        composeRule.onNodeWithText("Extras").assertIsDisplayed()
    }
}
