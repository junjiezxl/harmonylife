import { CLIENT_ID_PLACEHOLDER, DEFAULT_BASE_URL, AppModel, getApp } from '../model/AppModel';
import { controller } from '../service/Controller';

@Component
export struct SettingsPane {
  @StorageLink('app') app: AppModel = getApp();
  @State reveal: boolean = false;

  build() {
    Scroll() {
      Column({ space: 12 }) {
        Row() {
          Text('返回')
            .fontSize(15)
            .fontColor($r('app.color.gold'))
            .onClick(() => {
              this.app.showSettings = false;
              this.app.notice = '';
            })
        }
        .width('100%')
        Text('设置')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.ink'))
          .width('100%')
        Text(this.app.tokenHint.length > 0 ? `已配对令牌 ${this.app.tokenHint}` : '尚未配对')
          .fontSize(14)
          .fontColor($r('app.color.muted'))
          .width('100%')
        Text('API 地址')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        TextInput({ text: this.app.baseUrlDraft, placeholder: DEFAULT_BASE_URL })
          .height(48)
          .fontSize(16)
          .backgroundColor($r('app.color.card'))
          .onChange((value: string) => {
            this.app.baseUrlDraft = value;
            this.app.notice = '';
          })
        Text('更换令牌（留空则不改）')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        TextInput({ text: this.app.tokenDraft, placeholder: '粘贴新的鸿蒙 App 令牌' })
          .type(this.reveal ? InputType.Normal : InputType.Password)
          .height(48)
          .fontSize(16)
          .backgroundColor($r('app.color.card'))
          .onChange((value: string) => {
            this.app.tokenDraft = value;
            this.app.notice = '';
          })
        Row() {
          Toggle({ type: ToggleType.Checkbox, isOn: this.reveal })
            .selectedColor($r('app.color.gold'))
            .onChange((isOn: boolean) => {
              this.reveal = isOn;
            })
          Text('显示新令牌')
            .fontSize(14)
            .fontColor($r('app.color.ink'))
            .margin({ left: 8 })
        }
        .width('100%')
        Button('保存地址和令牌')
          .width('100%')
          .height(46)
          .fontSize(16)
          .backgroundColor($r('app.color.gold'))
          .enabled(!this.app.busy)
          .onClick(() => {
            controller.saveConnection();
          })
        Text('同一内网可以改成 http://10.0.0.3:88。线上地址是 HTTPS 端口 88。应用使用系统证书校验，不会关闭校验。')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        Text(this.app.notificationStatus.length > 0 ? this.app.notificationStatus : '通知权限尚未请求')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        Text(this.app.pushStatus)
          .fontSize(13)
          .fontColor(this.statusColor())
          .width('100%')
        if (this.app.deviceId.length > 0) {
          Text(`设备 ${this.app.deviceId}`)
            .fontSize(13)
            .fontColor($r('app.color.muted'))
            .width('100%')
        }
        Button(this.app.busy ? '正在请求…' : '发送测试推送')
          .width('100%')
          .height(46)
          .fontSize(16)
          .backgroundColor($r('app.color.ink'))
          .enabled(!this.app.busy && !this.app.preview)
          .onClick(() => {
            controller.testPush();
          })
        Text(`工程里的 client_id 是占位符 ${CLIENT_ID_PLACEHOLDER}。推送要在 AppGallery Connect 开通 Push Kit，并用 DevEco 签名安装。这里没有网站密码，也没有华为密钥。`)
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        Row() {
          Text('预览示例数据（默认关闭）')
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
        Text('打开后只显示标注为示例的数据，不会当作真实持仓或推送。')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        if (this.app.notice.length > 0) {
          Text(this.app.notice)
            .fontSize(14)
            .fontColor($r('app.color.gold'))
            .width('100%')
        }
        if (this.app.pairError.length > 0) {
          Text(this.app.pairError)
            .fontSize(14)
            .fontColor($r('app.color.negative'))
            .width('100%')
        }
        Button('解除配对')
          .width('100%')
          .height(46)
          .fontSize(16)
          .backgroundColor($r('app.color.ink'))
          .onClick(() => {
            controller.unpair();
          })
        Text('解除配对只清掉本机令牌和收件箱缓存。服务器上的设备记录要在 life 里轮换令牌后才会失效。')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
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
