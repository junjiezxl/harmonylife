import { DEFAULT_BASE_URL, LAN_BASE_URL, AppModel, getApp } from '../model/AppModel';
import { controller } from '../service/Controller';

@Component
export struct PairPane {
  @StorageLink('app') app: AppModel = getApp();
  @State reveal: boolean = false;

  build() {
    Scroll() {
      Column({ space: 14 }) {
        Text('配对 life')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.ink'))
          .width('100%')
        Text('独立客户端，不登录网站。填写 life 地址，以及设置里「鸿蒙 App」生成的应用令牌。不使用网站用户名和密码，也不会保存密码。')
          .fontSize(14)
          .fontColor($r('app.color.muted'))
          .width('100%')
        Text('服务器地址')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        TextInput({ text: this.app.baseUrlDraft, placeholder: DEFAULT_BASE_URL })
          .height(48)
          .fontSize(16)
          .backgroundColor($r('app.color.card'))
          .onChange((value: string) => {
            this.app.baseUrlDraft = value;
          })
        Row({ space: 16 }) {
          Text('使用默认地址')
            .fontSize(14)
            .fontColor($r('app.color.gold'))
            .onClick(() => {
              this.app.baseUrlDraft = DEFAULT_BASE_URL;
            })
          Text('使用内网地址')
            .fontSize(14)
            .fontColor($r('app.color.gold'))
            .onClick(() => {
              this.app.baseUrlDraft = LAN_BASE_URL;
            })
        }
        .width('100%')
        Text('鸿蒙 App 令牌')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        TextInput({ text: this.app.tokenDraft, placeholder: '从 life 设置粘贴，只填一次' })
          .type(this.reveal ? InputType.Normal : InputType.Password)
          .height(48)
          .fontSize(16)
          .backgroundColor($r('app.color.card'))
          .onChange((value: string) => {
            this.app.tokenDraft = value;
          })
        Row() {
          Toggle({ type: ToggleType.Checkbox, isOn: this.reveal })
            .selectedColor($r('app.color.gold'))
            .onChange((isOn: boolean) => {
              this.reveal = isOn;
            })
          Text('显示令牌')
            .fontSize(14)
            .fontColor($r('app.color.ink'))
            .margin({ left: 8 })
        }
        .width('100%')
        Text('令牌保存在本机沙箱，方便下次打开。它不是网站密码。线上地址使用系统证书校验，应用不会关闭校验。')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        Button(this.app.busy ? '正在配对…' : '配对')
          .width('100%')
          .height(46)
          .fontSize(16)
          .backgroundColor($r('app.color.gold'))
          .enabled(!this.app.busy)
          .onClick(() => {
            controller.pair();
          })
        if (this.app.pairError.length > 0) {
          Text(this.app.pairError)
            .fontSize(14)
            .fontColor($r('app.color.negative'))
            .width('100%')
        }
        if (this.app.pushStatus.length > 0) {
          Text(this.app.pushStatus)
            .fontSize(13)
            .fontColor(this.statusColor())
            .width('100%')
        }
        Divider().color($r('app.color.line'))
        Text('预览示例数据默认关闭。打开后只显示标注为示例的数字，不连接 life，也不会当成真实持仓或消息。')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        Button('预览示例界面（不连接 life）')
          .width('100%')
          .height(46)
          .fontSize(16)
          .backgroundColor($r('app.color.ink'))
          .onClick(() => {
            controller.setPreview(true);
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

  private statusColor(): ResourceColor {
    if (this.app.pushFailed) {
      return $r('app.color.negative');
    }
    return $r('app.color.muted');
  }
}
