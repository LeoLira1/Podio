package br.com.podio.podio

import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.SoundPool
import android.os.Build
import android.os.Bundle
import android.view.View
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var som: SoundPool? = null
    private var somFalta = 0

    private val ehTv: Boolean
        get() = packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK) ||
            intent?.hasCategory(Intent.CATEGORY_LEANBACK_LAUNCHER) == true

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Na TV, a tela não apaga enquanto o app estiver aberto.
        if (ehTv) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        // O app desenha o próprio foco; sem isto o Android põe um contorno na tela toda.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            findViewById<View>(FLUTTER_VIEW_ID)?.defaultFocusHighlightEnabled = false
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        som = SoundPool.Builder()
            .setAudioAttributes(
                AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build(),
            ).build().also { somFalta = it.load(this, R.raw.falta, 1) }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "podio").setMethodCallHandler { c, r ->
            when (c.method) {
                "ehTv" -> r.success(ehTv)
                "tocarFalta" -> { som?.play(somFalta, 1f, 1f, 1, 0, 1f); r.success(null) }
                "agendarEnvio" -> { EnvioService.agendar(this); r.success(null) }
                "jaEnviadas" -> r.success(EnvioService.retirarEnviadas(this))
                else -> r.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        som?.release()
        som = null
        super.onDestroy()
    }
}
