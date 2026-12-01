import { AppModel, ReminderRow, getApp } from '../model/AppModel';
import { controller } from '../service/Controller';

@Component
export struct ReminderPane {
  @StorageLink('app') app: AppModel = getApp();

  build() {
    Column() {
      Row() {
        Column({ space: 4 }) {
          Text('提醒')
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.ink'))
          Text('待办和到期，每 30 秒更新')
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
      .padding({ left: 16, right: 16, top: 16, bottom: 8 })

      Row({ space: 8 }) {
        this.filterChip('待办', 'pending')
        this.filterChip('全部', 'all')
        this.filterChip('已完成', 'done')
      }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 8 })

      Refresh({ refreshing: this.app.reminderLoading }) {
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
            if (this.app.reminderError.length > 0) {
              Text(this.app.reminderError)
                .fontSize(13)
                .fontColor($r('app.color.negative'))
                .width('100%')
                .padding(12)
                .backgroundColor('#F8E6E4')
                .borderRadius(12)
            }
            Row() {
              this.countBox('待办', this.app.pendingCount)
              this.countBox('今天', this.app.dueTodayCount)
              this.countBox('逾期', this.app.overdueCount)
            }
            .width('100%')
            if (this.app.remindersEmpty) {
              Text('这个筛选下没有提醒。')
                .fontSize(14)
                .fontColor($r('app.color.ink'))
                .width('100%')
                .padding(16)
                .backgroundColor($r('app.color.card'))
                .borderRadius(16)
            }
            ForEach(this.app.reminders, (item: ReminderRow) => {
              this.reminderCard(item)
            }, (item: ReminderRow) => `${item.id}`)
          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 24 })
        }
        .align(Alignment.Top)
        .width('100%')
        .layoutWeight(1)
      }
      .onRefreshing(() => {
        controller.refreshReminders();
      })
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  filterChip(label: string, value: string) {
    Text(label)
      .fontSize(14)
      .fontColor(this.app.reminderFilter === value ? $r('app.color.card') : $r('app.color.ink'))
      .backgroundColor(this.app.reminderFilter === value ? $r('app.color.gold') : $r('app.color.card'))
      .borderRadius(14)
      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
      .onClick(() => {
        controller.setReminderFilter(value);
      })
  }

  @Builder
  countBox(label: string, value: string) {
    Column({ space: 4 }) {
      Text(value)
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .fontColor(label === '逾期' ? $r('app.color.negative') : $r('app.color.ink'))
      Text(label)
        .fontSize(12)
        .fontColor($r('app.color.muted'))
    }
    .layoutWeight(1)
    .padding(12)
    .backgroundColor($r('app.color.card'))
    .borderRadius(16)
  }

  @Builder
  reminderCard(item: ReminderRow) {
    Column({ space: 6 }) {
      Row() {
        Text(item.title)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.ink'))
          .layoutWeight(1)
        if (item.tone === 'overdue') {
          Text('逾期')
            .fontSize(12)
            .fontColor($r('app.color.negative'))
        } else if (item.tone === 'today') {
          Text('今天')
            .fontSize(12)
            .fontColor($r('app.color.warning'))
        }
      }
      .width('100%')
      if (item.description.length > 0) {
        Text(item.description)
          .fontSize(14)
          .fontColor($r('app.color.ink'))
      }
      Text(item.dueText)
        .fontSize(13)
        .fontColor(item.tone === 'overdue' ? $r('app.color.negative') : $r('app.color.muted'))
      Text(`${item.priority}优先级 · ${item.category} · ${item.source}`)
        .fontSize(12)
        .fontColor($r('app.color.muted'))
    }
    .width('100%')
    .padding(16)
    .backgroundColor(this.reminderBackground(item.tone))
    .borderRadius(18)
    .alignItems(HorizontalAlign.Start)
  }

  private reminderBackground(tone: string): ResourceColor {
    if (tone === 'overdue') {
      return '#F8E6E4';
    }
    if (tone === 'today') {
      return $r('app.color.gold_soft');
    }
    return $r('app.color.card');
  }
}
