import { AppModel, PositionRow, getApp } from '../model/AppModel';
import { controller } from '../service/Controller';

@Component
export struct StockPane {
  @StorageLink('app') app: AppModel = getApp();

  build() {
    Column() {
      Row() {
        Column({ space: 4 }) {
          Text('股票')
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.ink'))
          Text('life 上的 IBKR 持仓')
            .fontSize(13)
            .fontColor($r('app.color.muted'))
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text('设置')
          .fontSize(15)
          .fontColor($r('app.color.gold'))
          .onClick(() => {
            this.app.showSettings = true;
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 12 })

      Refresh({ refreshing: this.app.stockLoading }) {
        Scroll() {
          Column({ space: 12 }) {
            if (this.app.preview) {
              Text('示例数据，不是真实账户。')
                .fontSize(13)
                .fontColor($r('app.color.warning'))
                .width('100%')
                .padding(12)
                .backgroundColor($r('app.color.gold_soft'))
                .borderRadius(12)
            }
            if (this.app.stockError.length > 0) {
              Text(this.app.stockError)
                .fontSize(13)
                .fontColor($r('app.color.negative'))
                .width('100%')
                .padding(12)
                .backgroundColor('#F8E6E4')
                .borderRadius(12)
              Text(this.stockFailureLine())
                .fontSize(13)
                .fontColor($r('app.color.muted'))
            }
            this.summaryCard()
            if (this.app.stockMessage.length > 0) {
              Text(this.app.stockMessage)
                .fontSize(14)
                .fontColor(this.app.stockState === 'ok' || this.app.stockState === 'empty' ? $r('app.color.ink') : $r('app.color.warning'))
                .width('100%')
                .padding(14)
                .backgroundColor($r('app.color.card'))
                .borderRadius(16)
            }
            ForEach(this.app.positions, (item: PositionRow) => {
              this.positionCard(item)
            }, (item: PositionRow) => item.key)
          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 24 })
        }
        .align(Alignment.Top)
        .width('100%')
        .layoutWeight(1)
      }
      .onRefreshing(() => {
        controller.refreshStock();
      })
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  summaryCard() {
    Column({ space: 8 }) {
      Text('账户')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.ink'))
      this.metric('净值 NAV', this.app.navText, 'flat')
      this.metric('现金', this.app.cashText, 'flat')
      this.metric('股票市值', this.app.stockValueText, 'flat')
      this.metric('当日涨跌', this.app.dayChangeText, this.app.dayKind)
      this.metric('未实现盈亏', this.app.unrealizedText, this.app.unrealizedKind)
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card'))
    .borderRadius(18)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  metric(label: string, value: string, kind: string) {
    Row() {
      Text(label)
        .fontSize(13)
        .fontColor($r('app.color.muted'))
        .layoutWeight(1)
      Text(value)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.kindColor(kind))
    }
    .width('100%')
  }

  @Builder
  positionCard(item: PositionRow) {
    Column({ space: 4 }) {
      Row() {
        Text(item.symbol)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.ink'))
          .layoutWeight(1)
        Text(item.currency)
          .fontSize(12)
          .fontColor($r('app.color.muted'))
      }
      .width('100%')
      Text(`${item.sideLabel} · 数量 ${item.qty}`)
        .fontSize(13)
        .fontColor($r('app.color.muted'))
      Text(`现价 ${item.mark}  ·  市值 ${item.marketValue}`)
        .fontSize(14)
        .fontColor($r('app.color.ink'))
      Text(`成本 ${item.cost}  ·  未实现 ${item.pnl}`)
        .fontSize(14)
        .fontColor(this.kindColor(item.pnlKind))
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card'))
    .borderRadius(18)
    .alignItems(HorizontalAlign.Start)
  }

  private stockFailureLine(): string {
    if (this.app.positions.length > 0) {
      return '上面的数字来自上次成功的读取。这次失败没有被当成空仓。';
    }
    return '这次没有拿到持仓。上面的错误不是空仓。';
  }

  private kindColor(kind: string): ResourceColor {
    if (kind === 'up') {
      return $r('app.color.positive');
    }
    if (kind === 'down') {
      return $r('app.color.negative');
    }
    return $r('app.color.ink');
  }
}
