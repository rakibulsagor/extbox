package com.sagor.extbox.ui.nav

import android.net.Uri
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Add
import androidx.compose.material.icons.outlined.Refresh
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.ListItem
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import com.sagor.extbox.data.ExtBoxRepository
import com.sagor.extbox.data.scanRoots
import com.sagor.extbox.ui.category.CategoryScreen
import com.sagor.extbox.ui.common.SheetDragHandle
import com.sagor.extbox.ui.extras.ExtrasScreen
import com.sagor.extbox.ui.format.FormatScreen
import com.sagor.extbox.ui.home.HomeScreen
import com.sagor.extbox.ui.search.SearchScreen
import com.sagor.extbox.ui.settings.SettingsScreen
import com.sagor.extbox.ui.theme.LocalBenchPalette
import kotlinx.coroutines.launch

private fun encodeExt(ext: String): String = if (ext.isEmpty()) "_none" else Uri.encode(ext)

private fun decodeExt(raw: String?): String = if (raw.isNullOrEmpty() || raw == "_none") "" else raw

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AppNav(
    repo: ExtBoxRepository,
    theme: String,
    motionEnabled: Boolean,
    onCycleTheme: () -> Unit,
) {
    val nav = rememberNavController()
    val backStack by nav.currentBackStackEntryAsState()
    val route = backStack?.destination?.route?.substringBefore('?') ?: "home"
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var sheetOpen by remember { mutableStateOf(false) }
    val duration = if (motionEnabled) 260 else 0

    val bottomBar: @Composable () -> Unit = {
        AppBottomBar(
            currentRoute = route,
            onNavigate = { dest ->
                if (route != dest) {
                    nav.navigate(dest) {
                        popUpTo("home") { saveState = false }
                        launchSingleTop = true
                    }
                }
            },
            onCenterClick = { sheetOpen = true },
        )
    }

    NavHost(
        navController = nav,
        startDestination = "home",
        enterTransition = { fadeIn(animationSpec = tween(duration)) },
        exitTransition = { fadeOut(animationSpec = tween(duration)) },
        popEnterTransition = { fadeIn(animationSpec = tween(duration)) },
        popExitTransition = { fadeOut(animationSpec = tween(duration)) },
    ) {
        composable("home") {
            HomeScreen(
                repo = repo,
                theme = theme,
                onOpenCategory = { ext -> nav.navigate("category?ext=${encodeExt(ext)}") },
                onOpenExtras = { nav.navigate("extras") },
                onEditFormat = { id -> nav.navigate("format?mode=edit&ext=&id=$id") },
                onCycleTheme = onCycleTheme,
                onSearch = { nav.navigate("search") },
                bottomBar = bottomBar,
            )
        }
        composable("search") {
            SearchScreen(
                repo = repo,
                onBack = { nav.popBackStack() },
            )
        }
        composable(
            route = "category?ext={ext}",
            arguments = listOf(
                navArgument("ext") {
                    type = NavType.StringType
                    defaultValue = ""
                }
            ),
        ) { entry ->
            val ext = decodeExt(entry.arguments?.getString("ext"))
            CategoryScreen(
                repo = repo,
                ext = ext,
                onBack = { nav.popBackStack() },
            )
        }
        composable("extras") {
            ExtrasScreen(
                onBack = { nav.popBackStack() },
                onOpenCategory = { ext -> nav.navigate("category?ext=${encodeExt(ext)}") },
                onPromote = { ext -> nav.navigate("format?mode=promote&ext=${Uri.encode(ext)}&id=-1") },
                bottomBar = bottomBar,
            )
        }
        composable("settings") {
            SettingsScreen(
                onBack = { nav.popBackStack() },
                bottomBar = bottomBar,
            )
        }
        composable(
            route = "format?mode={mode}&ext={ext}&id={id}",
            arguments = listOf(
                navArgument("mode") {
                    type = NavType.StringType
                    defaultValue = "add"
                },
                navArgument("ext") {
                    type = NavType.StringType
                    defaultValue = ""
                },
                navArgument("id") {
                    type = NavType.LongType
                    defaultValue = -1L
                },
            ),
        ) { entry ->
            val mode = entry.arguments?.getString("mode") ?: "add"
            val ext = entry.arguments?.getString("ext") ?: ""
            val id = entry.arguments?.getLong("id") ?: -1L
            FormatScreen(
                mode = mode,
                extArg = ext,
                idArg = id,
                onBack = { nav.popBackStack() },
            )
        }
    }

    if (sheetOpen) {
        val palette = LocalBenchPalette.current
        ModalBottomSheet(
            onDismissRequest = { sheetOpen = false },
            containerColor = palette.surface,
            shape = RoundedCornerShape(topStart = 14.dp, topEnd = 14.dp),
            dragHandle = { SheetDragHandle() },
        ) {
            Column(modifier = Modifier.padding(bottom = 24.dp)) {
                SheetAction(
                    label = "Add format",
                    icon = Icons.Outlined.Add,
                ) {
                    sheetOpen = false
                    nav.navigate("format?mode=add&ext=&id=-1")
                }
                SheetAction(
                    label = "Scan files",
                    icon = Icons.Outlined.Refresh,
                ) {
                    sheetOpen = false
                    scope.launch {
                        try {
                            repo.startScan(scanRoots(context))
                        } catch (_: Exception) {
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun SheetAction(label: String, icon: ImageVector, onClick: () -> Unit) {
    val palette = LocalBenchPalette.current
    ListItem(
        headlineContent = { Text(label) },
        leadingContent = { Icon(imageVector = icon, contentDescription = null, tint = palette.ink2) },
        modifier = Modifier.clickable(onClick = onClick),
    )
}
