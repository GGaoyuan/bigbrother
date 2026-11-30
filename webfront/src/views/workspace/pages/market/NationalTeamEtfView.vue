<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref, watch } from 'vue'
import * as echarts from 'echarts'
import { request } from '@/api/request'

type Kind = 'close' | 'shares'
type Unit = '亿份' | '点' | '元'

interface Point {
  date: string
  value: number | null
}

interface Series {
  id: string
  name: string
  unit: Unit
  source: string
  symbol: string | null
  points: Point[]
  notice: string | null
}

interface History {
  start: string
  end: string
  series: Series[]
}

const apiRoot = import.meta.env.VITE_API_BASE_URL?.trim() || 'http://localhost:8000/api/v1'
const kinds = [
  'shares',
  'close',
] as const
const kindNames: Record<Kind, string> = {
  shares: 'ETF 总份额',
  close: '收盘走势',
}
const closeAxisUnits: Unit[] = [
  '点',
  '元',
]
const seriesColors: Record<string, string> = {
  csi300: '#255db3',
  chinext: '#be472d',
  star50: '#008477',
  dividend: '#946118',
  csi500: '#624d97',
}
const indexOrder = Object.keys(seriesColors)

const chartHost = ref<HTMLElement | null>(null)
const histories = ref<Partial<Record<Kind, Series[]>>>({})
const errors = ref<Partial<Record<Kind, string>>>({})
const pending = ref<Kind[]>([])
const range = ref(getRange())
const hiddenSeries = ref<string[]>([])
let chart: echarts.ECharts | undefined
let observer: ResizeObserver | undefined
let controller: AbortController | undefined

function hasData(series: Series) {
  return series.points.some(({ value }) => value !== null)
}

const series = computed(() => kinds.flatMap((kind) =>
  (histories.value[kind] ?? []).map((item) => ({
    ...item,
    key: `${kind}:${item.id}`,
    kind,
  })),
))
const notices = computed(() => {
  const messages = series.value.flatMap(({ notice }) => notice ? [notice] : [])
  for (const kind of kinds) {
    if (errors.value[kind]) messages.push(`${kindNames[kind]}加载失败：${errors.value[kind]}`)
  }
  return [...new Set(messages)]
})
const sources = computed(() => [...new Set(series.value.filter(hasData).map(({ source }) => source))].join('、'))
const dates = computed(() => [...new Set(series.value.flatMap(({ points }) =>
  points.map(({ date }) => date),
))].sort())
const availableSeries = computed(() => series.value.filter(hasData))
const visibleSeries = computed(() => availableSeries.value.filter(({ key }) => !hiddenSeries.value.includes(key)))
const units = computed<Unit[]>(() => {
  const priceUnits = closeAxisUnits.filter((unit) => visibleSeries.value.some((item) => item.unit === unit))
  return [
    '亿份',
    ...(priceUnits.length ? priceUnits : ['点'] as const),
  ]
})

