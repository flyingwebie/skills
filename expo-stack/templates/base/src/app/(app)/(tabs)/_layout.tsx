import { NativeTabs } from 'expo-router/unstable-native-tabs'

/**
 * Native tabs use the system tab bar on both platforms, so they respond to
 * system-level behaviour (Liquid Glass on iOS 26, Material You on Android) for
 * free. `minimizeBehavior` collapses the bar as the user scrolls down.
 *
 * If you need a JS-drawn tab bar instead, swap this for `Tabs` from expo-router
 * — but you lose the system animations, and hand-rolling them never quite
 * matches.
 */
export default function TabsLayout() {
  return (
    <NativeTabs minimizeBehavior="onScrollDown">
      <NativeTabs.Trigger name="index">
        <NativeTabs.Trigger.Label>Home</NativeTabs.Trigger.Label>
        <NativeTabs.Trigger.Icon sf="house.fill" drawable="ic_home" />
      </NativeTabs.Trigger>
      <NativeTabs.Trigger name="settings">
        <NativeTabs.Trigger.Label>Settings</NativeTabs.Trigger.Label>
        <NativeTabs.Trigger.Icon sf="gearshape.fill" drawable="ic_settings" />
      </NativeTabs.Trigger>
    </NativeTabs>
  )
}
