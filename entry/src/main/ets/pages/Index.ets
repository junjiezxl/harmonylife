import { common } from '@kit.AbilityKit';
import { TAB_GOLD, TAB_INBOX, TAB_STOCK, AppModel, getApp } from '../model/AppModel';
import { controller } from '../service/Controller';
import { GoldPane } from '../view/GoldPane';
import { PairPane } from '../view/PairPane';
import { ReminderPane } from '../view/ReminderPane';
import { SettingsPane } from '../view/SettingsPane';
import { StockPane } from '../view/StockPane';

@Entry
@Component
struct Index {
  @StorageLink('app') app: AppModel = getApp();
  @StorageLink('navSerial') @Watch('followNotification') navSerial: number = 0;
  private tabsController: TabsController = new TabsController();
  private timer: number = -1;
  private booted: boolean = false;

  aboutToAppear(): void {
    AppStorage.setOrCreate('navSerial', this.navSerial);
    this.start();
  }

  onPageShow(): void {
    this.start();
    if (this.app.phase === 'main' && !this.app.preview) {
      controller.refreshInbox();
    }
  }

  aboutToDisappear(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  followNotification(): void {
    if (this.navSerial <= 0) {
      return;
    }
    this.app.tab = TAB_INBOX;
    this.app.showSettings = false;
    try {
      this.tabsController.changeIndex(TAB_INBOX);
    } catch (ignore) {
      // Tabs may not be on screen yet. The next build uses app.tab.
    }
    if (this.app.phase === 'main' && !this.app.preview) {
      controller.refreshInbox();
    }
  }

  build() {
    Column() {
      if (this.app.phase === 'boot') {
        Text('正在打开…')
          .fontSize(16)
          .fontColor($r('app.color.ink'))
          .width('100%')
          .height('100%')
          .textAlign(TextAlign.Center)
      } else if (this.app.phase === 'pair') {
        PairPane()
      } else if (this.app.showSettings) {
        SettingsPane()
      } else {
        Tabs({ barPosition: BarPosition.End, index: this.app.tab, controller: this.tabsController }) {
          TabContent() {
            GoldPane()
          }.tabBar(this.tabLabel('黄金', TAB_GOLD))

          TabContent() {
            StockPane()
          }.tabBar(this.tabLabel('股票', TAB_STOCK))

          TabContent() {
            ReminderPane()
          }.tabBar(this.tabLabel('提醒', TAB_INBOX))
        }
        .barHeight(56)
        .barMode(BarMode.Fixed)
        .onChange((index: number) => {
          this.app.tab = index;
          if (this.app.preview) {
            return;
          }
          if (index === TAB_GOLD) {
            controller.refreshGold();
          } else if (index === TAB_STOCK) {
            controller.refreshStock();
          } else if (index === TAB_INBOX) {
            controller.refreshInbox();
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
        controller.refreshInbox();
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