function getRange() {
  const end = new Intl.DateTimeFormat('sv-SE', {
    timeZone: 'Asia/Shanghai',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).format(new Date())
  const year = Number(end.slice(0, 4)) - 3
  const month = Number(end.slice(5, 7))
  const day = Math.min(Number(end.slice(8)), new Date(Date.UTC(year, month, 0)).getUTCDate())
  const start = new Date(Date.UTC(year, month - 1, day)).toISOString().slice(0, 10)
  return {
    start,
    end,
  }
}

function daysBefore(day: string, count: number) {
  const date = new Date(day)
  date.setUTCDate(date.getUTCDate() - count)
  return date.toISOString().slice(0, 10)
}

function* historyRanges(kind: Kind, rangeStart: string, rangeEnd: string) {
  let end = rangeEnd
  // 优先请求最近三周，较早的份额区间按 84 天划分。
  let start = kind === 'shares' ? daysBefore(end, 20) : rangeStart
  while (end >= rangeStart) {
    start = start < rangeStart ? rangeStart : start
    yield {
      start,
      end,
    }
    if (kind === 'close') return
    end = daysBefore(start, 1)
    start = daysBefore(end, 83)
  }
}

async function load(kind: Kind, rangeStart: string, rangeEnd: string, signal: AbortSignal) {
  const ranges = historyRanges(kind, rangeStart, rangeEnd)
  async function loadRanges() {
    for (const { start, end } of ranges) {
      if (signal.aborted) return
      try {
        const history = await request<History>('/etf-index', {
          params: {
            kind,
            start,
            end,
          },
          method: 'GET',
          baseURL: apiRoot,
          signal,
          timeout: kind === 'shares' ? 90_000 : 25_000,
        })
        if (signal.aborted) return
        const combined = new Map((histories.value[kind] ?? []).map((line) => [line.id, line]))
        for (const line of history.series) {
          const existing = combined.get(line.id)
          combined.set(line.id, existing ? {
            ...line,
            points: [...existing.points, ...line.points],
            notice: existing.notice ?? line.notice,
          } : line)
        }
        histories.value[kind] = [...combined.values()]
      } catch (error) {
        if (signal.aborted) return
        errors.value[kind] = error instanceof Error ? error.message : '数据加载失败'
      }
    }
  }
  try {
    if (kind === 'shares') {
      await Promise.all([
        loadRanges(),
        loadRanges(),
      ])
    } else {
      await loadRanges()
    }
  } finally {
    if (!signal.aborted) pending.value = pending.value.filter((item) => item !== kind)
  }
}

function refresh() {
  controller?.abort()
  controller = new AbortController()
  range.value = getRange()
  histories.value = {}
  errors.value = {}
  pending.value = [...kinds]
  for (const kind of kinds) void load(kind, range.value.start, range.value.end, controller.signal)
}

function toggleSeries(key: string) {
  const current = hiddenSeries.value
  hiddenSeries.value = current.includes(key)
    ? current.filter((item) => item !== key)
    : [...current, key]
}

const valueFormat = new Intl.NumberFormat('zh-CN', {
  maximumFractionDigits: 3,
})

function draw(exporting = false) {
  if (!chart) return
  if (!visibleSeries.value.length) {
    chart.clear()
    return
  }
  const axisDates = dates.value
  const boundaries: { date: string; year: string }[] = []
  for (let index = 1; index < axisDates.length; index += 1) {
    const date = axisDates[index]!
    if (date.slice(0, 4) !== axisDates[index - 1]!.slice(0, 4)) {
      boundaries.push({
        date,
        year: date.slice(0, 4),
      })
    }
  }
  const alignedGrid = {
    left: 72,
    right: units.value.length > 2 ? 56 : 18,
    outerBoundsMode: 'none',
  } as const
  const title: echarts.TitleComponentOption[] = kinds.map((kind, index) => ({
    text: kindNames[kind],
    left: alignedGrid.left,
    top: index === 0 ? (exporting ? 84 : 0) : (exporting ? '57%' : '49%'),
    textStyle: {
      color: '#203246',
      fontSize: 14,
    },
  }))
  if (exporting) {
    title.unshift({
      text: '指数ETF指数',
      subtext: range.value.start + ' 至 ' + range.value.end,
      left: 'center',
    })
  }
  const option: echarts.EChartsOption = {
    animation: false,
    backgroundColor: '#ffffff',
    title,
    legend: exporting ? {
      type: 'scroll',
      top: 53,
      data: visibleSeries.value.map(({ name }) => name),
    } : undefined,
    grid: [
      {
        ...alignedGrid,
        top: exporting ? 118 : 34,
        bottom: exporting ? '45%' : '54%',
      },
      {
        ...alignedGrid,
        top: exporting ? '63%' : '55%',
        bottom: 32,
      },
    ],
    axisPointer: {
      link: [
        {
          xAxisIndex: 'all',
        },
      ],
    },
    tooltip: {
      trigger: 'axis',
      renderMode: 'richText',
      confine: true,
      axisPointer: {
        type: 'cross',
        label: { backgroundColor: '#354b62' },
      },
    },
    xAxis: kinds.map((_, gridIndex) => ({
      gridIndex,
      type: 'category',
      boundaryGap: false,
      data: axisDates,
      axisLabel: {
        show: gridIndex === 1,
        color: '#506175',
        hideOverlap: true,
        formatter: (value: string) => value.slice(5),
      },
      axisLine: { lineStyle: { color: '#bbc6d2' } },
    })),
    yAxis: units.value.map((unit, index) => ({
      name: unit,
      type: 'value',
      gridIndex: index === 0 ? 0 : 1,
      position: index === 2 ? 'right' : 'left',
      scale: unit !== '亿份',
      splitNumber: 5,
      nameTextStyle: {
        color: '#516579',
        align: index === 2 ? 'left' : 'right',
      },
      axisLabel: {
        color: '#506175',
        formatter: (value: number) => valueFormat.format(value),
      },
      splitLine: {
        show: index !== 2,
        lineStyle: {
          type: 'dashed',
          color: '#e0e7ee',
        },
      },
    })),
    series: visibleSeries.value.map((item) => {
      const values = new Map(item.points.map(({ date, value }) => [date, value]))
      const data = axisDates.map((date) => values.get(date) ?? null)
      const color = seriesColors[item.id] ?? '#506175'
      return {
        id: item.key,
        name: item.name,
        type: 'line',
        showSymbol: data.filter((value) => value !== null).length === 1,
        connectNulls: false,
        data,
        xAxisIndex: item.kind === 'shares' ? 0 : 1,
        yAxisIndex: units.value.indexOf(item.unit),
        itemStyle: { color },
        lineStyle: {
          color,
          type: 'solid',
          width: 1.9,
        },
        tooltip: {
          valueFormatter: (value) => typeof value === 'number' ? valueFormat.format(value) + ' ' + item.unit : '—',
        },
        markLine: visibleSeries.value.find(({ kind }) => kind === item.kind) === item ? {
          silent: true,
          symbol: 'none',
          lineStyle: {
            color: '#c4cfdb',
            type: 'dashed',
            width: 1,
          },
          label: {
            position: 'insideEndTop',
            color: '#607285',
          },
          data: boundaries.map(({ date, year }) => ({
            name: year,
            xAxis: date,
            label: { formatter: year },
          })),
        } : undefined,
      }
    }),
  }
  chart.setOption(option, true)
}

function exportImage() {
  if (!chart || !visibleSeries.value.length) return
  try {
    draw(true)
    const link = document.createElement('a')
    link.href = chart.getDataURL({
      type: 'png',
      pixelRatio: 2,
      backgroundColor: '#ffffff',
    })
    link.download = '指数ETF指数-' + range.value.end + '.png'
    link.click()
  } finally {
    draw()
  }
}

watch([
  dates,
  visibleSeries,
], () => draw(), { flush: 'post' })

onMounted(() => {
  if (chartHost.value) {
    chart = echarts.init(chartHost.value)
    observer = new ResizeObserver(() => chart?.resize())
    observer.observe(chartHost.value)
    draw()
  }
  refresh()
})

onUnmounted(() => {
  controller?.abort()
  observer?.disconnect()
  chart?.dispose()
})
</script>

<template>
  <section class="etf-page" aria-labelledby="etf-heading">
    <header class="page-heading">
      <div>
        <h1 id="etf-heading">指数ETF指数</h1>
        <p>跟踪各指数的场内 ETF 总份额与日收盘走势</p>
      </div>
      <div class="header-actions">
        <button type="button" @click="refresh">刷新</button>
        <button type="button" :disabled="!visibleSeries.length" @click="exportImage">导出图片</button>
      </div>
    </header>

    <section class="chart-panel" aria-label="指数 ETF 图表">
      <div class="controls">
        <span class="date-range">近三年 · {{ range.start }} 至 {{ range.end }}</span>
        <span v-if="sources" class="data-source">{{ sources }}</span>
      </div>

      <div v-if="series.length" class="series-legend" role="group" aria-label="显示序列">
        <button
          v-for="item in series"
          :key="item.key"
          type="button"
          :disabled="!hasData(item)"
          :aria-pressed="hasData(item) && !hiddenSeries.includes(item.key)"
          :title="item.notice || item.symbol || item.name"
          :style="{
            '--series-color': seriesColors[item.id],
            gridColumn: indexOrder.indexOf(item.id) + 1,
            gridRow: item.kind === 'shares' ? 1 : 2,
          }"
          @click="toggleSeries(item.key)"
        >
          <span class="series-swatch" aria-hidden="true"></span>
          {{ item.name }}
        </button>
        <span class="series-count">显示 {{ visibleSeries.length }}/{{ availableSeries.length }} 条</span>
      </div>

      <div class="plot">
        <div
          ref="chartHost"
          class="chart"
          role="img"
          aria-label="ETF 总份额与收盘走势折线图"
        ></div>
        <p v-if="!visibleSeries.length" class="empty-state" role="status">
          <template v-if="availableSeries.length">请选择要显示的曲线</template>
          <template v-else-if="pending.length">正在获取图表数据…</template>
          <template v-else>暂无数据</template>
        </p>
      </div>

      <p v-if="pending.includes('shares') && visibleSeries.length" class="data-notice" role="status">
        正在加载历史份额…
      </p>
      <p v-if="notices.length" class="data-notice" role="status">
        {{ notices.join('；') }}
      </p>
    </section>
  </section>
