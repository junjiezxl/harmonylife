import { AppModel, getApp } from '../model/AppModel';
import { controller } from '../service/Controller';

@Component
export struct SettingsPane {
  @StorageLink('app') app: AppModel = getApp();

  build() {
    Scroll() {
      Column({ space: 12 }) {
        Row() {
          Text('返回')
            .fontSize(15)
            .fontColor($r('app.color.gold'))
            .onClick(() => {
              this.app.showSettings = false;
            })
        }
        .width('100%')
        Text('设置')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.ink'))
          .width('100%')
        Text(this.app.username.length > 0 ? `当前用户 ${this.app.username}` : '当前未登录')
          .fontSize(14)
          .fontColor($r('app.color.muted'))
          .width('100%')
        Text('API 地址')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        TextInput({ text: this.app.baseUrlDraft, placeholder: 'https://life.36xt.com:88' })
          .height(48)
          .fontSize(16)
          .backgroundColor($r('app.color.card'))
          .onChange((value: string) => {
            this.app.baseUrlDraft = value;
          })
        Button('保存地址')
          .width('100%')
          .height(46)
          .fontSize(16)
          .backgroundColor($r('app.color.gold'))
          .onClick(() => {
            controller.saveBaseUrl();
          })
        Text('同一内网可以改成 http://10.0.0.3:88。线上地址是 HTTPS 端口 88。应用使用系统证书校验，不会关闭校验。')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        Row() {
          Text('预览示例数据')
            .fontSize(15)
            .fontColor($r('app.color.ink'))
            .layoutWeight(1)
          Toggle({ type: ToggleType.Switch, isOn: this.app.preview })
            .selectedColor($r('app.color.gold'))
            .onChange((isOn: boolean) => {
              controller.setPreview(isOn);
            })
        }
        .width('100%')
        .padding(14)
        .backgroundColor($r('app.color.card'))
        .borderRadius(16)
        Text('预览默认关闭。打开后只显示标注为示例的数据，不会当作真实持仓。')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        if (this.app.loginError.length > 0) {
          Text(this.app.loginError)
            .fontSize(14)
            .fontColor($r('app.color.negative'))
            .width('100%')
        }
        Button('退出登录')
          .width('100%')
          .height(46)
          .fontSize(16)
          .backgroundColor($r('app.color.ink'))
          .onClick(() => {
            controller.logout();
          })
      }
      .width('100%')
      .padding(20)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
    .backgroundColor($r('app.color.page_bg'))
  }
}
