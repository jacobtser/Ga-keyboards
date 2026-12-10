package com.gakeyboard.ime.keyboard

import android.annotation.SuppressLint
import android.content.Context
import android.content.res.Configuration
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.AttributeSet
import android.util.TypedValue
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import androidx.core.view.ViewCompat
import com.gakeyboard.ime.KeyboardPreferences
import com.gakeyboard.ime.R
import com.gakeyboard.ime.accessibility.KeyboardAccessibilityHelper
import kotlin.math.max
import kotlin.math.roundToInt

@SuppressLint("ClickableViewAccessibility")
class KeyboardView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null
) : View(context, attrs) {

    interface Listener {
        fun onTextCommitted(text: String)
        fun onDelete()
        fun onSpace()
        fun onReturn()
        fun onGlobe()
        fun onGlobeLongPress()
        fun onMic()
    }

    internal data class AccessibilityKey(
        val id: Int,
        val label: String,
        val bounds: RectF,
        val variants: List<String>
    )

    private enum class ShiftMode { OFF, ONESHOT, LOCKED }

    private data class Cell(
        val id: Int,
        val key: Key,
        val cell: RectF,
        val rect: RectF
    )

    private data class Preview(val text: String, val keyRect: RectF)

    private data class PopupCell(val text: String, val rect: RectF)

    private class AccentPopup(
        val sourceId: Int,
        val sourceRect: RectF,
        val variants: List<String>,
        val cells: List<PopupCell>,
        var selected: Int = -1
    )

    var listener: Listener? = null

    var palette: KeyboardPalette = KeyboardThemes.resolve(
        context,
        KeyboardPreferences.THEME_SYSTEM
    )
        private set

    private val density = resources.displayMetrics.density
    private val handler = Handler(Looper.getMainLooper())
    private val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
    private val a11yHelper = KeyboardAccessibilityHelper(this)

    private val keyboardTypeface: Typeface = runCatching {
        Typeface.createFromAsset(context.assets, "fonts/NotoSans-Regular.ttf")
    }.getOrDefault(Typeface.SANS_SERIF)

    private val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val textPaint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG)
    private val iconPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val accentHintPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val shadowRect = RectF()
    private val hintRect = RectF()
    private val cardRect = RectF()

    private var soundEnabled = true
    private var vibrationEnabled = true

    private var pagesRows: List<KeyRow> = KeyboardLayouts.rows(KeyboardPage.LETTERS)
    private var page: KeyboardPage = KeyboardPage.LETTERS
    private var cells: List<Cell> = emptyList()
    private var geometryWidth = 0

    private var shiftMode = ShiftMode.OFF
    private var userShift = false
    private var autoShift = false
    private var lastShiftTapAt = 0L
    private var actionLabel = "return"

    private var activeCell: Cell? = null
    private var pressedCellId: Int? = null
    private var preview: Preview? = null
    private var accentPopup: AccentPopup? = null
    private var isTouchActive = false
    private var activePointerId = MotionEvent.INVALID_POINTER_ID
    private var touchCancelled = false
    private var longPressFired = false

    private val sidePadding = dp(5f)
    private val topPadding = dp(6f)
    private val bottomPadding = dp(8f)
    private val keyGap = dp(6f)
    private val keyCornerRadius = dp(9f)
    private val keyShadowOffset = dp(1.25f)
    private val popupCornerRadius = dp(14f)
    private val popupPadding = dp(5f)

    private val rowHeight: Float
        get() = when {
            resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE -> dp(42f)
            resources.configuration.smallestScreenWidthDp >= 600 -> dp(56f)
            else -> dp(50f)
        }

    private val keyIconSize: Float
        get() = dp(19f)

    private val deleteRepeatRunnable = object : Runnable {
        override fun run() {
            listener?.onDelete()
            handler.postDelayed(this, DELETE_REPEAT_INTERVAL)
        }
    }

    private val longPressRunnable = Runnable {
        if (!isTouchActive || touchCancelled) return@Runnable
        val cell = activeCell ?: return@Runnable
        val key = cell.key

        when {
            key.action == KeyAction.CHARACTER &&
                key.character != null &&
                GaCharacters.hasPopup(key.character) -> {
                showAccentPopup(cell)
                longPressFired = true
            }

            key.action == KeyAction.SHIFT -> {
                shiftMode = ShiftMode.LOCKED
                userShift = true
                lastShiftTapAt = 0L
                longPressFired = true
                playLongPressFeedback()
                notifyShiftChanged()
            }

            key.action == KeyAction.GLOBE -> {
                longPressFired = true
                playLongPressFeedback()
                listener?.onGlobeLongPress()
            }
        }
    }

    init {
        ViewCompat.setAccessibilityDelegate(this, a11yHelper)
        isClickable = true
        isFocusable = true
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_YES
        textPaint.typeface = keyboardTypeface
        textPaint.textAlign = Paint.Align.CENTER
    }

    fun applyPalette(palette: KeyboardPalette) {
        this.palette = palette
        invalidate()
    }

    fun setSoundEnabled(enabled: Boolean) {
        soundEnabled = enabled
    }

    fun setVibrationEnabled(enabled: Boolean) {
        vibrationEnabled = enabled
    }

    fun setReturnLabel(label: String) {
        if (actionLabel == label) return
        actionLabel = label
        invalidate()
        a11yHelper.invalidateRoot()
    }

    fun beginInput(startPage: KeyboardPage = KeyboardPage.LETTERS) {
        handler.removeCallbacks(longPressRunnable)
        handler.removeCallbacks(deleteRepeatRunnable)
        page = startPage
        pagesRows = KeyboardLayouts.rows(page)
        shiftMode = ShiftMode.OFF
        userShift = false
        autoShift = false
        lastShiftTapAt = 0L
        isTouchActive = false
        clearInteraction()
        if (width > 0) computeGeometry(width)
        invalidate()
        a11yHelper.invalidateRoot()
    }

    /**
     * Called by the IME after the editor reports its caps mode. A manual tap
     * on shift always wins until the next character is committed.
     */
    fun setAutoShift(caps: Boolean) {
        autoShift = caps
        if (userShift) return

        val newMode = when {
            caps -> ShiftMode.ONESHOT
            shiftMode == ShiftMode.ONESHOT -> ShiftMode.OFF
            else -> shiftMode
        }
        if (newMode != shiftMode) {
            shiftMode = newMode
            notifyShiftChanged()
        }
    }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        val width = if (MeasureSpec.getMode(widthMeasureSpec) == MeasureSpec.UNSPECIFIED) {
            resources.displayMetrics.widthPixels
        } else {
            MeasureSpec.getSize(widthMeasureSpec)
        }
        val height = topPadding +
            pagesRows.size * rowHeight +
            max(0, pagesRows.size - 1) * keyGap +
            bottomPadding
        setMeasuredDimension(width, height.roundToInt())
    }

    override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) {
        super.onSizeChanged(w, h, oldw, oldh)
        if (w > 0) {
            computeGeometry(w)
            a11yHelper.invalidateRoot()
        }
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        requestLayout()
        invalidate()
    }

    override fun onDetachedFromWindow() {
        handler.removeCallbacksAndMessages(null)
        super.onDetachedFromWindow()
    }

    override fun dispatchHoverEvent(event: MotionEvent): Boolean {
        return a11yHelper.dispatchHoverEvent(event) || super.dispatchHoverEvent(event)
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        if (width <= 0) return
        if (geometryWidth != width || cells.isEmpty()) {
            computeGeometry(width)
        }

        canvas.drawColor(palette.background)
        cells.forEach { drawKey(canvas, it) }
        drawAccentPopup(canvas)
        drawPreview(canvas)
    }

    private fun computeGeometry(width: Int) {
        val contentWidth = (width - sidePadding * 2f).coerceAtLeast(1f)
        val rowH = rowHeight
        val computed = ArrayList<Cell>(40)
        var y = topPadding

        pagesRows.forEachIndexed { rowIndex, row ->
            var totalWeight = row.inset * 2f
            row.keys.forEach { totalWeight += it.weight }
            val unit = contentWidth / totalWeight
            var x = sidePadding + row.inset * unit

            row.keys.forEachIndexed { keyIndex, key ->
                val cellWidth = key.weight * unit
                val rect = RectF(x + keyGap / 2f, y, x + cellWidth - keyGap / 2f, y + rowH)
                // The touch target covers the gaps around the key (and the
                // keyboard edges for outer keys) so no tap lands on dead space.
                val cell = RectF(
                    if (keyIndex == 0) 0f else x,
                    if (rowIndex == 0) 0f else y - keyGap / 2f,
                    if (keyIndex == row.keys.lastIndex) width.toFloat() else x + cellWidth,
                    if (rowIndex == pagesRows.lastIndex) Float.MAX_VALUE else y + rowH + keyGap / 2f
                )
                computed.add(Cell(rowIndex * 100 + keyIndex, key, cell, rect))
                x += cellWidth
            }
            y += rowH + keyGap
        }

        cells = computed
        geometryWidth = width
    }

    private fun drawKey(canvas: Canvas, cell: Cell) {
        val key = cell.key
        val isSource = accentPopup?.sourceId == cell.id
        val isPressed = pressedCellId == cell.id
        val isSpecial = key.action != KeyAction.CHARACTER
        val shiftActive = isShiftActive()

        val isReturn = key.action == KeyAction.RETURN
        val onAccentFill = isSource || isReturn || (key.action == KeyAction.SHIFT && shiftActive)

        val background = when {
            isSource -> palette.accent
            isReturn -> if (isPressed) palette.accentSelected else palette.accent
            isPressed -> if (isSpecial) palette.specialKeyPressed else palette.keyPressed
            key.action == KeyAction.SHIFT && shiftActive -> palette.accent
            isSpecial -> palette.specialKeyBackground
            else -> palette.keyBackground
        }

        // A hairline shadow under each key gives the board some depth; it is
        // dropped while pressed so the key reads as pushed in.
        if (!isPressed) {
            fillPaint.color = palette.keyShadow
            shadowRect.set(cell.rect)
            shadowRect.offset(0f, keyShadowOffset)
            canvas.drawRoundRect(shadowRect, keyCornerRadius, keyCornerRadius, fillPaint)
        }

        fillPaint.color = background
        canvas.drawRoundRect(cell.rect, keyCornerRadius, keyCornerRadius, fillPaint)

        val primaryText = if (onAccentFill) palette.onAccent else palette.keyText
        val secondaryText = if (onAccentFill) palette.onAccent else palette.secondaryText

        when (key.action) {
            KeyAction.CHARACTER -> {
                drawFittedText(
                    canvas = canvas,
                    text = displayCharacter(key),
                    centerX = cell.rect.centerX(),
                    centerY = cell.rect.centerY(),
                    maxWidth = cell.rect.width() - dp(10f),
                    maxSize = sp(23f),
                    color = primaryText
                )

                if (key.character != null && GaCharacters.hasPopup(key.character) &&
                    !GaCharacters.isVowel(key.character)
                ) {
                    // Small dot: hold for Ga digraphs or a Latin fallback.
                    accentHintPaint.color = if (isSource) {
                        withAlpha(palette.onAccent, 150)
                    } else {
                        withAlpha(palette.secondaryText, 120)
                    }
                    canvas.drawCircle(
                        cell.rect.right - dp(6.5f),
                        cell.rect.top + dp(6.5f),
                        dp(1.75f),
                        accentHintPaint
                    )
                }

                if (key.character != null && GaCharacters.isVowel(key.character)) {
                    // Gold marker: this vowel has an intonation strip.
                    accentHintPaint.color = if (isSource) {
                        withAlpha(palette.onAccent, 150)
                    } else {
                        palette.accentHint
                    }
                    val barHalf = dp(5f)
                    val barTop = cell.rect.bottom - dp(6.5f)
                    hintRect.set(
                        cell.rect.centerX() - barHalf,
                        barTop,
                        cell.rect.centerX() + barHalf,
                        barTop + dp(2.5f)
                    )
                    canvas.drawRoundRect(hintRect, dp(1.25f), dp(1.25f), accentHintPaint)
                }
            }

            KeyAction.SPACE -> drawFittedText(
                canvas, "space", cell.rect.centerX(), cell.rect.centerY(),
                cell.rect.width() - dp(8f), sp(13f), secondaryText
            )

            KeyAction.RETURN -> drawFittedText(
                canvas, actionLabel, cell.rect.centerX(), cell.rect.centerY(),
                cell.rect.width() - dp(8f), sp(14f), primaryText
            )

            KeyAction.TO_SYMBOLS,
            KeyAction.TO_MORE_SYMBOLS,
            KeyAction.TO_LETTERS -> drawFittedText(
                canvas, key.label.orEmpty(), cell.rect.centerX(), cell.rect.centerY(),
                cell.rect.width() - dp(6f), sp(13f), secondaryText
            )

            KeyAction.SHIFT -> {
                iconPaint.color = primaryText
                if (shiftMode == ShiftMode.LOCKED) {
                    KeyIcons.drawShiftIndicator(
                        canvas, cell.rect.centerX(), cell.rect.centerY(), keyIconSize, iconPaint
                    )
                } else {
                    KeyIcons.draw(
                        canvas, KeyIcon.SHIFT, cell.rect.centerX(), cell.rect.centerY(),
                        keyIconSize, iconPaint
                    )
                }
            }

            KeyAction.DELETE -> {
                iconPaint.color = palette.keyText
                KeyIcons.draw(
                    canvas, KeyIcon.DELETE, cell.rect.centerX(), cell.rect.centerY(),
                    keyIconSize, iconPaint
                )
            }

            KeyAction.GLOBE -> {
                iconPaint.color = palette.keyText
                KeyIcons.draw(
                    canvas, KeyIcon.GLOBE, cell.rect.centerX(), cell.rect.centerY(),
                    keyIconSize, iconPaint
                )
            }

            KeyAction.MIC -> {
                iconPaint.color = palette.keyText
                KeyIcons.draw(
                    canvas, KeyIcon.MIC, cell.rect.centerX(), cell.rect.centerY(),
                    keyIconSize, iconPaint
                )
            }
        }
    }

    private fun drawPreview(canvas: Canvas) {
        if (accentPopup != null) return
        val currentPreview = preview ?: return
        val keyRect = currentPreview.keyRect

        textPaint.typeface = keyboardTypeface
        textPaint.textAlign = Paint.Align.CENTER
        textPaint.textSize = sp(28f)
        val textWidth = textPaint.measureText(currentPreview.text)
        val bubbleWidth = max(keyRect.width() + dp(10f), textWidth + dp(24f))
        val bubbleHeight = rowHeight + dp(12f)

        var left = keyRect.centerX() - bubbleWidth / 2f
        left = left.coerceIn(dp(2f), width - bubbleWidth - dp(2f))
        var top = keyRect.top - bubbleHeight - dp(4f)
        if (top < dp(2f)) {
            top = keyRect.bottom + dp(4f)
        }
        if (top + bubbleHeight > height - dp(2f)) {
            top = height - bubbleHeight - dp(2f)
        }
        val bubble = RectF(left, top, left + bubbleWidth, top + bubbleHeight)
        drawCard(canvas, bubble, dp(12f))

        drawFittedText(
            canvas = canvas,
            text = currentPreview.text,
            centerX = bubble.centerX(),
            centerY = bubble.centerY(),
            maxWidth = bubble.width() - dp(12f),
            maxSize = sp(28f),
            color = palette.previewText
        )
    }

    private fun drawAccentPopup(canvas: Canvas) {
        val popup = accentPopup ?: return
        val first = popup.cells.firstOrNull() ?: return
        val last = popup.cells.last()

        // One raised card holds the whole strip; the selected form is filled
        // with the accent colour.
        cardRect.set(
            first.rect.left - popupPadding,
            first.rect.top - popupPadding,
            last.rect.right + popupPadding,
            last.rect.bottom + popupPadding
        )
        drawCard(canvas, cardRect, popupCornerRadius)

        popup.cells.forEachIndexed { index, popupCell ->
            val selected = popup.selected == index
            if (selected) {
                fillPaint.color = palette.accent
                canvas.drawRoundRect(
                    popupCell.rect,
                    keyCornerRadius,
                    keyCornerRadius,
                    fillPaint
                )
            }

            drawFittedText(
                canvas = canvas,
                text = popupCell.text,
                centerX = popupCell.rect.centerX(),
                centerY = popupCell.rect.centerY(),
                maxWidth = popupCell.rect.width() - dp(8f),
                maxSize = sp(21f),
                color = if (selected) palette.onAccent else palette.previewText
            )
        }
    }

    /** Raised surface used by the key preview and the accent strip. */
    private fun drawCard(canvas: Canvas, rect: RectF, radius: Float) {
        fillPaint.color = palette.keyShadow
        shadowRect.set(rect)
        shadowRect.offset(0f, dp(2f))
        canvas.drawRoundRect(shadowRect, radius, radius, fillPaint)

        fillPaint.color = palette.previewBackground
        canvas.drawRoundRect(rect, radius, radius, fillPaint)

        iconPaint.color = palette.previewBorder
        iconPaint.style = Paint.Style.STROKE
        iconPaint.strokeWidth = dp(1f)
        canvas.drawRoundRect(rect, radius, radius, iconPaint)
    }

    private fun drawFittedText(
        canvas: Canvas,
        text: String,
        centerX: Float,
        centerY: Float,
        maxWidth: Float,
        maxSize: Float,
        color: Int
    ) {
        if (text.isEmpty()) return
        textPaint.typeface = keyboardTypeface
        textPaint.textAlign = Paint.Align.CENTER
        textPaint.color = color
        textPaint.textSize = maxSize

        val available = maxWidth.coerceAtLeast(dp(8f))
        var size = maxSize
        while (size > dp(9f) && textPaint.measureText(text) > available) {
            size -= dp(0.5f)
            textPaint.textSize = size
        }

        val metrics = textPaint.fontMetrics
        val baseline = centerY - (metrics.ascent + metrics.descent) / 2f
        canvas.drawText(text, centerX, baseline, textPaint)
    }

    private fun displayCharacter(key: Key): String {
        val character = key.character ?: return ""
        return if (isShiftActive()) GaCharacters.uppercase(character) else character
    }

    private fun isCapsLocked(): Boolean {
        return page == KeyboardPage.LETTERS && shiftMode == ShiftMode.LOCKED
    }

    private fun isShiftActive(): Boolean {
        return page == KeyboardPage.LETTERS && shiftMode != ShiftMode.OFF
    }

    private fun findCell(x: Float, y: Float): Cell? {
        return cells.firstOrNull { it.cell.contains(x, y) }
    }

    private fun neighborhood(cell: Cell): Float {
        return max(cell.rect.width(), cell.rect.height())
    }

    private fun showAccentPopup(cell: Cell) {
        if (page != KeyboardPage.LETTERS) return
        val character = cell.key.character ?: return
        if (!GaCharacters.hasPopup(character)) return

        val variants = GaCharacters.popupVariants(character, isShiftActive(), isCapsLocked())
        if (variants.size <= 1) return

        val gap = dp(4f)
        val maxWidth = width - (sidePadding + popupPadding) * 2f
        var fontSize = sp(21f)
        textPaint.typeface = keyboardTypeface
        textPaint.textSize = fontSize

        var cellWidth = max(rowHeight * 0.92f, variants.maxOf { textPaint.measureText(it) } + dp(18f))
        var totalWidth = cellWidth * variants.size + gap * (variants.size - 1)

        while (totalWidth > maxWidth && fontSize > sp(13f)) {
            fontSize -= sp(0.75f)
            textPaint.textSize = fontSize
            cellWidth = max(
                rowHeight * 0.78f,
                variants.maxOf { textPaint.measureText(it) } + dp(12f)
            )
            totalWidth = cellWidth * variants.size + gap * (variants.size - 1)
        }

        if (totalWidth > maxWidth) {
            cellWidth = (maxWidth - gap * (variants.size - 1)) / variants.size
            cellWidth = cellWidth.coerceAtLeast(dp(24f))
            totalWidth = cellWidth * variants.size + gap * (variants.size - 1)
        }

        val above = cell.rect.top - rowHeight - keyGap
        val below = above < dp(1f)
        var top = if (below) cell.rect.bottom + keyGap else above
        top = top.coerceIn(popupPadding, max(popupPadding, height - rowHeight - popupPadding))

        val edge = sidePadding + popupPadding
        val maxLeft = max(edge, width - edge - totalWidth)
        val left = (cell.rect.centerX() - totalWidth / 2f).coerceIn(edge, maxLeft)

        val popupCells = variants.mapIndexed { index, variant ->
            val cellLeft = left + index * (cellWidth + gap)
            PopupCell(
                text = variant,
                rect = RectF(cellLeft, top, cellLeft + cellWidth, top + rowHeight)
            )
        }

        accentPopup = AccentPopup(
            sourceId = cell.id,
            sourceRect = RectF(cell.rect),
            variants = variants,
            cells = popupCells
        )
        preview = null
        pressedCellId = cell.id
        playLongPressFeedback()
        invalidate()
    }

    private fun updatePopupSelection(x: Float, y: Float) {
        val popup = accentPopup ?: return
        val selection = popup.cells.indexOfFirst { it.rect.contains(x, y) }
        if (popup.selected != selection) {
            popup.selected = selection
            invalidate()
        }
    }

    private fun scheduleLongPress(cell: Cell) {
        val delay = when {
            cell.key.action == KeyAction.CHARACTER &&
                cell.key.character != null &&
                GaCharacters.hasPopup(cell.key.character) -> LONG_PRESS_VOWEL_MS

            cell.key.action == KeyAction.SHIFT ||
                cell.key.action == KeyAction.GLOBE -> LONG_PRESS_OTHER_MS

            else -> return
        }
        handler.removeCallbacks(longPressRunnable)
        handler.postDelayed(longPressRunnable, delay)
    }

    /**
     * One key is tracked at a time. When a second finger lands while a key is
     * still held (fast two-thumb typing), the held key is committed first and
     * the new finger becomes the tracked one, so no letter is dropped.
     */
    override fun onTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> return startTouch(event, 0)

            MotionEvent.ACTION_POINTER_DOWN -> {
                if (accentPopup != null) return true
                if (isTouchActive) commitHeldKeyForNewTouch()
                startTouch(event, event.actionIndex)
                return true
            }

            MotionEvent.ACTION_MOVE -> {
                if (!isTouchActive) return true
                val index = event.findPointerIndex(activePointerId)
                if (index < 0) return true
                moveTouch(event.getX(index), event.getY(index))
                return true
            }

            MotionEvent.ACTION_UP,
            MotionEvent.ACTION_POINTER_UP -> {
                val index = event.actionIndex
                if (!isTouchActive || event.getPointerId(index) != activePointerId) return true
                endTouch(event.getX(index), event.getY(index))
                return true
            }

            MotionEvent.ACTION_CANCEL -> {
                stopTouchTimers()
                clearInteraction()
                invalidate()
                return true
            }
        }

        return super.onTouchEvent(event)
    }

    private fun startTouch(event: MotionEvent, pointerIndex: Int): Boolean {
        val cell = findCell(event.getX(pointerIndex), event.getY(pointerIndex)) ?: return false
        parent?.requestDisallowInterceptTouchEvent(true)
        activePointerId = event.getPointerId(pointerIndex)
        isTouchActive = true
        touchCancelled = false
        longPressFired = false
        activeCell = cell
        pressedCellId = cell.id
        preview = if (cell.key.action == KeyAction.CHARACTER) {
            Preview(displayCharacter(cell.key), RectF(cell.rect))
        } else {
            null
        }

        if (cell.key.action == KeyAction.DELETE) {
            listener?.onDelete()
            handler.postDelayed(deleteRepeatRunnable, DELETE_REPEAT_DELAY)
        } else {
            scheduleLongPress(cell)
        }

        playKeyFeedback()
        invalidate()
        return true
    }

    private fun moveTouch(x: Float, y: Float) {
        if (accentPopup != null) {
            updatePopupSelection(x, y)
            return
        }

        val cell = activeCell ?: return
        if (!touchCancelled && !cell.cell.contains(x, y)) {
            stopTouchTimers()
            touchCancelled = true
            pressedCellId = null
            preview = null
            invalidate()
        }
    }

    private fun endTouch(x: Float, y: Float) {
        stopTouchTimers()

        val popup = accentPopup
        if (popup != null) {
            when {
                popup.selected >= 0 -> commitCharacter(popup.variants[popup.selected])
                activeCell?.cell?.contains(x, y) == true -> commitCharacter(popup.variants.first())
            }
            clearInteraction()
            invalidate()
            return
        }

        val cell = activeCell
        if (cell != null && !touchCancelled && !longPressFired && cell.cell.contains(x, y)) {
            performTap(cell)
        }

        clearInteraction()
        invalidate()
    }

    /** Finishes the held key as a tap because another finger has started typing. */
    private fun commitHeldKeyForNewTouch() {
        stopTouchTimers()
        val cell = activeCell
        val shouldTap = cell != null && !touchCancelled && !longPressFired
        clearInteraction()
        if (shouldTap && cell != null) {
            performTap(cell)
        }
    }

    private fun stopTouchTimers() {
        handler.removeCallbacks(longPressRunnable)
        handler.removeCallbacks(deleteRepeatRunnable)
    }

    private fun performTap(cell: Cell) {
        when (cell.key.action) {
            KeyAction.CHARACTER -> commitCharacter(displayCharacter(cell.key))
            KeyAction.SHIFT -> toggleShift()
            KeyAction.DELETE -> Unit // Deleted on touch down so holding repeats predictably.
            KeyAction.SPACE -> {
                consumeOneShotShift()
                listener?.onSpace()
            }
            KeyAction.RETURN -> {
                consumeOneShotShift()
                listener?.onReturn()
            }
            KeyAction.GLOBE -> listener?.onGlobe()
            KeyAction.MIC -> listener?.onMic()
            KeyAction.TO_SYMBOLS -> setPage(KeyboardPage.SYMBOLS)
            KeyAction.TO_MORE_SYMBOLS -> setPage(KeyboardPage.MORE_SYMBOLS)
            KeyAction.TO_LETTERS -> setPage(KeyboardPage.LETTERS)
        }
    }

    private fun commitCharacter(text: String) {
        if (shiftMode != ShiftMode.LOCKED) {
            shiftMode = ShiftMode.OFF
            userShift = false
        }
        autoShift = false
        listener?.onTextCommitted(text)
        notifyShiftChanged()
    }

    private fun consumeOneShotShift() {
        if (shiftMode != ShiftMode.ONESHOT) return
        shiftMode = ShiftMode.OFF
        userShift = false
        autoShift = false
        notifyShiftChanged()
    }

    private fun toggleShift() {
        if (page != KeyboardPage.LETTERS) return
        val now = SystemClock.uptimeMillis()

        when {
            shiftMode == ShiftMode.LOCKED -> {
                shiftMode = ShiftMode.OFF
                userShift = false
            }
            shiftMode == ShiftMode.ONESHOT && now - lastShiftTapAt <= SHIFT_DOUBLE_TAP_MS -> {
                shiftMode = ShiftMode.LOCKED
                userShift = true
            }
            shiftMode == ShiftMode.ONESHOT -> {
                shiftMode = ShiftMode.OFF
                userShift = false
            }
            else -> {
                shiftMode = ShiftMode.ONESHOT
                userShift = true
            }
        }

        lastShiftTapAt = now
        notifyShiftChanged()
    }

    private fun notifyShiftChanged() {
        invalidate()
        a11yHelper.invalidateRoot()
    }

    private fun setPage(newPage: KeyboardPage) {
        if (newPage == page) return
        page = newPage
        pagesRows = KeyboardLayouts.rows(page)
        accelPopupClear()
        if (newPage == KeyboardPage.LETTERS) {
            shiftMode = if (autoShift) ShiftMode.ONESHOT else ShiftMode.OFF
        } else {
            shiftMode = ShiftMode.OFF
        }
        userShift = false
        lastShiftTapAt = 0L
        if (width > 0) computeGeometry(width)
        invalidate()
        a11yHelper.invalidateRoot()
    }

    private fun accelPopupClear() {
        accentPopup = null
        preview = null
        pressedCellId = null
    }

    private fun clearInteraction() {
        activeCell = null
        pressedCellId = null
        preview = null
        accentPopup = null
        isTouchActive = false
        activePointerId = MotionEvent.INVALID_POINTER_ID
        touchCancelled = false
        longPressFired = false
    }

    private fun playKeyFeedback() {
        if (vibrationEnabled) {
            performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP)
        }
        if (soundEnabled) {
            audioManager?.playSoundEffect(AudioManager.FX_KEYPRESS_STANDARD)
        }
    }

    private fun playLongPressFeedback() {
        if (vibrationEnabled) {
            performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
        }
    }

    internal fun accessibilityKeys(): List<AccessibilityKey> {
        return cells.map { accessibilityKeyFor(it) }
    }

    internal fun accessibilityKeyAt(x: Float, y: Float): AccessibilityKey? {
        return findCell(x, y)?.let { accessibilityKeyFor(it) }
    }

    internal fun accessibilityKeyById(id: Int): AccessibilityKey? {
        return cells.firstOrNull { it.id == id }?.let { accessibilityKeyFor(it) }
    }

    internal fun performAccessibilityClick(id: Int): Boolean {
        val cell = cells.firstOrNull { it.id == id } ?: return false
        when (cell.key.action) {
            KeyAction.CHARACTER -> commitCharacter(displayCharacter(cell.key))
            KeyAction.SHIFT -> toggleShift()
            KeyAction.DELETE -> listener?.onDelete()
            KeyAction.SPACE -> {
                consumeOneShotShift()
                listener?.onSpace()
            }
            KeyAction.RETURN -> {
                consumeOneShotShift()
                listener?.onReturn()
            }
            KeyAction.GLOBE -> listener?.onGlobe()
            KeyAction.MIC -> listener?.onMic()
            KeyAction.TO_SYMBOLS -> setPage(KeyboardPage.SYMBOLS)
            KeyAction.TO_MORE_SYMBOLS -> setPage(KeyboardPage.MORE_SYMBOLS)
            KeyAction.TO_LETTERS -> setPage(KeyboardPage.LETTERS)
        }
        return true
    }

    internal fun performAccessibilityVariant(id: Int, variantIndex: Int): Boolean {
        val cell = cells.firstOrNull { it.id == id } ?: return false
        val variants = accessibilityVariants(cell)
        if (variantIndex !in variants.indices) return false
        commitCharacter(variants[variantIndex])
        return true
    }

    private fun accessibilityKeyFor(cell: Cell): AccessibilityKey {
        return AccessibilityKey(
            id = cell.id,
            label = accessibilityLabel(cell),
            bounds = RectF(cell.rect),
            variants = accessibilityVariants(cell)
        )
    }

    private fun accessibilityVariants(cell: Cell): List<String> {
        val character = cell.key.character ?: return emptyList()
        if (cell.key.action != KeyAction.CHARACTER) return emptyList()
        if (!GaCharacters.hasPopup(character)) return emptyList()
        return GaCharacters.popupVariants(character, isShiftActive(), isCapsLocked())
    }

    private fun accessibilityLabel(cell: Cell): String {
        val key = cell.key
        return when (key.action) {
            KeyAction.CHARACTER -> displayCharacter(key)
            KeyAction.SHIFT -> when (shiftMode) {
                ShiftMode.LOCKED -> context.getString(R.string.cd_caps_lock)
                ShiftMode.ONESHOT -> context.getString(R.string.cd_shift_on)
                ShiftMode.OFF -> context.getString(R.string.cd_shift)
            }
            KeyAction.DELETE -> context.getString(R.string.cd_delete)
            KeyAction.SPACE -> context.getString(R.string.cd_space)
            KeyAction.RETURN -> if (actionLabel == "return") {
                context.getString(R.string.cd_return)
            } else {
                "${context.getString(R.string.cd_return)} ($actionLabel)"
            }
            KeyAction.GLOBE -> context.getString(R.string.cd_globe)
            KeyAction.MIC -> context.getString(R.string.cd_mic)
            KeyAction.TO_SYMBOLS -> context.getString(R.string.cd_numbers)
            KeyAction.TO_MORE_SYMBOLS -> context.getString(R.string.cd_more_symbols)
            KeyAction.TO_LETTERS -> context.getString(R.string.cd_letters)
        }
    }

    private fun withAlpha(color: Int, alpha: Int): Int {
        return Color.argb(
            alpha.coerceIn(0, 255),
            Color.red(color),
            Color.green(color),
            Color.blue(color)
        )
    }

    private fun dp(value: Float): Float = value * density

    private fun sp(value: Float): Float = TypedValue.applyDimension(
        TypedValue.COMPLEX_UNIT_SP,
        value,
        resources.displayMetrics
    )

    private companion object {
        const val LONG_PRESS_VOWEL_MS = 300L
        const val LONG_PRESS_OTHER_MS = 450L
        const val DELETE_REPEAT_DELAY = 360L
        const val DELETE_REPEAT_INTERVAL = 55L
        const val SHIFT_DOUBLE_TAP_MS = 350L
    }
}
