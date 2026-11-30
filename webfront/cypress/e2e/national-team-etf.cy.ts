describe('国家队ETF份额', () => {
  it('隐藏全部曲线后可以重新显示曲线', () => {
    const start = '2025-01-02'
    const end = '2025-01-03'

    cy.intercept('GET', '**/api/v1/etf-index?kind=shares&*', {
      code: 200,
      message: 'success',
      data: {
        start,
        end,
        series: [
          {
            id: 'csi300',
            name: '沪深300ETF总份额',
            unit: '亿份',
            source: '测试数据',
            symbol: null,
            notice: null,
            points: [
              {
                date: start,
                value: 1234,
              },
              {
                date: end,
                value: 1250,
              },
            ],
          },
        ],
      },
    })
    cy.intercept('GET', '**/api/v1/etf-index?kind=close&*', {
      code: 200,
      message: 'success',
      data: {
        start,
        end,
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
                date: start,
                value: 3940,
              },
              {
                date: end,
                value: 3850,
              },
            ],
          },
        ],
      },
    })

    cy.clock(Date.UTC(2025, 0, 3, 8), [
      'Date',
    ])
    cy.visit('/national-team-etf')
    cy.get('.date-range').should('have.text', '近三年 · 2022-01-03 至 2025-01-03')
    cy.get('input[type="date"]').should('not.exist')
    cy.contains('显示 2/2 条').should('be.visible')
    cy.contains('button', '沪深300ETF总份额').then(($shares) => {
      const upper = $shares[0]!.getBoundingClientRect()
      cy.contains('button', '沪深300走势').should(($close) => {
        const lower = $close[0]!.getBoundingClientRect()
        expect(lower.left).to.equal(upper.left)
        expect(lower.top).to.be.at.least(upper.bottom)
      })
    })
    cy.contains('button', '沪深300ETF总份额').click()
    cy.contains('button', '沪深300走势').click()
    cy.contains('显示 0/2 条').should('be.visible')
    cy.contains('button', '沪深300走势').click().should('have.attr', 'aria-pressed', 'true')
    cy.contains('显示 1/2 条').should('be.visible')
    cy.contains('button', '沪深300ETF总份额').click()
    cy.contains('显示 2/2 条').should('be.visible')
    cy.contains('button', '导出图片').should('be.enabled')
  })
})
