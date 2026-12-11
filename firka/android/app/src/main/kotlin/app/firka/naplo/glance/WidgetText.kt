package app.firka.naplo.glance

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import android.text.TextUtils
import android.util.TypedValue
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalContext
import androidx.glance.LocalSize
import org.brotli.dec.BrotliInputStream
import java.io.File
import kotlin.math.ceil

// The design's text styles. Launchers ignore custom fonts in widget layouts,
// so the text is drawn into a picture with the app's own fonts.
enum class WidgetFont(val asset: String, val weight: Int, val sizeSp: Float, val maxLines: Int) {
    Title(MONTSERRAT, 600, 16f, 2),
    TitleSmall(MONTSERRAT, 600, 14f, 1),
    Body(FIGTREE, 500, 12f, 1),
    BodyLarge(FIGTREE, 500, 14f, 1),
}

private const val MONTSERRAT = "assets/fonts/Montserrat-VariableFont_wght.ttf"
private const val FIGTREE = "assets/fonts/Figtree-VariableFont_wght.ttf"

private val typefaces = mutableMapOf<WidgetFont, Typeface>()

// The same font files Flutter uses. Release builds store them Brotli
// compressed (listed in brotli_manifest.json), so each is unpacked once into
// the cache, where Typeface can read it.
@Synchronized
fun widgetTypeface(context: Context, font: WidgetFont): Typeface = typefaces.getOrPut(font) {
    try {
        // a new install may bring new font files
        val installed = context.packageManager.getPackageInfo(context.packageName, 0).lastUpdateTime
        val file = File(context.cacheDir, "widget_fonts/$installed/" + font.asset.substringAfterLast('/'))
        if (!file.exists()) {
            file.parentFile?.mkdirs()
            val path = "flutter_assets/" + font.asset
            val compressed = compressedAssets(context).contains(font.asset)
            context.assets.open(path).use { raw ->
                val input = if (compressed) BrotliInputStream(raw) else raw
                val temp = File(file.path + ".tmp")
                temp.outputStream().use { input.copyTo(it) }
                temp.renameTo(file)
            }
        }
        Typeface.Builder(file).setFontVariationSettings("'wght' ${font.weight}").build()
    } catch (e: Exception) {
        android.util.Log.e("FirkaWidget", "could not load ${font.asset}", e)
        Typeface.create(Typeface.DEFAULT, font.weight, false)
    }
}

private fun compressedAssets(context: Context): Set<String> = try {
    val json = context.assets.open("flutter_assets/brotli_manifest.json").bufferedReader().use { it.readText() }
    val list = org.json.JSONObject(json).optJSONArray("assets")
    (0 until (list?.length() ?: 0)).map { list!!.getString(it) }.toSet()
} catch (_: java.io.FileNotFoundException) {
    // debug builds don't compress
    emptySet()
}

// [maxWidth] defaults to the widget's width less its 16dp padding. Long text
// is cut with an ellipsis, the picture is never stretched.
@Composable
fun FontText(
    text: String,
    font: WidgetFont,
    color: Color,
    modifier: GlanceModifier = GlanceModifier,
    maxWidth: Dp? = null,
) {
    if (text.isEmpty()) return
    val context = LocalContext.current
    val width = maxWidth ?: (LocalSize.current.width - 32.dp)
    Image(
        provider = ImageProvider(drawText(context, text, font, color, width)),
        contentDescription = text,
        modifier = modifier,
    )
}

private fun drawText(context: Context, text: String, font: WidgetFont, color: Color, maxWidth: Dp): Bitmap {
    val metrics = context.resources.displayMetrics
    val paint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
        typeface = widgetTypeface(context, font)
        textSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, font.sizeSp, metrics)
        this.color = color.toArgb()
    }
    val limit = (maxWidth.value * metrics.density).toInt().coerceAtLeast(1)
    val layout = StaticLayout.Builder.obtain(text, 0, text.length, paint, limit)
        .setAlignment(Layout.Alignment.ALIGN_NORMAL)
        .setIncludePad(false)
        .setMaxLines(font.maxLines)
        .setEllipsize(TextUtils.TruncateAt.END)
        .build()
    val width = (0 until layout.lineCount).maxOf { ceil(layout.getLineWidth(it)).toInt() }.coerceAtLeast(1)
    val bitmap = Bitmap.createBitmap(width, layout.height.coerceAtLeast(1), Bitmap.Config.ARGB_8888)
    layout.draw(Canvas(bitmap))
    // shown at its real size, not scaled from the default density
    bitmap.density = metrics.densityDpi
    return bitmap
}
