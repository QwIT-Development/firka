package app.firka.naplo

import android.app.NotificationManager
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.AdaptiveIconDrawable
import android.os.Bundle
import android.util.Log
import androidx.glance.appwidget.updateAll
import app.firka.naplo.glance.TimetableWidget
import app.firka.naplo.glance.TimetableWidgetReceiver
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {

    private val channel = "firka.app/main"
    private val wearSyncChannel = "app.firka/wear_sync"
    private val progressNotificationChannel = "app.firka/progress_notification"

    private fun forceIconUpdate() {
        try {
            val intent = Intent("android.intent.action.MAIN")
            intent.addCategory("android.intent.category.HOME")
            intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
            context.startActivity(intent)

        } catch (_: Exception) {
            Thread.sleep(2000)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, wearSyncChannel).setMethodCallHandler { call, result ->
            when (call.method) {
                "startWearSyncService" -> {
                    val args = call.arguments as? Map<*, *>
                    val cachePath = args?.get("cachePath") as? String
                    val appDirPath = args?.get("appDirPath") as? String
                    if (cachePath != null && appDirPath != null) {
                        val messenger = flutterEngine.dartExecutor.binaryMessenger
                        val ch = MethodChannel(messenger, wearSyncChannel)
                        ch.invokeMethod("getLocalizedString", "wearSyncNotificationTitle", object : MethodChannel.Result {
                            override fun success(titleResult: Any?) {
                                val title = titleResult as? String ?: "Syncing with watch"
                                ch.invokeMethod("getLocalizedString", "wearSyncNotificationText", object : MethodChannel.Result {
                                    override fun success(textResult: Any?) {
                                        val text = textResult as? String ?: ""
                                        val intent = Intent(this@MainActivity, WearSyncForegroundService::class.java).apply {
                                            action = WearSyncForegroundService.ACTION_START
                                            putExtra(WearSyncForegroundService.EXTRA_CACHE_PATH, cachePath)
                                            putExtra(WearSyncForegroundService.EXTRA_APP_DIR_PATH, appDirPath)
                                            putExtra(WearSyncForegroundService.EXTRA_NOTIFICATION_TITLE, title)
                                            putExtra(WearSyncForegroundService.EXTRA_NOTIFICATION_TEXT, text)
                                        }
                                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                            startForegroundService(intent)
                                        } else {
                                            startService(intent)
                                        }
                                        result.success(null)
                                    }
                                    override fun error(code: String, msg: String?, details: Any?) { result.success(null) }
                                    override fun notImplemented() { result.success(null) }
                                })
                            }
                            override fun error(code: String, msg: String?, details: Any?) { result.error(code, msg, details) }
                            override fun notImplemented() { result.notImplemented() }
                        })
                    } else {
                        result.error("INVALID_ARGS", "cachePath and appDirPath required", null)
                    }
                }
                "stopWearSyncService" -> {
                    val intent = Intent(this, WearSyncForegroundService::class.java).apply {
                        action = WearSyncForegroundService.ACTION_STOP
                    }
                    startService(intent)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, progressNotificationChannel).setMethodCallHandler { call, result ->
            when (call.method) {
                "startProgressService" -> {
                    val intent = Intent(this, ProgressNotificationForegroundService::class.java).apply {
                        action = ProgressNotificationForegroundService.ACTION_START
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(intent)
                    } else {
                        startService(intent)
                    }
                    result.success(true)
                }
                "stopProgressService" -> {
                    val intent = Intent(this, ProgressNotificationForegroundService::class.java).apply {
                        action = ProgressNotificationForegroundService.ACTION_STOP
                    }
                    startService(intent)
                    result.success(true)
                }
                "isProgressServiceRunning" -> {
                    val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
                    val isNotifActive = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        try {
                            nm.activeNotifications?.any { it.id == 4002 } ?: false
                        } catch (e: Exception) {
                            ProgressNotificationForegroundService.isRunning
                        }
                    } else {
                        ProgressNotificationForegroundService.isRunning
                    }
                    result.success(ProgressNotificationForegroundService.isRunning && isNotifActive)
                }
                "updateProgressStrings" -> {
                    @Suppress("UNCHECKED_CAST")
                    val strings = call.arguments as? Map<String, String>
                    if (strings != null) {
                        ProgressNotificationForegroundService.saveStrings(this, strings)
                        if (ProgressNotificationForegroundService.isRunning) {
                            val intent = Intent(this, ProgressNotificationForegroundService::class.java).apply {
                                action = ProgressNotificationForegroundService.ACTION_UPDATE
                            }
                            startService(intent)
                        }
                        result.success(true)
                    } else {
                        result.error("INVALID_ARGS", "strings map required", null)
                    }
                }
                "schedule6AmAlarm" -> {
                    ProgressAlarmReceiver.scheduleNext6AmAlarm(this)
                    result.success(true)
                }
                "cancel6AmAlarm" -> {
                    ProgressAlarmReceiver.cancel6AmAlarm(this)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel).setMethodCallHandler {
                call, result ->
            when (call.method) {
                "get_info" -> {
                    result.success("${Build.MODEL};" +
                            "${Build.VERSION.RELEASE};" +
                            "${Build.VERSION.SDK_INT}")
                }
                // ".Default" ships enabled so a fresh install always has a
                // launcher entry, which means an update lands with it on even
                // for someone already using a custom icon — two icons. Called
                // on startup to put that right.
                "reconcile_icon" -> {
                    try {
                        val pn = context.packageName
                        val ns = MainActivity::class.java.name.substringBeforeLast('.')
                        val custom = call.argument<String?>("icon")
                        val def = ComponentName(pn, "$ns.Default")
                        val want = if (custom == null) {
                            PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                        } else {
                            PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                        }
                        if (packageManager.getComponentEnabledSetting(def) != want) {
                            Log.d("firka", "Reconciling $ns.Default -> $want")
                            packageManager.setComponentEnabledSetting(
                                def, want, PackageManager.DONT_KILL_APP
                            )
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        e.printStackTrace()
                        result.success(false)
                    }
                }
                "set_icon" -> {
                    try {
                        val pn = context.packageName
                        // The aliases are declared relative to the manifest
                        // namespace, not the applicationId, so on a build with
                        // an id suffix (.debug) the two differ and the class
                        // names have to come from the namespace.
                        val ns = MainActivity::class.java.name.substringBeforeLast('.')
                        val icon = call.argument<String?>("icon")
                        val icons = call.argument<String>("icons")!!.split(",")

                        // ".Default" is the launcher entry used when no custom
                        // icon is picked. MainActivity is never touched: it
                        // hosts the running task, and disabling that kills it.
                        val target = icon ?: "Default"

                        // Enable the new entry before retiring the old ones, so
                        // the package is never left with no launcher component.
                        Log.d("firka", "Enabling activity: $ns.$target")
                        packageManager.setComponentEnabledSetting(
                            ComponentName(pn, "$ns.$target"),
                            PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                            PackageManager.DONT_KILL_APP
                        )

                        for (ic in icons + "Default") {
                            if (ic == target) continue
                            // The custom aliases ship as enabled="false", so
                            // DEFAULT turns them off without an explicit
                            // disable, which is what tends to take the task
                            // down with it. ".Default" ships enabled, so that
                            // one has to be disabled outright or the launcher
                            // ends up showing two icons.
                            val state = if (ic == "Default") {
                                PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                            } else {
                                PackageManager.COMPONENT_ENABLED_STATE_DEFAULT
                            }
                            Log.d("firka", "Retiring activity: $ns.$ic")
                            packageManager.setComponentEnabledSetting(
                                ComponentName(pn, "$ns.$ic"),
                                state,
                                PackageManager.DONT_KILL_APP
                            )
                        }

                        forceIconUpdate()

                    } catch (e: Exception) {
                        e.printStackTrace()
                    }
                        result.success(true)
                }
                "refreshTimetableWidget" -> {
                    CoroutineScope(SupervisorJob() + Dispatchers.Default).launch {
                        try {
                            val appContext = context.applicationContext
                            val intent = Intent(appContext, TimetableWidgetReceiver::class.java).apply {
                                action = TimetableWidgetReceiver.ACTION_REFRESH_WIDGET
                            }
                            appContext.sendBroadcast(intent)
                            TimetableWidget().updateAll(appContext)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("refresh_failed", e.message, null)
                        }
                    }
                }
                "app_icon_png" -> {
                    val icon = call.argument<String>("icon")!!
                    val size = call.argument<Int>("size")!!
                    CoroutineScope(SupervisorJob() + Dispatchers.Default).launch {
                        val png = try {
                            renderAppIcon(icon, size)
                        } catch (e: Exception) {
                            Log.e("firka", "Could not draw app icon $icon", e)
                            null
                        }
                        withContext(Dispatchers.Main) {
                            if (png != null) {
                                result.success(png)
                            } else {
                                result.error("app_icon_png", "No launcher icon for $icon", null)
                            }
                        }
                    }
                }
                "isGmsAvailable" -> {
                    try {
                        val availability = GoogleApiAvailability.getInstance()
                        val resultCode = availability.isGooglePlayServicesAvailable(context)
                        result.success(resultCode == ConnectionResult.SUCCESS)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent?) {
        val action = intent?.getStringExtra("action")
        if (action == "pin_widget") {
            val appWidgetManager = AppWidgetManager.getInstance(this)
            val myProvider = ComponentName(this, TimetableWidgetReceiver::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && appWidgetManager.isRequestPinAppWidgetSupported) {
                appWidgetManager.requestPinAppWidget(myProvider, null, null)
            }
        } else if (action == "refresh_widget") {
            val appContext = applicationContext
            val refreshIntent = Intent(appContext, TimetableWidgetReceiver::class.java).apply {
                this.action = TimetableWidgetReceiver.ACTION_REFRESH_WIDGET
            }
            appContext.sendBroadcast(refreshIntent)
        }
    }

    /** PNG of an app icon choice, drawn from its launcher icon in res/mipmap. */
    private fun renderAppIcon(icon: String, size: Int): ByteArray {
        // The _round variants are the ones the manifest references, so
        // resource shrinking keeps them. Both are the same adaptive icon.
        val id = if (icon == "original") {
            R.mipmap.launcher_icon
        } else {
            resources.getIdentifier("ic_${icon}_round", "mipmap", packageName)
        }
        require(id != 0) { "No mipmap for $icon" }
        val drawable = resources.getDrawable(id, null)
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        if (drawable is AdaptiveIconDrawable) {
            // The layers are 108dp, of which the middle 72dp is the icon.
            val bleed = size / 4
            listOfNotNull(drawable.background, drawable.foreground).forEach {
                it.setBounds(-bleed, -bleed, size + bleed, size + bleed)
                it.draw(canvas)
            }
        } else {
            drawable.setBounds(0, 0, size, size)
            drawable.draw(canvas)
        }
        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
        bitmap.recycle()
        return out.toByteArray()
    }
}
