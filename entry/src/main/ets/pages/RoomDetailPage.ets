import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { Room, RoomDetailParams, Seat, SeatMap } from '../model/Models';
import { RoomRepository } from '../repository/RoomRepository';
import { NotificationService } from '../service/NotificationService';
import { ReminderStore } from '../service/ReminderStore';
import { ReservationStore } from '../service/ReservationStore';
import { Logger } from '../common/Logger';
import { SeatGrid } from '../components/SeatGrid';

/**
 * 教室座位图页。
 * 座位布局不是装饰：空位数与列表卡片上的"剩 N 座"来自同一个占用率函数，
 * 点一个空位能看它靠窗还是靠走道、有没有插座，并直接设"45 分钟后换教室"的提醒。
 */
@Entry
@Component
struct RoomDetailPage {
  @State room: Room = {
    id: '', building: '', roomNo: '', floor: 0, capacity: 0,
    freeSeats: 0, hasSocket: false, hasAC: false, quietLevel: 0, distanceM: 0
  };
  @State map: SeatMap = { roomId: '', rows: 0, cols: 8, seats: [], freeCount: 0 };
  @State selectedId: string = '';
  @State selectedLabel: string = '';
  @State setting: boolean = false;
  @State reminderText: string = '';
  @StorageLink('reminderVersion') reminderVersion: number = 0;

  aboutToAppear(): void {
    const params: RoomDetailParams = router.getParams() as RoomDetailParams;
    if (params !== undefined && params.room !== undefined) {
      this.room = params.room;
    }
    const map: SeatMap | null = RoomRepository.getInstance().seatsOf(this.room.id);
    if (map !== null) {
      this.map = map;
    }
  }

