package kz.samira.secretframe.playtest
import android.app.Activity
import android.os.Bundle
import android.view.WindowManager
import android.webkit.WebView
class PlayActivity : Activity() {
    private var game: WebView? = null
    override fun onBackPressed() {
        game?.evaluateJavascript("typeof window.onGameBack === 'function' && window.onGameBack()") { handled ->
            if (!java.lang.Boolean.parseBoolean(handled)) finish()
        }
    }
    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        val view = WebView(this)
        game = view
        view.settings.javaScriptEnabled = true
        view.settings.domStorageEnabled = true
        view.settings.allowContentAccess = false
        view.settings.blockNetworkLoads = true
        view.setBackgroundColor(0xfff5fbff.toInt())
        setContentView(view)
        view.loadUrl("file:///android_asset/game.html")
    }
}
