import { AppModel, getApp } from '../model/AppModel';

@Component
export struct AssistantPane {
  @StorageLink('app') app: AppModel = getApp();

  build() {
    Column() {
      Row() {
        Column({ space: 4 }) {
          Text('助手消息')
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.ink'))
          Text('留给后续的助手推送')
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
      .padding(16)

      Column({ space: 8 }) {
        Text('助手消息稍后接入')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.ink'))
        Text('life 上还没有助手消息接口。这里先留着列表的位置，不会显示编造的消息，也不需要在电脑上另开网关。')
          .fontSize(14)
          .fontColor($r('app.color.muted'))
      }
      .width('100%')
      .padding(16)
      .margin({ left: 16, right: 16 })
      .backgroundColor($r('app.color.card'))
      .borderRadius(18)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
