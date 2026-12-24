import { Index } from './Index';
import { ManualPage } from './ManualPage';
import { ProfilePage } from './ProfilePage';
import { ReminderStore } from '../service/ReminderStore';

/**
 * 主框架：底部三个 Tab —— AI 助手 / 找教室（手动）/ 我的。
 * 底栏是自己画的，不用 Tabs 的 tabBar：tabBar 里的 @Builder 只在首帧求值，
 * 状态变了不会重绘，会出现"页面切了但高亮不动"的问题。
 */
@Entry
@Component
struct Main {
  @State current: number = 0;
  @StorageLink('reminderVersion') reminderVersion: number = 0;
  private controller: TabsController = new TabsController();

  aboutToAppear(): void {
    AppStorage.setOrCreate<number>('reminderVersion', ReminderStore.count());
  }

  private switchTo(i: number): void {
    if (this.current === i) {
      return;
    }
    this.current = i;
    this.controller.changeIndex(i);
  }

  build() {
    Column() {
      Tabs({ barPosition: BarPosition.End, index: this.current, controller: this.controller }) {
        TabContent() {
          Index()
        }

        TabContent() {
          ManualPage()
        }

        TabContent() {
          ProfilePage()
        }
      }
      .barHeight(0)
      .barMode(BarMode.Fixed)
      .scrollable(false)
      .animationDuration(200)
      .layoutWeight(1)
      .width('100%')
      .onChange((index: number) => {
        this.current = index;
      })

      this.BottomBar()
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FFFFFF')
  }

  @Builder
  BottomBar() {
    Row() {
      this.BarItem(0, '助手')
      this.BarItem(1, '找教室')
      this.BarItem(2, '我的')
    }
    .width('100%')
    .height(58)
    .backgroundColor('#FFFFFF')
    .border({ width: { top: 0.5 }, color: '#EDF0F5' })
  }

  @Builder
  BarItem(index: number, label: string) {
    Column({ space: 3 }) {
      Stack({ alignContent: Alignment.TopEnd }) {
        if (index === 0) {
          Stack({ alignContent: Alignment.Center }) {
            Circle()
              .width(18)
              .height(18)
              .fillOpacity(0)
              .stroke(this.current === index ? '#1F6FEB' : '#9AA5B4')
              .strokeWidth(1.6)
            Circle()
              .width(6)
              .height(6)
              .fill(this.current === index ? '#1F6FEB' : '#9AA5B4')
          }
          .width(22)
          .height(22)
        } else if (index === 1) {
          Column({ space: 2 }) {
            Row().width(18).height(4).borderRadius(2)
              .backgroundColor(this.current === index ? '#1F6FEB' : '#9AA5B4')
            Row().width(18).height(4).borderRadius(2)
              .backgroundColor(this.current === index ? '#1F6FEB' : '#9AA5B4')
            Row().width(18).height(4).borderRadius(2)
              .backgroundColor(this.current === index ? '#1F6FEB' : '#9AA5B4')
          }
          .width(22)
          .height(22)
          .justifyContent(FlexAlign.Center)
        } else {
          Stack({ alignContent: Alignment.Center }) {
            Circle()
              .width(16)
              .height(16)
              .fillOpacity(0)
              .stroke(this.current === index ? '#1F6FEB' : '#9AA5B4')
              .strokeWidth(1.6)
            Row()
              .width(22)
              .height(10)
              .borderRadius({ topLeft: 10, topRight: 10, bottomLeft: 6, bottomRight: 6 })
              .border({
                width: 1.6,
                color: this.current === index ? '#1F6FEB' : '#9AA5B4'
              })
              .margin({ top: 18 })
          }
          .width(22)
          .height(24)
        }

        if (index === 2 && this.reminderVersion > 0) {
          Circle()
            .width(7)
            .height(7)
            .fill('#F59E0B')
        }
      }
      .width(24)
      .height(24)

      Text(label)
        .fontSize(11)
        .fontColor(this.current === index ? '#1F6FEB' : '#9AA5B4')
        .fontWeight(this.current === index ? FontWeight.Medium : FontWeight.Normal)
    }
    .layoutWeight(1)
    .height(58)
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.switchTo(index);
    })
  }
}
