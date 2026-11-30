import { flushPromises, mount } from '@vue/test-utils'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { request } from '@/api/request'
import NationalTeamEtfView from './NationalTeamEtfView.vue'

const chart = vi.hoisted(() => ({
  setOption: vi.fn(),
  clear: vi.fn(),
  resize: vi.fn(),
  dispose: vi.fn(),
}))

vi.mock('@/api/request', () => ({
  request: vi.fn(),
}))
vi.mock('echarts', () => ({
  init: () => chart,
}))

const bounds = {
  start: '2023-11-27',
  end: '2026-11-27',
}
const close = {
  ...bounds,
  series: [
    {
      id: 'csi300',
      name: '沪深300走势',
      unit: '点',
      source: '通达信',
      symbol: '000300.SH',
      notice: null,
      points: [
        {
          date: '2023-11-27',
          value: 4900,
        },
        {
          date: '2026-11-26',
          value: 4000,
        },
      ],
    },
    {
      id: 'chinext',
      name: '创业板ETF走势',
      unit: '元',
      source: '通达信',
      symbol: '159915.SZ',
      notice: null,
      points: [
        {
          date: '2023-11-27',
          value: 2.8,
        },
        {
          date: '2026-11-26',
          value: 2.4,
        },
      ],
    },
  ],
}
const shares = {
  ...bounds,
  series: [
    {
      id: 'csi300',
      name: '沪深300ETF总份额',
      unit: '亿份',
      source: '通达信',
      symbol: null,
      notice: '现用通达信接口暂未提供可核验的 ETF 历史每日份额',
      points: [],
    },
  ],
}

function withinRange<T extends { series: { points: { date: string }[] }[] }>(
  history: T, start: string, end: string,
) {
  return {
    start,
    end,
    series: history.series.map((line) => ({
      ...line,
      points: line.points.filter(({ date }) => date >= start && date <= end),
    })),
  }
}

beforeEach(() => {
  vi.useFakeTimers({
    toFake: ['Date'],
  })
  vi.setSystemTime(new Date('2026-11-26T18:00:00Z'))
  chart.setOption.mockReset()
  vi.mocked(request).mockReset()
  vi.stubGlobal('ResizeObserver', class {
    observe() {}
    disconnect() {}
  })
  vi.mocked(request).mockImplementation(async (_, options) => {
    const { kind, start, end } = options?.params
    return withinRange(kind === 'close' ? close : shares, start, end)
  })
})

afterEach(() => {
  vi.useRealTimers()
  vi.unstubAllGlobals()
})

