package com.sagor.extbox

import android.app.Application
import com.sagor.extbox.data.CoreRepository
import com.sagor.extbox.data.ExtBoxRepository
import com.sagor.extbox.ui.theme.THEME_SYSTEM
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.launch
import uniffi.extbox_core.Core
import uniffi.extbox_core.initLogging
import java.io.File

class ExtBoxApp : Application() {
    lateinit var repository: ExtBoxRepository
        private set
    val theme = MutableStateFlow(THEME_SYSTEM)
    val motion = MutableStateFlow(true)
    private lateinit var core: Core

    private val ready = CompletableDeferred<Unit>()
    var initError: String? = null
        private set

    override fun onCreate() {
        super.onCreate()
        initLogging()
        CoroutineScope(SupervisorJob() + Dispatchers.IO).launch {
            try {
                val c = Core(File(filesDir, "extbox.db").path)
                core = c
                theme.value = try {
                    c.getSetting("theme") ?: THEME_SYSTEM
                } catch (_: Exception) {
                    THEME_SYSTEM
                }
                motion.value = try {
                    c.getSetting("motion") != "off"
                } catch (_: Exception) {
                    true
                }
                repository = CoreRepository(c)
            } catch (e: Exception) {
                initError = e.message ?: "Could not open the database"
            } finally {
                ready.complete(Unit)
            }
        }
    }

    suspend fun awaitReady() {
        ready.await()
    }

    fun setTheme(value: String) {
        theme.value = value
    }

    fun setMotion(enabled: Boolean) {
        motion.value = enabled
    }
}
