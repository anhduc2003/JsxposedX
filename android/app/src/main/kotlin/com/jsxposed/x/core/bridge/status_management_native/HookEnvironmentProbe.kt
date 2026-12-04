package com.jsxposed.x.core.bridge.status_management_native

import android.content.Context
import android.content.pm.PackageManager
import com.jsxposed.x.core.bridge.lsposed_native.LSPosed
import com.jsxposed.x.core.bridge.zygisk_frida_native.ZygiskFrida
import com.jsxposed.x.core.utils.log.LogX
import java.util.concurrent.TimeUnit

/**
 * 探测设备上真实存在的 Root 方案、Zygisk 提供者与 Hook 通道。
 *
 * 应用不再把 LSPosed 当作唯一前提：SukiSU Nova 等 KernelSU 系方案内置
 * Zygisk（NyaZygisk），配合 zygisk-frida 模块即可在没有 Xposed 的情况下
 * 完成进程内 Hook；LSPosed / Vector 则提供 libxposed 的 Xposed 通道。
 */
class HookEnvironmentProbe(private val context: Context) {

    private class RootSnapshot(
        val manager: Pair<String, String>?,
        val zygisk: Pair<String, String>,
        val at: Long,
    )

    companion object {
        private const val TAG = "HookEnvironmentProbe"
        private const val ROOT_TIMEOUT_MS = 2_500L

        /** Root / 模块列表走 su，缓存久一点，避免每次刷新都重复执行。 */
        private const val ROOT_CACHE_TTL_MS = 10_000L

        /** 已安装的 Root 管理器包名 → (稳定标识, 展示名称)。 */
        private val ROOT_MANAGER_PACKAGES = listOf(
            Triple("com.sukisu.nova", "sukisu-nova", "SukiSU Nova"),
            Triple("com.suki.su", "sukisu", "SukiSU Ultra"),
            Triple("com.suki.su.debug", "sukisu", "SukiSU Ultra"),
            Triple("com.rifsxd.ksunext", "kernelsu-next", "KernelSU Next"),
            Triple("me.weishu.kernelsu", "kernelsu", "KernelSU"),
            Triple("com.topjohnwu.magisk", "magisk", "Magisk"),
            Triple("me.bmax.apatch", "apatch", "APatch"),
        )

        private val MODULE_PROP_SCRIPT = """
            for d in /data/adb/modules/*; do
              [ -f "${'$'}d/module.prop" ] || continue
              echo "@@${'$'}(basename "${'$'}d")"
              grep -m1 '^name=' "${'$'}d/module.prop" 2>/dev/null
            done
        """.trimIndent()

        @Volatile
        private var rootCache: RootSnapshot? = null

        @Volatile
        private var rootCacheAt = 0L

        fun invalidate() {
            rootCache = null
            rootCacheAt = 0L
        }
    }

    fun probe(forceRefresh: Boolean = false): HookEnvironmentData {
        val snapshot = resolveRoot(forceRefresh)

        // Xposed 绑定与 Frida 模块状态变化比 Root 方案频繁，每次都重新读取。
        val xposedActive = ensureXposedService()
        val frida = ZygiskFrida()
        val fridaInstalled = snapshot.manager != null && frida.isModuleInstalled()
        val fridaReady = fridaInstalled && frida.isModuleReady()

        val engine = when {
            xposedActive -> "xposed"
            fridaReady -> "frida"
            else -> "none"
        }

        val data = HookEnvironmentData(
            rooted = snapshot.manager != null,
            rootManagerId = snapshot.manager?.first ?: "none",
            rootManagerName = snapshot.manager?.second ?: "",
            zygiskProviderId = snapshot.zygisk.first,
            zygiskProviderName = snapshot.zygisk.second,
            xposedActive = xposedActive,
            xposedFrameworkName = LSPosed.getFrameworkName(),
            xposedFrameworkVersion = LSPosed.getFrameworkVersion(),
            fridaInstalled = fridaInstalled,
            fridaReady = fridaReady,
            hookEngine = engine,
        )
        LogX.d(
            TAG,
            "probe root=${data.rootManagerName} zygisk=${data.zygiskProviderName} " +
                "xposed=${data.xposedActive} fridaReady=$fridaReady engine=$engine",
        )
        return data
    }

    private fun resolveRoot(forceRefresh: Boolean): RootSnapshot {
        val now = System.currentTimeMillis()
        val cached = rootCache
        if (!forceRefresh && cached != null && now - rootCacheAt < ROOT_CACHE_TTL_MS) {
            return cached
        }

        val manager = detectRootManager()
        val modules = if (manager != null) readModuleProps() else emptyMap()
        val snapshot = RootSnapshot(manager, detectZygisk(manager, modules), now)
        rootCache = snapshot
        rootCacheAt = now
        return snapshot
    }

