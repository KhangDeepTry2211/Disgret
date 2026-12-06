package com.nhom.focus.focus_app

import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.PowerManager

/**
 * 3.5 Dizzy (spec 037, ADR-0021): is the screen on and unlocked? A locked or switched-off screen is
 * not a distraction, so Flutter asks before it plans the Kiên trì ladder and cancels the plan when
 * the screen goes off. Needs no permission. Limit: the screen-off receiver lives with MainActivity,
 * so once Android freezes the process an already planned notification cannot be cancelled.
 */
object ScreenState {
    fun read(context: Context): Map<String, Boolean> {
        val power = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val keyguard = context.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        return mapOf(
            "interactive" to power.isInteractive,
            "locked" to keyguard.isKeyguardLocked,
        )
    }

    /** Tells Flutter, only if it is listening, when the screen turns off. Nothing is queued. */
    class OffReceiver : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action == Intent.ACTION_SCREEN_OFF) {
                NativeActions.send(NativeActions.SCREEN_OFF, queue = false)
            }
        }
    }

    fun filter() = IntentFilter(Intent.ACTION_SCREEN_OFF)
}