</template>

<style scoped>
.etf-page {
  min-height: 100vh;
  padding: clamp(16px, 3vw, 36px);
  background: #f3f6fa;
  color: #203246;
}

.page-heading,
.header-actions,
.controls {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
}

.page-heading {
  justify-content: space-between;
  gap: 12px;
  align-items: flex-end;
  margin-bottom: 18px;
}

.page-heading h1 {
  margin: 0;
  color: #14273c;
  font-size: clamp(24px, 3vw, 32px);
  font-weight: 680;
  line-height: 1.25;
}

.page-heading p {
  margin: 6px 0 0;
  color: #526579;
  font-size: 14px;
}

.header-actions,
.controls,
.series-legend {
  gap: 8px;
}

.chart-panel {
  padding: clamp(12px, 2vw, 22px);
  border: 1px solid #dce5ed;
  border-radius: 10px;
  background: #ffffff;
}

button {
  min-height: 32px;
  font: inherit;
  font-size: 13px;
  font-variant-numeric: tabular-nums;
  padding: 5px 10px;
  border: 1px solid transparent;
  border-radius: 5px;
  background: transparent;
  color: #36506a;
  cursor: pointer;
}

.header-actions button {
  background: #ffffff;
  border-color: #d7e2ed;
}

button:focus-visible {
  outline: 2px solid #255db3;
  outline-offset: 2px;
}

