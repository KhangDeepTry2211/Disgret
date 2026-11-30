package com.nhom.focus.focus_app

import android.animation.TimeAnimator
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.drawable.Drawable
import android.provider.Settings
import android.util.AttributeSet
import android.view.View
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

/**
 * 2.3 Màn can thiệp (specs 019, 028): the round Gret swims in from the left, then breathes with
 * the student inside the countdown ring (4 s in, 4 s out) while a few bubbles rise. One
 * TimeAnimator drives everything; with the system "remove animations" setting Gret simply stands.
 * Gret's art is res/drawable/gret_away.xml, converted from assets/mascots/gret/gret-away.svg, so
 * it matches the Flutter screens.
 */
class GretGuardView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : View(context, attrs) {

    private val gret: Drawable = context.getDrawable(R.drawable.gret_away)!!.mutate()
    private val density = resources.displayMetrics.density

    private val ringTrack = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        color = context.getColor(R.color.intervention_ring_track)
    }
    private val ringFill = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        color = context.getColor(R.color.disgret_sun)
    }
    private val bubblePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = 1.5f * density
        color = context.getColor(R.color.intervention_bubble)
    }
    private val ringBox = RectF()

    private val animator = TimeAnimator()
    private var elapsed = 0L
    private var lastInhale: Boolean? = null

    /** False when the system "remove animations" setting is on. */
    val animationsOn: Boolean = Settings.Global.getFloat(
        context.contentResolver,
        Settings.Global.ANIMATOR_DURATION_SCALE,
        1f,
    ) > 0f

    /** Share of the wait still left, from 1 to 0, drawn as the sun-yellow ring. */
    var remaining = 1f
        set(value) {
            field = value.coerceIn(0f, 1f)
            invalidate()
        }

    /** Called with true at the start of each inhale and false at each exhale. */
    var onBreath: ((inhale: Boolean) -> Unit)? = null

    init {
        animator.setTimeListener { _, total, _ ->
            elapsed = total
            reportBreath()
            invalidate()
        }
    }

    /** Starts the entrance again, for a new block on the same screen. */
    fun restart() {
        elapsed = 0L
        lastInhale = null
        animator.cancel()
        if (animationsOn) animator.start() else invalidate()
    }

    override fun onDetachedFromWindow() {
        animator.cancel()
        super.onDetachedFromWindow()
    }

    private fun reportBreath() {
        if (elapsed < ENTRANCE_MILLIS) return
        val inhale = (elapsed - ENTRANCE_MILLIS) % BREATH_MILLIS < BREATH_MILLIS / 2
        if (inhale != lastInhale) {
            lastInhale = inhale
            onBreath?.invoke(inhale)
        }
    }

    override fun onDraw(canvas: Canvas) {
        val centreX = width / 2f
        val centreY = height / 2f
        val stroke = RING_WIDTH_DP * density
        val radius = min(width, height) / 2f - stroke
        ringTrack.strokeWidth = stroke
        ringFill.strokeWidth = stroke
        canvas.drawCircle(centreX, centreY, radius, ringTrack)
        ringBox.set(centreX - radius, centreY - radius, centreX + radius, centreY + radius)
        canvas.drawArc(ringBox, -90f, 360f * remaining, false, ringFill)

        if (animationsOn) drawBubbles(canvas, centreX, centreY, radius)

        val entrance = if (animationsOn) (elapsed / ENTRANCE_MILLIS.toFloat()).coerceIn(0f, 1f) else 1f
        val breath = if (animationsOn && elapsed > ENTRANCE_MILLIS) {
            val phase = ((elapsed - ENTRANCE_MILLIS) % BREATH_MILLIS) / BREATH_MILLIS.toFloat()
            SMALL + (LARGE - SMALL) * (0.5f - 0.5f * cos(phase * 2f * PI.toFloat()))
        } else {
            1f
        }

        val size = radius * GRET_SHARE
        canvas.save()
        // Swims in from the left with a small overshoot, then holds its place.
        canvas.translate(centreX - width * (1f - easeOutBack(entrance)), centreY)
        canvas.scale(breath, breath)
        val left = (-size / 2f).toInt()
        // The drawing sits low on its canvas: centre Gret's body, not the canvas.
        val top = (-size * BODY_CENTRE_Y / CANVAS).toInt()
        gret.setBounds(left, top, left + size.toInt(), top + size.toInt())
        gret.draw(canvas)
        canvas.restore()
    }

    private fun drawBubbles(canvas: Canvas, centreX: Float, centreY: Float, radius: Float) {
        for (i in 0 until BUBBLES) {
            val progress = (elapsed / BUBBLE_MILLIS + i / BUBBLES.toFloat()) % 1f
            bubblePaint.alpha = ((1f - progress) * 200).toInt()
            canvas.drawCircle(
                centreX + radius * (-0.5f + 0.33f * i) + sin(progress * 8f + i) * 4f * density,
                centreY + radius * 0.75f - progress * radius * 1.4f,
                (3f + (i % 2) * 2f) * density,
                bubblePaint,
            )
        }
    }

    private fun easeOutBack(t: Float): Float {
        val overshoot = 1.4f
        val x = t - 1f
        return 1f + (overshoot + 1f) * x * x * x + overshoot * x * x
    }

    companion object {
        private const val ENTRANCE_MILLIS = 900L
        private const val BREATH_MILLIS = 8_000L
        private const val BUBBLE_MILLIS = 4_000f
        private const val BUBBLES = 4
        private const val SMALL = 0.92f
        private const val LARGE = 1.1f
        private const val RING_WIDTH_DP = 8f
        private const val GRET_SHARE = 1.4f

        /** Side of gret_away's square canvas, and the height of the body's middle on it. */
        private const val CANVAS = 130f
        private const val BODY_CENTRE_Y = 72f
    }
}
