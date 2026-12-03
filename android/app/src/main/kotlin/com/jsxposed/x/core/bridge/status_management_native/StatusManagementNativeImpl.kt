package com.jsxposed.x.core.bridge.status_management_native

import android.content.Context
import android.os.Build
import androidx.annotation.RequiresApi
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class StatusManagementNativeImpl(private val context: Context) : StatusManagementNative {

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    override fun isHook(): Boolean = StatusManagement(context).isHook()

    @RequiresApi(Build.VERSION_CODES.O)
    override fun isRoot(): Boolean = StatusManagement(context).isRoot()

    override fun isFrida(): FridaStatusData = StatusManagement(context).isFrida()

    override fun getHookEnvironment(
        forceRefresh: Boolean,
        callback: (Result<HookEnvironmentData>) -> Unit,
    ) {
        scope.launch {
            try {
                val environment = HookEnvironmentProbe(context).probe(forceRefresh)
                withContext(Dispatchers.Main) {
                    callback(Result.success(environment))
                }
            } catch (e: Exception) {
                withContext(Dispatchers.Main) {
                    callback(Result.failure(e))
                }
            }
        }
    }
}