    private fun ensureXposedService(): Boolean {
        if (!LSPosed.isServiceConnected()) {
            LSPosed.initService(context.applicationContext)
        }
        return LSPosed.isServiceConnected()
    }

    /** 返回 (标识, 展示名称)；没有 Root 时返回 null。 */
    private fun detectRootManager(): Pair<String, String>? {
        if (!canExecuteSu()) return null

        for ((packageName, id, name) in ROOT_MANAGER_PACKAGES) {
            if (isInstalled(packageName)) return id to name
        }

        // 管理器可能被隐藏或改名，退回文件系统标记。
        val markers = runRoot("ls -d /data/adb/ksu /data/adb/ap /data/adb/magisk 2>/dev/null")
        if (markers.contains("/data/adb/ksu")) return "kernelsu-family" to "KernelSU / SukiSU"
        if (markers.contains("/data/adb/ap")) return "apatch" to "APatch"
        if (markers.contains("/data/adb/magisk")) return "magisk" to "Magisk"
        return "unknown" to ""
    }

    private fun isInstalled(packageName: String): Boolean {
        return try {
            context.packageManager.getPackageInfo(packageName, 0)
            true
        } catch (_: PackageManager.NameNotFoundException) {
            false
        } catch (_: Exception) {
            false
        }
    }

    private fun canExecuteSu(): Boolean {
        return try {
            val process = Runtime.getRuntime().exec(arrayOf("su", "-c", "id"))
            val finished = process.waitFor(1_500, TimeUnit.MILLISECONDS)
            if (!finished) {
                process.destroy()
                false
            } else {
                process.inputStream.use { it.bufferedReader().readText() }
                process.errorStream.use { it.bufferedReader().readText() }
                process.exitValue() == 0
            }
        } catch (e: Exception) {
            LogX.e(TAG, "su check failed: ${e.message}")
            false
        }
    }

    private fun readModuleProps(): Map<String, String> {
        val output = runRoot(MODULE_PROP_SCRIPT)
        val modules = linkedMapOf<String, String>()
        var current: String? = null
        output.lineSequence().forEach { raw ->
            val line = raw.trim()
            when {
                line.startsWith("@@") -> {
                    current = line.removePrefix("@@").trim()
                    if (!current.isNullOrEmpty()) modules[current!!] = ""
                }
                line.startsWith("name=") && !current.isNullOrEmpty() -> {
                    modules[current!!] = line.removePrefix("name=").trim()
                }
            }
        }
        return modules
    }

    /** 返回 (提供者标识, 展示名称)；没有可用 Zygisk 时标识为 none。 */
    private fun detectZygisk(
        manager: Pair<String, String>?,
        modules: Map<String, String>,
    ): Pair<String, String> {
        for ((id, name) in modules) {
            val lowerId = id.lowercase()
            val lowerName = name.lowercase()
            val haystack = "$lowerId $lowerName"
            // Zygisk Assistant 是隐藏模块，不提供注入能力。
            if (haystack.contains("assistant")) continue
            if (haystack.contains("nyazygisk") || haystack.contains("nya-zygisk")) {
                return "nya" to name.ifBlank { "NyaZygisk" }
            }
            if (lowerId == "zygisksu" || lowerId == "zygisknext" || haystack.contains("zygisk next")) {
                return "zygisk-next" to name.ifBlank { "Zygisk Next" }
            }
            if (lowerId == "rezygisk") return "rezygisk" to name.ifBlank { "ReZygisk" }
            if (lowerId == "neozygisk") return "neozygisk" to name.ifBlank { "NeoZygisk" }
            if (haystack.contains("zygisk")) return lowerId to name.ifBlank { id }
        }

        // SukiSU Nova 内置 NyaZygisk，无需额外安装模块。
        if (manager?.first == "sukisu-nova") return "nya" to "NyaZygisk"
        if (manager?.first == "magisk" && isMagiskZygiskEnabled()) {
            return "magisk" to "Magisk Zygisk"
        }
        return "none" to ""
    }

    private fun isMagiskZygiskEnabled(): Boolean {
        val output = runRoot("magisk --sqlite \"SELECT value FROM settings WHERE key='zygisk'\" 2>/dev/null")
        return output.contains("=1")
    }

    private fun runRoot(script: String): String {
        return try {
            val process = Runtime.getRuntime().exec(arrayOf("su", "-c", script))
            val finished = process.waitFor(ROOT_TIMEOUT_MS, TimeUnit.MILLISECONDS)
            if (!finished) {
                process.destroy()
                LogX.e(TAG, "root probe timed out")
                return ""
            }
            val stdout = process.inputStream.use { it.bufferedReader().readText() }
            process.errorStream.use { it.bufferedReader().readText() }
            stdout.trim()
        } catch (e: Exception) {
            LogX.e(TAG, "root probe failed: ${e.message}")
            ""
        }
    }
}
