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

    private class RootManager(
        val id: String,
        val name: String,
        val packageName: String,
    )

    private class RootSnapshot(
        val manager: RootManager?,
        val zygisk: Pair<String, String>,
        val moduleIds: List<String>,
        val at: Long,
    )

    companion object {
        private const val TAG = "HookEnvironmentProbe"
        private const val ROOT_TIMEOUT_MS = 2_500L

        /** Root / 模块列表走 su，缓存久一点，避免每次刷新都重复执行。 */
        private const val ROOT_CACHE_TTL_MS = 10_000L

        /** 已知 Zygisk 提供者的模块 id。 */
        private val ZYGISK_PROVIDER_IDS = setOf(
            "zygisksu",
            "zygisknext",
            "zygisk_next",
            "rezygisk",
            "neozygisk",
        )

        /** 名称里出现 zygisk 但不是提供者的模块（挂载/隐藏/助手类）。 */
        private val ZYGISK_EXCLUDED_KEYWORDS = listOf(
            "mount",
            "assistant",
            "hide",
            "frida",
        )

        /** 已安装的 Root 管理器包名 → (稳定标识, 展示名称)。 */
        private val ROOT_MANAGER_PACKAGES = listOf(
            Triple("com.sukisu.nova", "sukisu-nova", "SukiSU Nova"),
            Triple("com.sukisu.nova.pr", "sukisu-nova", "SukiSU Nova"),
            Triple("com.suki.su", "sukisu", "SukiSU Ultra"),
            Triple("com.suki.su.debug", "sukisu", "SukiSU Ultra"),
            Triple("com.rifsxd.ksunext", "kernelsu-next", "KernelSU Next"),
            Triple("me.weishu.kernelsu", "kernelsu", "KernelSU"),
            Triple("com.topjohnwu.magisk", "magisk", "Magisk"),
            Triple("me.bmax.apatch", "apatch", "APatch"),
        )

        /** 已安装的 Xposed 框架管理器包名 → 展示名称。 */
        private val XPOSED_MANAGER_PACKAGES = listOf(
            "org.matrix.vector.manager" to "Vector",
            "org.lsposed.vector" to "Vector",
            "org.lsposed.manager" to "LSPosed",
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
        val xposedManager = detectXposedManager()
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
            rootManagerId = snapshot.manager?.id ?: "none",
            rootManagerName = snapshot.manager?.name ?: "",
            rootManagerPackage = snapshot.manager?.packageName ?: "",
            zygiskProviderId = snapshot.zygisk.first,
            zygiskProviderName = snapshot.zygisk.second,
            xposedActive = xposedActive,
            xposedFrameworkName = LSPosed.getFrameworkName(),
            xposedFrameworkVersion = LSPosed.getFrameworkVersion(),
            xposedManagerInstalled = xposedManager != null,
            xposedManagerName = xposedManager?.second ?: "",
            xposedManagerPackage = xposedManager?.first ?: "",
            fridaInstalled = fridaInstalled,
            fridaReady = fridaReady,
            moduleIds = snapshot.moduleIds,
            hookEngine = engine,
        )
        LogX.d(
            TAG,
            "probe root=${data.rootManagerName} zygisk=${data.zygiskProviderName} " +
                "xposed=${data.xposedActive} manager=${data.xposedManagerName} " +
                "fridaReady=$fridaReady engine=$engine",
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
        val snapshot = RootSnapshot(
            manager = manager,
            zygisk = detectZygisk(manager, modules),
            moduleIds = modules.keys.sorted(),
            at = now,
        )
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

    /** 框架管理器已安装时返回 (包名, 展示名)；未安装返回 null。 */
    private fun detectXposedManager(): Pair<String, String>? {
        for ((packageName, label) in XPOSED_MANAGER_PACKAGES) {
            if (isInstalled(packageName)) return packageName to label
        }
        return null
    }

    /** 没有 Root 时返回 null。 */
    private fun detectRootManager(): RootManager? {
        if (!canExecuteSu()) return null

        for ((packageName, id, name) in ROOT_MANAGER_PACKAGES) {
            if (isInstalled(packageName)) {
                return RootManager(id = id, name = name, packageName = packageName)
            }
        }

        // 管理器可能被隐藏或改名，退回文件系统标记。
        val markers = runRoot("ls -d /data/adb/ksu /data/adb/ap /data/adb/magisk 2>/dev/null")
        if (markers.contains("/data/adb/ksu")) {
            return RootManager("kernelsu-family", "KernelSU / SukiSU", "")
        }
        if (markers.contains("/data/adb/ap")) return RootManager("apatch", "APatch", "me.bmax.apatch")
        if (markers.contains("/data/adb/magisk")) {
            return RootManager("magisk", "Magisk", "com.topjohnwu.magisk")
        }
        return RootManager("unknown", "", "")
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
        manager: RootManager?,
        modules: Map<String, String>,
    ): Pair<String, String> {
        for ((id, name) in modules) {
            val lowerId = id.lowercase()
            val lowerName = name.lowercase()
            val haystack = "$lowerId $lowerName"
            // 挂载、隐藏、Frida 模块也常带 zygisk 字样，但都不是提供者。
            if (ZYGISK_EXCLUDED_KEYWORDS.any { haystack.contains(it) }) continue
            if (haystack.contains("nyazygisk") || haystack.contains("nya-zygisk")) {
                return "nya" to name.ifBlank { "NyaZygisk" }
            }
            if (lowerId in ZYGISK_PROVIDER_IDS || haystack.contains("zygisk next")) {
                val friendly = when {
                    haystack.contains("rezygisk") -> "ReZygisk"
                    haystack.contains("neozygisk") -> "NeoZygisk"
                    haystack.contains("zygisk next") -> "Zygisk Next"
                    else -> name.ifBlank { "Zygisk Next" }
                }
                val providerId = when {
                    haystack.contains("rezygisk") -> "rezygisk"
                    haystack.contains("neozygisk") -> "neozygisk"
                    else -> "zygisk-next"
                }
                return providerId to friendly
            }
        }

        // SukiSU Nova 内置 NyaZygisk，无需额外安装模块。
        if (manager?.id == "sukisu-nova") return "nya" to "NyaZygisk"

        // 管理器被隐藏时无法按包名区分 SukiSU 变体，但 Zygisk 守护进程可以说明它正在运行。
        if (isZygiskDaemonRunning()) return "zygisk" to "Zygisk"

        if (manager?.id == "magisk" && isMagiskZygiskEnabled()) {
            return "magisk" to "Magisk Zygisk"
        }
        return "none" to ""
    }

    private fun isZygiskDaemonRunning(): Boolean {
        val output = runRoot("ps -A -o NAME 2>/dev/null | grep -i zygisk")
        return output.lineSequence().any { line ->
            val name = line.trim().lowercase()
            name.isNotEmpty() && !name.contains("grep") && name.contains("zygisk")
        }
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
