import { forwardRef } from 'react'
import { TrueSheet, type TrueSheetProps } from '@lodev09/react-native-true-sheet'

/**
 * Use a sheet, not a Modal. A Modal is a web pattern; a native sheet gets the
 * right drag physics, Liquid Glass on iOS 26, and keeps the screen behind
 * visible so context is not lost.
 *
 * Two routes to a sheet in this stack:
 *
 *  1. A sheet that is a ROUTE — prefer the router:
 *       <Stack.Screen name="sign-in" options={{
 *         presentation: 'formSheet',
 *         sheetAllowedDetents: [0.45, 1],
 *       }} />
 *     (On Android: presentation 'modal' + animation 'slide_from_bottom'.)
 *     `flex: 1` inside native sheets works correctly as of Router v55+, so
 *     bottom-aligned actions need no measured heights or hacks.
 *
 *  2. A sheet you present IMPERATIVELY from a component — this file.
 *
 * TrueSheet v3 needs Fabric and RN >= 0.81. Use 2.x on the old architecture.
 */
export const Sheet = forwardRef<TrueSheet, TrueSheetProps>(function Sheet(props, ref) {
  return <TrueSheet ref={ref} detents={['auto', 1]} cornerRadius={24} {...props} />
})