button:disabled {
  color: #6b7885;
  cursor: default;
}

.date-range,
.data-source,
.series-count,
.data-notice {
  color: #566a7e;
  font-size: 12px;
}

.controls {
  gap: 10px 18px;
}

.data-source {
  margin-left: auto;
}

.series-legend {
  display: grid;
  grid-template-columns: repeat(5, minmax(100px, 1fr));
  overflow-x: auto;
  margin-top: 15px;
  padding-top: 11px;
  border-top: 1px solid #edf1f5;
}

.series-legend button {
  display: flex;
  align-items: center;
  gap: 6px;
  background: #f7f9fc;
  text-align: left;
}

.series-count {
  grid-column: 1 / -1;
  grid-row: 3;
}

.series-legend button[aria-pressed='false'] {
  background: #ffffff;
  color: #667689;
}

.series-legend button[aria-pressed='false'] .series-swatch {
  opacity: 0.32;
}

.series-swatch {
  flex-shrink: 0;
  width: 13px;
  border-top: 2px solid var(--series-color, #506175);
}

.plot {
  position: relative;
  margin-top: 4px;
}

.chart {
  height: clamp(520px, 72vh, 780px);
}

.empty-state {
  position: absolute;
  inset: 0;
  display: grid;
  align-content: center;
  margin: 0;
  padding: 20px;
  background: #ffffff;
  color: #526579;
  text-align: center;
}

.data-notice {
  margin: 8px 0 0;
}

</style>
