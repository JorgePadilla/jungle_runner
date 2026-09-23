package com.taphn.jungle_runner

import android.os.Bundle
import androidx.activity.enableEdgeToEdge
import io.flutter.embedding.android.FlutterFragmentActivity

class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // Android 15 (SDK 35) displays apps edge-to-edge by default. Calling
        // enableEdgeToEdge() opts in explicitly and provides backward-compatible
        // edge-to-edge handling on older Android versions, satisfying the Play
        // Console edge-to-edge recommendation.
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
    }
}