describe('国家队ETF份额页面', () => {
  it('份额不可用时仍然绘制收盘走势，并在同一界面显示原因', async () => {
    const view = mount(NationalTeamEtfView)
    await flushPromises()

    expect(view.get('h1').text()).toBe('指数ETF指数')
    expect(chart.setOption.mock.lastCall?.[0].yAxis.map(({ name }: { name: string }) => name)).toEqual([
      '亿份',
      '点',
      '元',
    ])
    expect(chart.setOption.mock.lastCall?.[0].series.map(({ yAxisIndex }: { yAxisIndex: number }) => yAxisIndex))
      .toEqual([
        1,
        2,
      ])
    const sharesButton = view.findAll('button').find((button) => button.text() === '沪深300ETF总份额')
    expect(sharesButton?.attributes('disabled')).toBeDefined()
    expect(view.get('[role="status"]').text()).toBe('现用通达信接口暂未提供可核验的 ETF 历史每日份额')
    view.unmount()
  })

  it('份额与收盘走势使用独立且左对齐的坐标区域', async () => {
    const realShares = {
      ...bounds,
      series: [
        {
          ...shares.series[0]!,
          notice: null,
          points: [
            {
              date: '2023-11-27',
              value: 200,
            },
            {
              date: '2026-11-25',
              value: 220,
            },
          ],
        },
      ],
    }
    vi.mocked(request).mockImplementation(async (_, options) => {
      const { kind, start, end } = options?.params
      return withinRange(kind === 'close' ? close : realShares, start, end)
    })
    const view = mount(NationalTeamEtfView)
    await flushPromises()

    const option = chart.setOption.mock.lastCall?.[0]
    expect(option.xAxis[0].data).toEqual([
      '2023-11-27',
      '2026-11-25',
      '2026-11-26',
    ])
    expect(option.xAxis[1].data).toEqual(option.xAxis[0].data)
    expect(option.grid).toHaveLength(2)
    expect(option.grid[0].left).toBeDefined()
    expect(option.grid[0].left).toBe(option.grid[1].left)
    expect(option.yAxis.map(({ gridIndex }: { gridIndex: number }) => gridIndex)).toEqual([
      0,
      1,
      1,
    ])
    expect(option.yAxis.map(({ name }: { name: string }) => name)).toEqual([
      '亿份',
      '点',
      '元',
    ])
    expect(option.series).toMatchObject([
      {
        name: '沪深300ETF总份额',
        xAxisIndex: 0,
        yAxisIndex: 0,
        lineStyle: {
          type: 'solid',
        },
      },
      {
        name: '沪深300走势',
        xAxisIndex: 1,
        yAxisIndex: 1,
        lineStyle: {
          type: 'solid',
        },
      },
      {
        name: '创业板ETF走势',
        xAxisIndex: 1,
        yAxisIndex: 2,
        lineStyle: {
          type: 'solid',
        },
      },
    ])
    await view.findAll('button').find((button) => button.text() === '沪深300ETF总份额')!.trigger('click')
    expect(chart.setOption.mock.lastCall?.[0].series).toMatchObject([
      {
        name: '沪深300走势',
      },
      {
        name: '创业板ETF走势',
      },
    ])
    view.unmount()
  })

  it('日期范围只读，切换曲线时直接更新图表', async () => {
    const view = mount(NationalTeamEtfView)
    await flushPromises()

    expect(view.find('input[type="date"]').exists()).toBe(false)
    expect(view.find('[aria-label="日期范围"]').exists()).toBe(false)
    expect(view.get('.date-range').text()).toBe('近三年 · 2023-11-27 至 2026-11-27')
    const params = vi.mocked(request).mock.calls.map(([, options]) => options?.params)
    expect(params.find(({ kind }) => kind === 'close')).toEqual({
      kind: 'close',
      start: '2023-11-27',
      end: '2026-11-27',
    })
    const shareRequests = params.filter(({ kind }) => kind === 'shares')
    expect(shareRequests[0]).toEqual({
      kind: 'shares',
      start: '2026-11-07',
      end: '2026-11-27',
    })
    expect(shareRequests[shareRequests.length - 1]?.start).toBe('2023-11-27')
    await view.findAll('button').find((button) => button.text() === '沪深300走势')!.trigger('click')
    expect(chart.setOption.mock.lastCall?.[0].series).toHaveLength(1)
    expect(chart.setOption.mock.lastCall?.[0].series[0].yAxisIndex).toBe(1)
    expect(request).toHaveBeenCalledTimes(params.length)
    view.unmount()
  })

  it('同时请求两个份额区间，按日期合并乱序返回的数据', async () => {
    const releases = new Map<string, () => void>()
    const realShares = {
      ...bounds,
      series: [
        {
          ...shares.series[0]!,
          notice: null,
          points: [
            {
              date: '2026-10-16',
              value: 120,
            },
            {
              date: '2026-11-25',
              value: 140,
            },
          ],
        },
      ],
    }
    vi.mocked(request).mockImplementation(async (_, options) => {
      const { kind, start, end } = options?.params
      if (kind === 'shares' && end >= '2026-11-06') {
        await new Promise<void>((resolve) => releases.set(end, resolve))
      }
      return withinRange(kind === 'close' ? close : realShares, start, end)
    })

    const view = mount(NationalTeamEtfView)
    await flushPromises()
    expect([...releases.keys()]).toEqual([
      '2026-11-27',
      '2026-11-06',
    ])
    expect(vi.mocked(request).mock.calls.filter(([, options]) => options?.params.kind === 'shares'))
      .toHaveLength(2)

    releases.get('2026-11-06')!()
    await flushPromises()
    expect(chart.setOption.mock.lastCall?.[0].series[0].data).toEqual([
      null,
      120,
      null,
    ])

    releases.get('2026-11-27')!()
    await flushPromises()
    const option = chart.setOption.mock.lastCall?.[0]
    expect(option.xAxis[0].data).toEqual([
      '2023-11-27',
      '2026-10-16',
      '2026-11-25',
      '2026-11-26',
    ])
    expect(option.series[0].data).toEqual([
      null,
      120,
      140,
      null,
    ])
    view.unmount()
  })
})
