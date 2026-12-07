package app.firka.calendar

import android.content.ContentProviderOperation
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.CalendarContract
import android.provider.CalendarContract.Calendars
import android.provider.CalendarContract.Events
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

// A plugin and not a MainActivity channel so the FCM and alarm background
// engines get it too, they only register pub plugins.
class FirkaCalendarPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var context: Context
    private lateinit var channel: MethodChannel
    private val executor: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "app.firka/calendar")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        executor.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        executor.execute {
            try {
                val value: Any? = when (call.method) {
                    "listCalendars" -> listCalendars()
                    "createCalendar" -> createCalendar(
                        call.argument<String>("name")!!,
                        call.argument<Number>("color")!!.toInt(),
                    )
                    "queryEvents" -> queryEvents(
                        call.argument<String>("calendarId")!!,
                        call.argument<String>("uidPrefix")!!,
                    )
                    "applyChanges" -> {
                        applyChanges(
                            call.argument<String>("calendarId")!!,
                            call.argument<List<Map<String, Any?>>>("inserts")!!,
                            call.argument<List<Map<String, Any?>>>("updates")!!,
                            call.argument<List<String>>("deletes")!!,
                        )
                        null
                    }
                    "deleteEvents" -> {
                        deleteEvents(
                            call.argument<String>("calendarId")!!,
                            call.argument<String>("uidPrefix")!!,
                        )
                        null
                    }
                    else -> {
                        mainHandler.post { result.notImplemented() }
                        return@execute
                    }
                }
                mainHandler.post { result.success(value) }
            } catch (e: SecurityException) {
                mainHandler.post { result.error("permission", e.message, null) }
            } catch (e: Exception) {
                mainHandler.post { result.error("error", e.message, null) }
            }
        }
    }

    private fun listCalendars(): List<Map<String, Any?>> {
        val projection = arrayOf(
            Calendars._ID,
            Calendars.CALENDAR_DISPLAY_NAME,
            Calendars.CALENDAR_COLOR,
            Calendars.ACCOUNT_NAME,
        )
        val calendars = mutableListOf<Map<String, Any?>>()
        context.contentResolver.query(
            Calendars.CONTENT_URI,
            projection,
            "${Calendars.CALENDAR_ACCESS_LEVEL} >= ? AND ${Calendars.VISIBLE} = 1",
            arrayOf(Calendars.CAL_ACCESS_CONTRIBUTOR.toString()),
            "${Calendars._ID} ASC",
        )?.use { c ->
            while (c.moveToNext()) {
                calendars.add(
                    mapOf(
                        "id" to c.getLong(0).toString(),
                        "name" to (c.getString(1) ?: ""),
                        "color" to c.getInt(2),
                        "account" to (c.getString(3) ?: ""),
                    ),
                )
            }
        }
        return calendars
    }

    private fun createCalendar(name: String, color: Int): String {
        val uri = Calendars.CONTENT_URI.buildUpon()
            .appendQueryParameter(CalendarContract.CALLER_IS_SYNCADAPTER, "true")
            .appendQueryParameter(Calendars.ACCOUNT_NAME, ACCOUNT_NAME)
            .appendQueryParameter(Calendars.ACCOUNT_TYPE, CalendarContract.ACCOUNT_TYPE_LOCAL)
            .build()
        val values = ContentValues().apply {
            put(Calendars.ACCOUNT_NAME, ACCOUNT_NAME)
            put(Calendars.ACCOUNT_TYPE, CalendarContract.ACCOUNT_TYPE_LOCAL)
            put(Calendars.OWNER_ACCOUNT, ACCOUNT_NAME)
            put(Calendars.NAME, name)
            put(Calendars.CALENDAR_DISPLAY_NAME, name)
            put(Calendars.CALENDAR_COLOR, color)
            put(Calendars.CALENDAR_ACCESS_LEVEL, Calendars.CAL_ACCESS_OWNER)
            put(Calendars.VISIBLE, 1)
            put(Calendars.SYNC_EVENTS, 1)
            put(Calendars.CALENDAR_TIME_ZONE, TimeZone.getDefault().id)
        }
        val created = context.contentResolver.insert(uri, values)
            ?: throw IllegalStateException("Calendar insert returned null")
        return ContentUris.parseId(created).toString()
    }

    private fun queryEvents(calendarId: String, uidPrefix: String): List<Map<String, Any?>> {
        val projection = arrayOf(
            Events._ID,
            Events.UID_2445,
            Events.DTSTART,
            Events.DTEND,
            Events.DURATION,
            Events.RRULE,
            Events.EXDATE,
        )
        val events = mutableListOf<Map<String, Any?>>()
        context.contentResolver.query(
            Events.CONTENT_URI,
            projection,
            "${Events.CALENDAR_ID} = ? AND ${Events.UID_2445} LIKE ? AND ${Events.DELETED} = 0",
            arrayOf(calendarId, "$uidPrefix%"),
            "${Events._ID} ASC",
        )?.use { c ->
            while (c.moveToNext()) {
                events.add(
                    mapOf(
                        "id" to c.getLong(0).toString(),
                        "uid" to c.getString(1),
                        "dtstart" to c.getLong(2),
                        "dtend" to if (c.isNull(3)) null else c.getLong(3),
                        "duration" to c.getString(4),
                        "rrule" to c.getString(5),
                        "exdate" to c.getString(6),
                    ),
                )
            }
        }
        return events
    }

    private fun applyChanges(
        calendarId: String,
        inserts: List<Map<String, Any?>>,
        updates: List<Map<String, Any?>>,
        deletes: List<String>,
    ) {
        val ops = ArrayList<ContentProviderOperation>()
        for (event in inserts) {
            val values = timeValues(event).apply {
                put(Events.CALENDAR_ID, calendarId.toLong())
                put(Events.TITLE, event["title"] as String)
                put(Events.DESCRIPTION, event["description"] as String)
                put(Events.EVENT_LOCATION, event["location"] as String)
                put(Events.UID_2445, event["uid"] as String)
                put(Events.HAS_ALARM, 0)
                put(Events.EVENT_TIMEZONE, TimeZone.getDefault().id)
            }
            ops.add(ContentProviderOperation.newInsert(Events.CONTENT_URI).withValues(values).build())
        }
        for (event in updates) {
            ops.add(
                ContentProviderOperation.newUpdate(eventUri((event["id"] as String).toLong()))
                    .withValues(timeValues(event))
                    .build(),
            )
        }
        for (id in deletes) {
            ops.add(ContentProviderOperation.newDelete(eventUri(id.toLong())).build())
        }
        // Keeps each binder transaction small on calendars with many rows
        for (chunk in ops.chunked(100)) {
            context.contentResolver.applyBatch(CalendarContract.AUTHORITY, ArrayList(chunk))
        }
    }

    // Android wants DURATION on recurring events and DTEND on single ones,
    // the other one has to be cleared when an event switches between them.
    private fun timeValues(event: Map<String, Any?>): ContentValues {
        val start = (event["dtstart"] as Number).toLong()
        val end = (event["dtend"] as Number).toLong()
        val rrule = event["rrule"] as String?
        val exdate = event["exdate"] as String?
        return ContentValues().apply {
            put(Events.DTSTART, start)
            if (rrule != null) {
                put(Events.DURATION, "P${(end - start) / 1000}S")
                putNull(Events.DTEND)
                put(Events.RRULE, rrule)
                if (exdate != null) put(Events.EXDATE, exdate) else putNull(Events.EXDATE)
            } else {
                put(Events.DTEND, end)
                putNull(Events.DURATION)
                putNull(Events.RRULE)
                putNull(Events.EXDATE)
            }
        }
    }

    private fun deleteEvents(calendarId: String, uidPrefix: String) {
        context.contentResolver.delete(
            Events.CONTENT_URI,
            "${Events.CALENDAR_ID} = ? AND ${Events.UID_2445} LIKE ?",
            arrayOf(calendarId, "$uidPrefix%"),
        )
    }

    private fun eventUri(id: Long): Uri = ContentUris.withAppendedId(Events.CONTENT_URI, id)

    companion object {
        private const val ACCOUNT_NAME = "Firka"
    }
}
