package com.rahul.koin

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private var icon: String? = null
    private var awaiting = false
    private val draft get() = File(cacheDir, "backup.json")

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "koin/icon").setMethodCallHandler { call, result ->
            if (call.method != "set") return@setMethodCallHandler result.notImplemented()
            icon = call.arguments as String
            result.success(null)
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "koin/files").setMethodCallHandler { call, result ->
            if (call.method != "save") return@setMethodCallHandler result.notImplemented()
            if (pending != null) return@setMethodCallHandler result.error("busy", null, null)
            draft.writeText(call.argument<String>("content")!!)
            pending = result
            val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
                .addCategory(Intent.CATEGORY_OPENABLE)
                .setType(call.argument<String>("type") ?: "application/json")
                .putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
            try {
                startActivityForResult(intent, SAVE)
            } catch (e: ActivityNotFoundException) {
                pending = null
                result.error("picker", e.message, null)
            }
        }
    }

    override fun startActivityForResult(intent: Intent, requestCode: Int, options: Bundle?) {
        awaiting = true
        super.startActivityForResult(intent, requestCode, options)
    }

    override fun onStop() {
        super.onStop()
        if (awaiting) return
        val wanted = icon?.takeIf { it in ICONS } ?: return
        for (name in listOf(wanted) + (ICONS - wanted)) {
            val alias = ComponentName(this, "$packageName.Icon_$name")
            val setting = packageManager.getComponentEnabledSetting(alias)
            val on = setting == PackageManager.COMPONENT_ENABLED_STATE_ENABLED || (setting == PackageManager.COMPONENT_ENABLED_STATE_DEFAULT && name == ICONS.first())
            if (on == (name == wanted)) continue
            val state = if (name == wanted) PackageManager.COMPONENT_ENABLED_STATE_ENABLED else PackageManager.COMPONENT_ENABLED_STATE_DISABLED
            packageManager.setComponentEnabledSetting(alias, state, PackageManager.DONT_KILL_APP)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        awaiting = false
        if (requestCode != SAVE) return super.onActivityResult(requestCode, resultCode, data)
        val result = pending
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            draft.delete()
            result?.success(false)
            return
        }
        try {
            contentResolver.openOutputStream(uri, "wt")!!.use { out -> draft.inputStream().use { it.copyTo(out) } }
            draft.delete()
            result?.success(true)
        } catch (e: Exception) {
            draft.delete()
            result?.error("write", e.message, null)
        }
    }

    private companion object {
        const val SAVE = 4201
        val ICONS = listOf("pine", "mint", "mono", "sky", "midnight", "dark")
    }
}
