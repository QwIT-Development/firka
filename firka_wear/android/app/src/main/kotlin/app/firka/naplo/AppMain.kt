package app.firka.naplo

import android.app.Application
import android.content.Context
import dev.flutter.plugins.brotli.FlutterBrotli

class AppMain : Application() {
    override fun attachBaseContext(base: Context) {
        super.attachBaseContext(base)
        // Before onCreate: ContentProviders start in between and must not
        // reach Flutter before the compressed libraries are unpacked.
        FlutterBrotli.install(this)
    }
}
