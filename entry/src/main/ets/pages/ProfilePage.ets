import promptAction from '@ohos.promptAction';
import { ReminderRecord, Reservation } from '../model/Models';
import { ReminderStore } from '../service/ReminderStore';
import { ReservationStore } from '../service/ReservationStore';
import { NotificationService } from '../service/NotificationService';
import { Logger } from '../common/Logger';
import { Constants } from '../common/Constants';

/**
 * 我的：提醒台账 + 运行模式 + 关于。
 * 提醒记录放在 ReminderStore（内存台账），通过 AppStorage 的 reminderVersion 触发刷新。
 */
@Component
export struct ProfilePage {
  @StorageLink('reminderVersion') @Watch('onVersionChange') reminderVersion: number = 0;
  @StorageLink('isLocalMode') isLocalMode: boolean = false;
  @StorageLink('lastSource') lastSource: string = '';
  @StorageLink('reservationVersion') @Watch('onVersionChange') rsvVersion: number = 0;
  @State records: ReminderRecord[] = [];
  @State seats: Reservation[] = [];

  aboutToAppear(): void {
    this.refresh();
  }

  /** 占座/提醒一变就重算，切回本页不再显示旧数据 */
  private onVersionChange(): void {
    this.refresh();
  }

  private refresh(): void {
    this.records = ReminderStore.list().slice(0);
    this.seats = ReservationStore.list().slice(0);
  }

  private cancelSeat(roomId: string): void {
    const roomLabel: string = ReservationStore.roomLabelOf(roomId);
    ReservationStore.remove(roomId);
    if (roomLabel.length > 0) {
      ReminderStore.removeByLabel(roomLabel);
    }
    this.rsvVersion = this.rsvVersion + 1;
    this.refresh();
    promptAction.showToast({ message: '已取消这间教室的占座', duration: 1500 });
  }

  /** 3-302-R2C5 -> 2-5 */
  private seatCode(seatId: string): string {
    const rMark: number = seatId.indexOf('R', seatId.indexOf('-R'));
    const cMark: number = seatId.indexOf('C', rMark);
    if (rMark < 0 || cMark < 0) {
      return seatId;
    }
    return `${seatId.substring(rMark + 1, cMark)}-${seatId.substring(cMark + 1)}`;
  }

  private async testNotify(): Promise<void> {
    const ok: boolean = await NotificationService.requestPermission();
    promptAction.showToast({
      message: ok ? '通知已开启' : '通知未开启，可到系统设置里打开',
      duration: 2000
    });
  }

  private cancel(id: string): void {
    let label: string = '';
    const all: ReminderRecord[] = ReminderStore.list();
    for (let i = 0; i < all.length; i++) {
      if (all[i].id === id) {
        label = all[i].roomLabel;
      }
    }
    ReminderStore.remove(id);
    if (label.length > 0) {
      ReservationStore.removeByLabelPrefix(label);
    }
    this.reminderVersion = this.reminderVersion + 1;
    this.refresh();
    NotificationService.cancelReminder().then(() => {
      Logger.info('Profile', '提醒已取消');
    }).catch((err: Object) => {
      Logger.warn('Profile', `取消失败：${JSON.stringify(err)}`);
    });
    promptAction.showToast({ message: '已取消该提醒', duration: 1500 });
  }

  private hasRealKey(): boolean {
    const k: string = Constants.LLM_API_KEY;
    return k.length > 12 && k.indexOf('REPLACE') < 0;
  }

  private modeText(): string {
    if (this.isLocalMode) {
      return '当前：本地模式（手动开启，不请求云端）';
    }
    if (!this.hasRealKey()) {
      return '当前：本地模式（未配置 API Key，走规则规划器）';
    }
    if (this.lastSource === 'local') {
      return '当前：在线模式（本次已降级）';
    }
    return '当前：在线模式（LLM function calling）';
  }

