import { clock, inboxSourceLabel } from '../common/Format';
import { AppModel, InboxRow, getApp } from '../model/AppModel';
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
          Text('推送收件箱，下拉同步')
            .fontSize(13)
            .fontColor($r('app.color.muted'))
          if (!this.app.preview && this.app.pushStatus.length > 0) {
            Text(this.app.pushStatus)
              .fontSize(12)
              .fontColor(this.statusColor())
          }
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

      Refresh({ refreshing: this.app.inboxLoading }) {
        Scroll() {
          Column({ space: 12 }) {
            if (this.app.preview) {
              Text('示例数据，不是真实推送。')
                .fontSize(13)
                .fontColor($r('app.color.warning'))
                .width('100%')
                .padding(12)
                .backgroundColor($r('app.color.gold_soft'))
                .borderRadius(12)
            }
            if (this.app.inboxError.length > 0) {
              Text(this.app.inboxError)
                .fontSize(13)
                .fontColor($r('app.color.negative'))
                .width('100%')
                .padding(12)
                .backgroundColor('#F8E6E4')
                .borderRadius(12)
            }
            if (this.app.inboxError.length > 0 && this.app.inbox.length === 0) {
              Text('没有拿到收件箱。上面的错误不是“没有消息”。')
                .fontSize(14)
                .fontColor($r('app.color.ink'))
                .width('100%')
                .padding(16)
                .backgroundColor($r('app.color.card'))
                .borderRadius(16)
            } else if (this.app.inboxEmpty) {
              Text('收件箱是空的。life 还没有发过通知。')
                .fontSize(14)
                .fontColor($r('app.color.ink'))
                .width('100%')
                .padding(16)
                .backgroundColor($r('app.color.card'))
                .borderRadius(16)
            } else if (this.app.inbox.length === 0) {
              Text(this.app.inboxLoading ? '正在同步收件箱…' : '还没有消息。下拉可以同步。')
                .fontSize(14)
                .fontColor($r('app.color.ink'))
                .width('100%')
                .padding(16)
                .backgroundColor($r('app.color.card'))
                .borderRadius(16)
            }
            ForEach(this.app.inbox, (item: InboxRow) => {
              this.inboxCard(item)
            }, (item: InboxRow) => item.id)
          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 24 })
        }
        .align(Alignment.Top)
        .width('100%')
        .layoutWeight(1)
      }
      .onRefreshing(() => {
        controller.refreshInbox();
      })
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  inboxCard(item: InboxRow) {
    Column({ space: 6 }) {
      Row() {
        Text(item.title)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.ink'))
          .layoutWeight(1)
        if (item.localOnly) {
          Text('本机')
            .fontSize(12)
            .fontColor($r('app.color.gold'))
        }
      }
      .width('100%')
      if (item.body.length > 0) {
        Text(item.body)
          .fontSize(14)
          .fontColor($r('app.color.ink'))
      }
      Text(this.metaLine(item))
        .fontSize(12)
        .fontColor($r('app.color.muted'))
      if (item.localOnly) {
        Text('这台手机收到了，服务器收件箱里还没有同一条。')
          .fontSize(12)
          .fontColor($r('app.color.muted'))
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card'))
    .borderRadius(18)
    .alignItems(HorizontalAlign.Start)
  }

  private metaLine(item: InboxRow): string {
    const parts: string[] = [];
    parts.push(inboxSourceLabel(item.source));
    const when = clock(item.createdAt);
    if (when.length > 0) {
      parts.push(when);
    }
    if (item.group.length > 0) {
      parts.push(item.group);
    }
    if (item.reminderId.length > 0) {
      parts.push(`提醒 ${item.reminderId}`);
    }
    return parts.join(' · ');
  }

  private statusColor(): ResourceColor {
    if (this.app.pushFailed) {
      return $r('app.color.negative');
    }
    return $r('app.color.muted');
  }
}
