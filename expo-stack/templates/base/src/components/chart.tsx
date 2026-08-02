import { View } from 'react-native'
import { BarChart } from 'react-native-gifted-charts'
import { useCSSVariable } from 'uniwind'

export type ChartPoint = { label: string; value: number }

/**
 * gifted-charts for standard charts — do not hand-draw a bar chart in Skia.
 * Reach for Skia only when the visual is genuinely bespoke.
 *
 * The chart library takes colours as strings, not class names, so read the theme
 * tokens through useCSSVariable rather than hardcoding hex — that keeps the
 * chart in step with light/dark and any custom theme.
 *
 * If this app targets web, add chart.web.tsx: the native and web charting
 * stories differ, and the props must stay identical across both.
 */
export function Chart({ data }: { data: ChartPoint[] }) {
  // useCSSVariable is typed string | number | undefined (a variable may hold a
  // number, e.g. --animation-duration). Colour tokens are strings, so narrow
  // here rather than casting at every use site.
  const brand = String(useCSSVariable('--color-brand') ?? '#4f46e5')
  const muted = String(useCSSVariable('--color-muted') ?? '#737373')

  return (
    <View className="rounded-2xl border border-border bg-surface p-4">
      <BarChart
        data={data.map((d) => ({ label: d.label, value: d.value, frontColor: brand }))}
        yAxisTextStyle={{ color: muted }}
        xAxisLabelTextStyle={{ color: muted }}
        yAxisColor={muted}
        xAxisColor={muted}
        isAnimated
      />
    </View>
  )
}
