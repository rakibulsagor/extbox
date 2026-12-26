package com.sagor.extbox

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalLifecycleOwner
import androidx.compose.material3.Text
import com.sagor.extbox.ui.theme.LocalBenchPalette
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.sagor.extbox.permission.PermissionScreen
import com.sagor.extbox.permission.StoragePermission
import com.sagor.extbox.ui.nav.AppNav
import com.sagor.extbox.ui.theme.ExtBoxTheme
import com.sagor.extbox.ui.theme.nextTheme
import kotlinx.coroutines.launch

class MainActivity : ComponentActivity() {
    private val permissionLauncher = registerForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions()
    ) { }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val app = application as ExtBoxApp
        setContent {
            var granted by remember { mutableStateOf(StoragePermission.isGranted(this)) }
            val lifecycleOwner = LocalLifecycleOwner.current
            DisposableEffect(lifecycleOwner) {
                val observer = LifecycleEventObserver { _, event ->
                    if (event == Lifecycle.Event.ON_RESUME) {
                        granted = StoragePermission.isGranted(this@MainActivity)
                    }
                }
                lifecycleOwner.lifecycle.addObserver(observer)
                onDispose { lifecycleOwner.lifecycle.removeObserver(observer) }
            }
            val theme by app.theme.collectAsStateWithLifecycle()
            val motion by app.motion.collectAsStateWithLifecycle()
            val ready by produceState(initialValue = false) {
                app.awaitReady()
                value = true
            }
            val scope = rememberCoroutineScope()
            ExtBoxTheme(theme = theme) {
                when {
                    !granted -> {
                        PermissionScreen(
                            onGrant = {
                                StoragePermission.request(this@MainActivity, permissionLauncher)
                            }
                        )
                    }
                    !ready -> {
                        Box(
                            modifier = Modifier
                                .fillMaxSize()
                                .background(LocalBenchPalette.current.bench),
                        )
                    }
                    app.initError != null -> {
                        Box(
                            modifier = Modifier
                                .fillMaxSize()
                                .background(LocalBenchPalette.current.bench),
                            contentAlignment = Alignment.Center,
                        ) {
                            Text(
                                text = "Could not open the database. Restart the app.",
                                color = LocalBenchPalette.current.ink2,
                            )
                        }
                    }
                    else -> {
                        AppNav(
                            repo = app.repository,
                            theme = theme,
                            motionEnabled = motion,
                            onCycleTheme = {
                                val next = nextTheme(theme)
                                app.setTheme(next)
                                scope.launch {
                                    try {
                                        app.repository.setSetting("theme", next)
                                    } catch (_: Exception) {
                                    }
                                }
                            },
                        )
                    }
                }
            }
        }
    }
}
