import { AppModel, QuoteRow, TradeRow, getApp } from '../model/AppModel';
import { controller } from '../service/Controller';

@Component
export struct GoldPane {
  @StorageLink('app') app: AppModel = getApp();

  build() {
    Column() {
      this.header()
      Refresh({ refreshing: this.app.goldLoading }) {
        Scroll() {
          Column({ space: 12 }) {
            if (this.app.preview) {
              this.sampleBanner()
            }
            if (this.app.goldError.length > 0) {
              this.errorBanner(this.app.goldError)
              Text(this.goldFailureLine())
                .fontSize(13)
                .fontColor($r('app.color.muted'))
            }
            this.quoteCard()
            this.tradeCard()
          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 24 })
        }
        .align(Alignment.Top)
        .width('100%')
        .layoutWeight(1)
      }
      .onRefreshing(() => {
        controller.refreshGold();
      })
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  header() {
    Row() {
      Column({ space: 4 }) {
        Text('黄金')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.ink'))
        Text('life 上的报价和未平仓')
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
  }

  @Builder
  quoteCard() {
    Column({ space: 8 }) {
      Row() {
        Text('报价')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.ink'))
        Blank()
        Text(this.app.marketLabel.length > 0 ? this.app.marketLabel : '等待行情')
          .fontSize(12)
          .fontColor($r('app.color.gold'))
          .backgroundColor($r('app.color.gold_soft'))
          .borderRadius(10)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
      }
      .width('100%')
      if (this.app.marketDetail.length > 0) {
        Text(this.app.marketDetail)
          .fontSize(12)
          .fontColor($r('app.color.muted'))
      }
      if (this.app.quotes.length === 0 && this.app.goldError.length === 0) {
        Text(this.app.goldLoading ? '正在读取报价…' : '还没有报价。')
          .fontSize(14)
          .fontColor($r('app.color.ink'))
      }
      ForEach(this.app.quotes, (item: QuoteRow) => {
        Column({ space: 4 }) {
          Text(item.symbol)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.ink'))
          Text(`买 ${item.bidText}  ·  卖 ${item.askText}  ·  点差 ${item.spreadText}`)
            .fontSize(14)
            .fontColor($r('app.color.ink'))
          if (item.timeText.length > 0) {
            Text(item.timeText)
              .fontSize(12)
              .fontColor($r('app.color.muted'))
          }
        }
        .width('100%')
        .padding(12)
        .borderRadius(12)
        .backgroundColor($r('app.color.page_bg'))
        .alignItems(HorizontalAlign.Start)
      }, (item: QuoteRow) => item.symbol)
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card'))
    .borderRadius(18)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  tradeCard() {
    Column({ space: 8 }) {
      Text('未平仓')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.ink'))
      if (this.app.goldSummary.length > 0) {
        Text(this.app.goldSummary)
          .fontSize(13)
          .fontColor($r('app.color.muted'))
      }
      Text('浮动按可平仓报价相对开仓价计算，单位是价格。life 的成交接口没有返回账户货币浮动盈亏。')
        .fontSize(12)
        .fontColor($r('app.color.muted'))
      if (this.app.goldEmpty && this.app.goldError.length === 0) {
        Text('接口已返回，当前没有未平仓交易。')
          .fontSize(14)
          .fontColor($r('app.color.ink'))
      }
      ForEach(this.app.trades, (item: TradeRow) => {
        Column({ space: 4 }) {
          Row() {
            Text(item.symbol)
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.ink'))
              .layoutWeight(1)
            Text(item.statusLabel)
              .fontSize(12)
              .fontColor($r('app.color.gold'))
          }
          .width('100%')
          Text(`${item.sideLabel} · ${item.lots} · ${item.label}`)
            .fontSize(13)
            .fontColor($r('app.color.muted'))
          Text(`开仓 ${item.openPrice}  ·  当前 ${item.currentPrice}`)
            .fontSize(14)
            .fontColor($r('app.color.ink'))
          Text(`浮动 ${item.floatText}`)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.kindColor(item.floatKind))
          if (item.openedAt.length > 0) {
            Text(item.openedAt)
              .fontSize(12)
              .fontColor($r('app.color.muted'))
          }
        }
        .width('100%')
        .padding(12)
        .borderRadius(12)
        .backgroundColor($r('app.color.page_bg'))
        .alignItems(HorizontalAlign.Start)
      }, (item: TradeRow) => item.key)
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card'))
    .borderRadius(18)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  sampleBanner() {
    Text('示例数据，不是真实账户。')
      .fontSize(13)
      .fontColor($r('app.color.warning'))
      .width('100%')
      .padding(12)
      .backgroundColor($r('app.color.gold_soft'))
      .borderRadius(12)
  }

  @Builder
  errorBanner(text: string) {
    Text(text)
      .fontSize(13)
      .fontColor($r('app.color.negative'))
      .width('100%')
      .padding(12)
      .backgroundColor('#F8E6E4')
      .borderRadius(12)
  }

  private goldFailureLine(): string {
    if (this.app.trades.length > 0) {
      return '上面的持仓来自上次成功的读取。这次失败没有被当成空仓。';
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
