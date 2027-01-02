package com.shinegold.shine_gold

import android.os.Build
import android.os.Bundle
import android.view.animation.DecelerateInterpolator
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        // The opening has drawn its first picture, the same sky. The logo of the
        // launch screen goes up into the light, where the app's own logo grows.
        splashScreen.setOnExitAnimationListener { launch ->
            val soft = DecelerateInterpolator()
            launch.iconView?.animate()
                ?.translationY(-launch.height * 0.06f)
                ?.setDuration(LEAVES)
                ?.setInterpolator(soft)
                ?.start()
            launch.animate()
                .alpha(0f)
                .setDuration(LEAVES)
                .setInterpolator(soft)
                .withEndAction { launch.remove() }
                .start()
        }
    }

    private companion object {
        /** In milliseconds. */
        const val LEAVES = 260L
    }
}
