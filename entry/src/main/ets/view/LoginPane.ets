import { AppModel, getApp } from '../model/AppModel';
import { controller } from '../service/Controller';

@Component
export struct LoginPane {
  @StorageLink('app') app: AppModel = getApp();

  build() {
    Scroll() {
      Column({ space: 14 }) {
        Text('登录 life')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.ink'))
          .width('100%')
        Text('使用 life 网站的同一套账号。默认连接 https://life.36xt.com:88，只读查看黄金、股票和提醒。')
          .fontSize(14)
          .fontColor($r('app.color.muted'))
          .width('100%')
        if (this.app.setupRequired) {
          Text('网站还没有管理员账号。请先在电脑上打开 life 完成初始化，再回到这里登录。')
            .fontSize(14)
            .fontColor($r('app.color.warning'))
            .width('100%')
        }
        Text('服务器地址')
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
        Text('用户名')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        TextInput({ text: this.app.usernameDraft, placeholder: 'life 用户名' })
          .height(48)
          .fontSize(16)
          .backgroundColor($r('app.color.card'))
          .onChange((value: string) => {
            this.app.usernameDraft = value;
          })
        Text('密码')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        TextInput({ text: this.app.passwordDraft, placeholder: '密码不会保存在手机里' })
          .type(InputType.Password)
          .height(48)
          .fontSize(16)
          .backgroundColor($r('app.color.card'))
          .onChange((value: string) => {
            this.app.passwordDraft = value;
          })
        Row() {
          Toggle({ type: ToggleType.Checkbox, isOn: this.app.rememberMe })
            .selectedColor($r('app.color.gold'))
            .onChange((isOn: boolean) => {
              this.app.rememberMe = isOn;
            })
          Text('记住登录')
            .fontSize(14)
            .fontColor($r('app.color.ink'))
            .margin({ left: 8 })
        }
        .width('100%')
        Button(this.app.busy ? '正在登录…' : '登录')
          .width('100%')
          .height(46)
          .fontSize(16)
          .backgroundColor($r('app.color.gold'))
          .enabled(!this.app.busy)
          .onClick(() => {
            controller.login();
          })
        if (this.app.loginError.length > 0) {
          Text(this.app.loginError)
            .fontSize(14)
            .fontColor($r('app.color.negative'))
            .width('100%')
        }
        Divider().color($r('app.color.line'))
        Text('没有账号时可以只看界面。预览默认关闭，打开后全是标注过的示例数据。')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        Button('预览示例界面')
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
}