  build() {
    Column() {
      Column({ space: 16 }) {
        Row({ space: 14 }) {
          Stack({ alignContent: Alignment.Center }) {
            Circle().width(54).height(54).fill('#33FFFFFF')
            Text('雷')
              .fontSize(22)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
          }
          Column({ space: 4 }) {
            Text('校园自习档案')
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
            Text(this.modeText())
              .fontSize(12)
              .fontColor('#CFE0FB')
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
        }
        .width('100%')

        Row() {
          this.Stat('pending')
          this.Stat('buildings')
          this.Stat('rooms')
        }
        .width('100%')
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 22, bottom: 20 })
      .linearGradient({ angle: 150, colors: [['#1F6FEB', 0.0], ['#0B4FD1', 1.0]] })
      .borderRadius({ bottomLeft: 24, bottomRight: 24 })

      Scroll() {
        Column({ space: 12 }) {
          Row() {
            Text('我的提醒')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor('#101828')
            Blank()
            if (this.records.length > 0) {
              Text('全部清空')
                .fontSize(12)
                .fontColor('#8794AA')
                .onClick(() => {
                  ReminderStore.clear();
                  this.reminderVersion = this.reminderVersion + 1;
                  this.refresh();
                })
            }
          }
          .width('100%')
          .padding({ left: 4, top: 6 })

          if (this.records.length === 0) {
            Column({ space: 8 }) {
              Text('还没有提醒')
                .fontSize(14)
                .fontColor('#5B6B85')
              Text('在教室里点"选座并提醒"，或者对助手说"45 分钟后提醒我换教室"')
                .fontSize(12)
                .fontColor('#8794AA')
                .textAlign(TextAlign.Center)
            }
            .width('100%')
            .padding({ top: 30, bottom: 30 })
            .backgroundColor('#FFFFFF')
            .borderRadius(16)
          } else {
            ForEach(this.records, (item: ReminderRecord) => {
              Row({ space: 12 }) {
                Column()
                  .width(4)
                  .height(38)
                  .borderRadius(2)
                  .backgroundColor('#F59E0B')
                Column({ space: 4 }) {
                  Text(item.roomLabel)
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor('#101828')
                  Text(item.note.indexOf('已占') >= 0 ? item.note : `${item.minutes} 分钟后 · ${item.note}`)
                    .fontSize(11)
                    .fontColor('#8794AA')
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                Text('取消')
                  .fontSize(12)
                  .fontColor('#1F6FEB')
                  .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                  .backgroundColor('#EDF4FF')
                  .borderRadius(12)
                  .onClick(() => {
                    this.cancel(item.id);
                  })
              }
              .width('100%')
              .padding(14)
              .backgroundColor('#FFFFFF')
              .borderRadius(16)
            }, (item: ReminderRecord) => item.id)
          }

          Row() {
            Text('我的占座')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor('#101828')
            Blank()
            if (this.seats.length > 0) {
              Text('全部取消')
                .fontSize(12)
                .fontColor('#8794AA')
                .onClick(() => {
                  ReservationStore.clear();
                  this.rsvVersion = this.rsvVersion + 1;
                  this.refresh();
                })
            }
          }
          .width('100%')
          .padding({ left: 4, top: 10 })

          if (this.seats.length === 0) {
            Column({ space: 8 }) {
              Text('还没有占座')
                .fontSize(14)
                .fontColor('#5B6B85')
              Text('对助手说"约302"，或在座位图里点一个空位占下，这里会列出你占的具体座位')
                .fontSize(12)
                .fontColor('#8794AA')
                .textAlign(TextAlign.Center)
            }
            .width('100%')
            .padding({ top: 26, bottom: 26 })
            .backgroundColor('#FFFFFF')
            .borderRadius(16)
          } else {
            ForEach(this.seats, (item: Reservation) => {
              Row({ space: 12 }) {
                Column()
                  .width(4)
                  .height(38)
                  .borderRadius(2)
                  .backgroundColor('#0E7A5F')
                Column({ space: 4 }) {
                  Text(item.label)
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor('#101828')
                  Text(`座位 ${this.seatCode(item.seatId)} · 已登记到本地（重启不丢）`)
                    .fontSize(11)
                    .fontColor('#8794AA')
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                Text('取消')
                  .fontSize(12)
                  .fontColor('#1F6FEB')
                  .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                  .backgroundColor('#EDF4FF')
                  .borderRadius(12)
                  .onClick(() => {
                    this.cancelSeat(item.roomId);
                  })
              }
              .width('100%')
              .padding(14)
              .backgroundColor('#FFFFFF')
              .borderRadius(16)
            }, (item: Reservation) => item.roomId)
          }

          Text('设置')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor('#101828')
            .width('100%')
            .padding({ left: 4, top: 10 })

          Column() {
            Row() {
              Column({ space: 3 }) {
                Text('强制本地模式')
                  .fontSize(14)
                  .fontColor('#101828')
                Text('断网演示用：不请求云端，直接走规则规划器')
                  .fontSize(11)
                  .fontColor('#8794AA')
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Toggle({ type: ToggleType.Switch, isOn: this.isLocalMode })
                .selectedColor('#1F6FEB')
                .onChange((on: boolean) => {
                  this.isLocalMode = on;
                })
            }
            .width('100%')
            .padding(14)

            Divider().color('#F1F4F9')

            Row() {
              Text('测试通知权限')
                .fontSize(14)
                .fontColor('#101828')
              Blank()
              Text('去申请')
                .fontSize(12)
                .fontColor('#1F6FEB')
                .onClick(() => {
                  this.testNotify();
                })
            }
            .width('100%')
            .padding(14)
          }
          .width('100%')
          .backgroundColor('#FFFFFF')
          .borderRadius(16)

          Column({ space: 6 }) {
            Text('关于')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor('#101828')
              .width('100%')
            Text('空座雷达 SeatRadar v1.0.0 · HarmonyOS NEXT · ArkTS')
              .fontSize(11)
              .fontColor('#8794AA')
              .width('100%')
            Text('占用数据为教学 Mock，接口抽象为 IRoomDataSource，接真实门禁/教务只换实现。')
              .fontSize(11)
              .lineHeight(17)
              .fontColor('#9AA5B4')
              .width('100%')
          }
          .width('100%')
          .padding(14)
          .backgroundColor('#FFFFFF')
          .borderRadius(16)
          .margin({ bottom: 16 })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 12 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F4F6FA')
  }

  private statValue(kind: string): string {
    if (kind === 'pending') {
      return `${this.records.length}`;
    }
    if (kind === 'buildings') {
      return `${this.seats.length}`;
    }
    return '16';
  }

  private statLabel(kind: string): string {
    if (kind === 'pending') {
      return '待提醒';
    }
    if (kind === 'buildings') {
      return '已占座';
    }
    return '间教室';
  }

  @Builder
  Stat(kind: string) {
    Column({ space: 3 }) {
      Text(this.statValue(kind))
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
      Text(this.statLabel(kind))
        .fontSize(11)
        .fontColor('#CFE0FB')
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Center)
  }
}
