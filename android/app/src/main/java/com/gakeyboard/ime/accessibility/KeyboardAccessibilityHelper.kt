package com.gakeyboard.ime.accessibility

import android.graphics.Rect
import android.os.Bundle
import android.view.accessibility.AccessibilityEvent
import androidx.core.view.accessibility.AccessibilityNodeInfoCompat
import androidx.customview.widget.ExploreByTouchHelper
import com.gakeyboard.ime.keyboard.KeyboardView

/**
 * Exposes the custom-drawn keys to TalkBack and other accessibility services.
 * Vowels additionally advertise each accented form as a custom action, so the
 * intonation strip is fully reachable without long-pressing.
 */
class KeyboardAccessibilityHelper(
    private val keyboardView: KeyboardView
) : ExploreByTouchHelper(keyboardView) {

    override fun getVirtualViewAt(x: Float, y: Float): Int {
        return keyboardView.accessibilityKeyAt(x, y)?.id ?: INVALID_ID
    }

    override fun getVisibleVirtualViews(virtualViewIds: MutableList<Int>) {
        keyboardView.accessibilityKeys().forEach { virtualViewIds.add(it.id) }
    }

    @Suppress("DEPRECATION")
    override fun onPopulateNodeForVirtualView(
        virtualViewId: Int,
        node: AccessibilityNodeInfoCompat
    ) {
        val info = keyboardView.accessibilityKeyById(virtualViewId)
        if (info == null) {
            node.contentDescription = keyboardView.context.getString(
                com.gakeyboard.ime.R.string.app_name
            )
            node.setBoundsInParent(Rect(0, 0, 1, 1))
            return
        }

        val bounds = Rect()
        info.bounds.roundOut(bounds)

        node.className = "android.widget.Button"
        node.contentDescription = info.label
        node.setBoundsInParent(bounds)
        node.isFocusable = true
        node.isClickable = true
        node.isEnabled = true
        node.addAction(AccessibilityNodeInfoCompat.AccessibilityActionCompat.ACTION_CLICK)

        if (info.variants.size > 1) {
            info.variants.drop(1).forEachIndexed { index, variant ->
                node.addAction(
                    AccessibilityNodeInfoCompat.AccessibilityActionCompat(
                        CUSTOM_VARIANT_ACTION_START + index,
                        "Type $variant"
                    )
                )
            }
        }
    }

    override fun onPerformActionForVirtualView(
        virtualViewId: Int,
        action: Int,
        arguments: Bundle?
    ): Boolean {
        val info = keyboardView.accessibilityKeyById(virtualViewId) ?: return false

        if (action == AccessibilityNodeInfoCompat.ACTION_CLICK) {
            val handled = keyboardView.performAccessibilityClick(virtualViewId)
            if (handled) {
                sendEventForVirtualView(virtualViewId, AccessibilityEvent.TYPE_VIEW_CLICKED)
            }
            return handled
        }

        val variantIndex = action - CUSTOM_VARIANT_ACTION_START + 1
        if (variantIndex in 1 until info.variants.size) {
            val handled = keyboardView.performAccessibilityVariant(virtualViewId, variantIndex)
            if (handled) {
                sendEventForVirtualView(virtualViewId, AccessibilityEvent.TYPE_VIEW_CLICKED)
            }
            return handled
        }

        return false
    }

    private companion object {
        // Any id greater than or equal to ACTION_CUSTOM is reserved for
        // app-provided actions.
        const val CUSTOM_VARIANT_ACTION_START = 0x01020010
    }
}
