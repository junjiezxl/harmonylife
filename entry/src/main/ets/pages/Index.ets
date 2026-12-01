import { common } from '@kit.AbilityKit';
import { AppModel, getApp } from '../model/AppModel';
import { controller } from '../service/Controller';
import { AssistantPane } from '../view/AssistantPane';
import { GoldPane } from '../view/GoldPane';
import { LoginPane } from '../view/LoginPane';
import { ReminderPane } from '../view/ReminderPane';
import { SettingsPane } from '../view/SettingsPane';
import { StockPane } from '../view/StockPane';

@Entry
@Component
struct Index {
  @StorageLink('app') app: AppModel = getApp();
  private timer: number = -1;
  private booted: boolean = false;

  aboutToAppear(): void {
    this.start();
  }

  onPageShow(): void {
    this.start();
    if (this.app.phase === 'main' && !this.app.preview) {
      controller.refreshReminders();
    }
  }

  aboutToDisappear(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  build() {
    Column() {
      if (this.app.phase === 'boot') {
        Text('正在连接 life…')
          .fontSize(16)
          .fontColor($r('app.color.ink'))
          .width('100%')
          .height('100%')
          .textAlign(TextAlign.Center)
      } else if (this.app.phase === 'login') {
        LoginPane()
      } else if (this.app.showSettings) {
        SettingsPane()
      } else {
        Tabs({ barPosition: BarPosition.End, index: this.app.tab }) {
          TabContent() {
            GoldPane()
          }.tabBar(this.tabLabel('黄金', 0))

          TabContent() {
            StockPane()
          }.tabBar(this.tabLabel('股票', 1))

          TabContent() {
            ReminderPane()
          }.tabBar(this.tabLabel('提醒', 2))

          TabContent() {
            AssistantPane()
          }.tabBar(this.tabLabel('消息', 3))
        }
        .barHeight(56)
        .barMode(BarMode.Fixed)
        .onChange((index: number) => {
          this.app.tab = index;
          if (this.app.preview) {
            return;
          }
          if (index === 0) {
            controller.refreshGold();
          } else if (index === 1) {
            controller.refreshStock();
          } else if (index === 2) {
            controller.refreshReminders();
          }
        })
        .width('100%')
        .layoutWeight(1)
        .backgroundColor($r('app.color.page_bg'))
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_bg'))
  }

  @Builder
  tabLabel(title: string, index: number) {
    Column() {
      Text(title)
        .fontSize(15)
        .fontWeight(this.app.tab === index ? FontWeight.Medium : FontWeight.Normal)
        .fontColor(this.app.tab === index ? $r('app.color.gold') : $r('app.color.muted'))
    }
    .width('100%')
    .height(56)
    .justifyContent(FlexAlign.Center)
  }

  private start(): void {
    const context = this.abilityContext();
    if (context !== null) {
      controller.setContext(context);
    }
    if (this.booted || context === null) {
      return;
    }
    this.booted = true;
    controller.boot();
    this.timer = setInterval(() => {
      if (this.app.phase === 'main' && !this.app.preview) {
        controller.refreshReminders();
      }
    }, 30000);
  }

  private abilityContext(): common.UIAbilityContext | null {
    const host = this.getUIContext().getHostContext();
    if (host === null || host === undefined) {
      return null;
    }
    return host as common.UIAbilityContext;
  }
}
