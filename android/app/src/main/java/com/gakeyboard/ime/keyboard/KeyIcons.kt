package com.gakeyboard.ime.keyboard

import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF

/** Hand-drawn key glyphs, so the keyboard does not depend on emoji fonts. */
object KeyIcons {

    fun draw(
        canvas: Canvas,
        icon: KeyIcon,
        centerX: Float,
        centerY: Float,
        size: Float,
        paint: Paint
    ) {
        paint.style = Paint.Style.STROKE
        paint.strokeCap = Paint.Cap.ROUND
        paint.strokeJoin = Paint.Join.ROUND
        paint.strokeWidth = size * 0.105f

        when (icon) {
            KeyIcon.SHIFT -> drawShift(canvas, centerX, centerY, size, paint)
            KeyIcon.DELETE -> drawDelete(canvas, centerX, centerY, size, paint)
            KeyIcon.GLOBE -> drawGlobe(canvas, centerX, centerY, size, paint)
            KeyIcon.MIC -> drawMic(canvas, centerX, centerY, size, paint)
            KeyIcon.NONE -> Unit
        }
    }

    fun drawShiftIndicator(
        canvas: Canvas,
        centerX: Float,
        centerY: Float,
        size: Float,
        paint: Paint
    ) {
        paint.style = Paint.Style.STROKE
        paint.strokeCap = Paint.Cap.ROUND
        paint.strokeJoin = Paint.Join.ROUND
        paint.strokeWidth = size * 0.09f
        drawShift(canvas, centerX, centerY, size, paint, drawLockBar = true)
    }

    private fun drawShift(
        canvas: Canvas,
        cx: Float,
        cy: Float,
        size: Float,
        paint: Paint,
        drawLockBar: Boolean = false
    ) {
        val halfWidth = size * 0.30f
        val top = cy - size * 0.32f
        val shoulder = cy + size * 0.02f
        val bottom = cy + size * 0.28f
        val stem = size * 0.10f

        val path = Path().apply {
            moveTo(cx, top)
            lineTo(cx + halfWidth, shoulder)
            lineTo(cx + stem, shoulder)
            lineTo(cx + stem, bottom)
            lineTo(cx - stem, bottom)
            lineTo(cx - stem, shoulder)
            lineTo(cx - halfWidth, shoulder)
            close()
        }
        canvas.drawPath(path, paint)

        if (drawLockBar) {
            canvas.drawLine(
                cx - size * 0.24f,
                cy + size * 0.42f,
                cx + size * 0.24f,
                cy + size * 0.42f,
                paint
            )
        }
    }

    private fun drawDelete(
        canvas: Canvas,
        cx: Float,
        cy: Float,
        size: Float,
        paint: Paint
    ) {
        val width = size * 0.78f
        val height = size * 0.62f
        val rect = RectF(cx - width / 2f, cy - height / 2f, cx + width / 2f, cy + height / 2f)
        canvas.drawRoundRect(rect, size * 0.11f, size * 0.11f, paint)

        val inset = size * 0.18f
        canvas.drawLine(cx - inset, cy - inset, cx + inset, cy + inset, paint)
        canvas.drawLine(cx + inset, cy - inset, cx - inset, cy + inset, paint)
    }

    private fun drawGlobe(
        canvas: Canvas,
        cx: Float,
        cy: Float,
        size: Float,
        paint: Paint
    ) {
        val radius = size * 0.35f
        canvas.drawCircle(cx, cy, radius, paint)

        val oval = RectF(cx - radius * 0.46f, cy - radius, cx + radius * 0.46f, cy + radius)
        canvas.drawOval(oval, paint)
        canvas.drawLine(cx - radius, cy, cx + radius, cy, paint)
        canvas.drawLine(
            cx - radius * 0.82f,
            cy - radius * 0.48f,
            cx + radius * 0.82f,
            cy - radius * 0.48f,
            paint
        )
        canvas.drawLine(
            cx - radius * 0.82f,
            cy + radius * 0.48f,
            cx + radius * 0.82f,
            cy + radius * 0.48f,
            paint
        )
    }

    private fun drawMic(
        canvas: Canvas,
        cx: Float,
        cy: Float,
        size: Float,
        paint: Paint
    ) {
        val capsuleWidth = size * 0.28f
        val capsuleHeight = size * 0.44f
        val capsuleTop = cy - size * 0.40f
        val capsule = RectF(
            cx - capsuleWidth / 2f,
            capsuleTop,
            cx + capsuleWidth / 2f,
            capsuleTop + capsuleHeight
        )
        canvas.drawRoundRect(
            capsule,
            capsuleWidth / 2f,
            capsuleWidth / 2f,
            paint
        )

        val arc = RectF(
            cx - size * 0.40f,
            cy - size * 0.12f,
            cx + size * 0.40f,
            cy + size * 0.34f
        )
        canvas.drawArc(arc, 0f, 180f, false, paint)
        canvas.drawLine(cx, cy + size * 0.34f, cx, cy + size * 0.46f, paint)
        canvas.drawLine(
            cx - size * 0.15f,
            cy + size * 0.46f,
            cx + size * 0.15f,
            cy + size * 0.46f,
            paint
        )
    }
}