  build() {
    Column() {
      this.Header()

      Scroll() {
        Column({ space: 14 }) {
          this.SeatCard()
          this.InfoCard()
          this.ActionArea()
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 14, bottom: 20 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F4F6FA')
  }

  @Builder
  Header() {
    Column({ space: 12 }) {
      Row({ space: 10 }) {
        Text('‹')
          .fontSize(26)
          .fontColor('#FFFFFF')
          .width(28)
          .onClick(() => {
            router.back();
          })
        Column({ space: 3 }) {
          Text(`${this.room.building} ${this.room.roomNo}`)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
          Text(`${this.room.floor} 层 · 容量 ${this.room.capacity} 人 · 步行 ${this.room.distanceM} 米`)
            .fontSize(11)
            .fontColor('#CFE0FB')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text(`空 ${this.map.freeCount}`)
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor('#0B4FD1')
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .backgroundColor('#FFFFFF')
          .borderRadius(14)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: 6 }) {
        this.Tag(this.room.hasSocket ? '有插座' : '无插座', this.room.hasSocket)
        this.Tag(this.room.hasAC ? '有空调' : '无空调', this.room.hasAC)
        this.Tag(`安静 ${this.room.quietLevel}/5`, this.room.quietLevel >= 4)
        Blank()
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 14, bottom: 18 })
    .linearGradient({ angle: 150, colors: [['#1F6FEB', 0.0], ['#0B4FD1', 1.0]] })
    .borderRadius({ bottomLeft: 24, bottomRight: 24 })
  }

  @Builder
  Tag(text: string, on: boolean) {
    Text(text)
      .fontSize(11)
      .fontColor(on ? '#FFFFFF' : '#CFE0FB')
      .padding({ left: 9, right: 9, top: 4, bottom: 4 })
      .backgroundColor(on ? '#33FFFFFF' : '#1AFFFFFF')
      .borderRadius(10)
  }

  @Builder
  SeatCard() {
    Column({ space: 12 }) {
      Row() {
        Text('座位图')
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor('#101828')
        Blank()
        Text(`${this.map.rows} 排 × ${this.map.cols} 列`)
          .fontSize(11)
          .fontColor('#8794AA')
      }
      .width('100%')

      Row() {
        Text('讲 台')
          .fontSize(10)
          .fontColor('#8794AA')
      }
      .width('100%')
      .height(24)
      .justifyContent(FlexAlign.Center)
      .backgroundColor('#F1F4F9')
      .borderRadius(8)

      SeatGrid({
        seats: this.map.seats,
        cols: this.map.cols,
        selectedId: this.selectedId,
        onSelect: (seat: Seat) => {
          if (seat.mine) {
            promptAction.showToast({ message: '这是你已经占下的座位', duration: 1500 });
            return;
          }
          this.selectedId = seat.id;
          const socket: string = seat.hasSocket ? '有插座' : '无插座';
          const near: string = seat.nearWindow ? '靠窗' : '靠走道';
          this.selectedLabel = `第 ${seat.row} 排 第 ${seat.col} 列 · ${near} · ${socket}`;
        }
      })

      Row({ space: 14 }) {
        this.Legend('#DBE9FF', '可坐')
        this.Legend('#E3E8EF', '已占用')
        this.Legend('#1F6FEB', '我选的')
        this.Legend('#0E7A5F', '我的座')
        Row({ space: 4 }) {
          Circle().width(5).height(5).fill('#F59E0B')
          Text('插座')
            .fontSize(10)
            .fontColor('#8794AA')
        }
      }
      .width('100%')
      .margin({ top: 2 })
    }
    .width('100%')
    .padding(14)
    .backgroundColor('#FFFFFF')
    .borderRadius(16)
  }

  @Builder
  Legend(color: string, label: string) {
    Row({ space: 5 }) {
      Row()
        .width(12)
        .height(12)
        .borderRadius(4)
        .backgroundColor(color)
      Text(label)
        .fontSize(10)
        .fontColor('#8794AA')
    }
  }

  @Builder
  InfoCard() {
    Column({ space: 10 }) {
      Row() {
        Text(this.selectedId.length > 0 ? '已选座位' : '还没选座')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#101828')
        Blank()
        if (this.selectedId.length > 0) {
          Text('清除')
            .fontSize(11)
            .fontColor('#8794AA')
            .onClick(() => {
              this.selectedId = '';
              this.selectedLabel = '';
            })
        }
      }
      .width('100%')

      Text(this.selectedId.length > 0 ? this.selectedLabel
        : '点上面任意浅蓝色座位，可以看到它靠窗还是靠走道、有没有插座。')
        .fontSize(12)
        .lineHeight(19)
        .fontColor(this.selectedId.length > 0 ? '#1F6FEB' : '#8794AA')
        .width('100%')

      if (this.reminderText.length > 0) {
        Row({ space: 8 }) {
          Text('●')
            .fontSize(8)
            .fontColor('#F59E0B')
          Text(this.reminderText)
            .fontSize(12)
            .fontColor('#B45309')
            .layoutWeight(1)
        }
        .width('100%')
        .padding(10)
        .backgroundColor('#FFF4E5')
        .borderRadius(10)
      }
    }
    .width('100%')
    .padding(14)
    .backgroundColor('#FFFFFF')
    .borderRadius(16)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  ActionArea() {
    Row({ space: 10 }) {
      Button(this.selectedId.length > 0 ? '占下这个座 · 提醒 45 分钟' : '就坐这里 · 提醒 45 分钟')
        .layoutWeight(1)
        .height(48)
        .fontSize(15)
        .fontColor('#FFFFFF')
        .backgroundColor(this.setting ? '#9DBAEA' : '#1F6FEB')
        .borderRadius(24)
        .enabled(!this.setting)
        .onClick(() => {
          this.setReminder();
        })

      Button('换一间')
        .height(48)
        .width(96)
        .fontSize(14)
        .fontColor('#1F6FEB')
        .backgroundColor('#EDF4FF')
        .borderRadius(24)
        .onClick(() => {
          router.back();
        })
    }
    .width('100%')
    .margin({ top: 2 })
  }

  /** 从座位 id（3-302-R2C5）里取「2-5」 */
  private seatCode(): string {
    const rMark: number = this.selectedId.indexOf('R', this.selectedId.indexOf('-R'));
    const cMark: number = this.selectedId.indexOf('C', rMark);
    if (rMark < 0 || cMark < 0) {
      return this.selectedId;
    }
    return `${this.selectedId.substring(rMark + 1, cMark)}-${this.selectedId.substring(cMark + 1)}`;
  }

  /** 占座后立刻重算座位图与剩座，不用退出页面 */
  private refreshMap(): void {
    const map: SeatMap | null = RoomRepository.getInstance().seatsOf(this.room.id);
    if (map === null) {
      return;
    }
    this.map = map;
    this.room = {
      id: this.room.id, building: this.room.building, roomNo: this.room.roomNo,
      floor: this.room.floor, capacity: this.room.capacity, freeSeats: map.freeCount,
      hasSocket: this.room.hasSocket, hasAC: this.room.hasAC,
      quietLevel: this.room.quietLevel, distanceM: this.room.distanceM
    };
  }

  private async setReminder(): Promise<void> {
    if (this.setting) {
      return;
    }
    this.setting = true;
    const label: string = `${this.room.building} ${this.room.roomNo}`;
    const seatCode: string = this.selectedId.length > 0 ? this.seatCode() : '';
    const note: string = seatCode.length > 0 ? `占座 · 已占 ${seatCode} 号座` : '未指定座位';
    try {
      if (seatCode.length > 0) {
        ReservationStore.add(this.room.id, this.selectedId, `${label} ${seatCode}`);
        this.refreshMap();
        this.selectedId = '';
        this.selectedLabel = '';
      }
      const ok: boolean = await NotificationService.scheduleReminder(45, [this.room]);
      if (ok) {
        ReminderStore.removeByLabel(label);
        ReminderStore.add(label, 45, note);
        this.reminderVersion = this.reminderVersion + 1;
        this.reminderText = seatCode.length > 0
          ? `已占住 ${label} 的 ${seatCode} 号座（深绿那格），45 分钟后提醒你换教室`
          : `已设置 ${label} 的 45 分钟提醒，可在「我的」里取消`;
        promptAction.showToast({ message: '已设置 45 分钟提醒', duration: 1800 });
      } else {
        this.reminderText = '通知权限未开启：到「设置 > 通知 > 空座雷达」打开后再试';
        promptAction.showToast({ message: '通知权限未开启', duration: 2000 });
      }
    } catch (err) {
      Logger.error('RoomDetailPage', `设置提醒失败：${JSON.stringify(err)}`);
      promptAction.showToast({ message: '设置失败，请重试', duration: 1800 });
    } finally {
      this.setting = false;
    }
  }
}
