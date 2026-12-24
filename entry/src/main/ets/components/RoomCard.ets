import router from '@ohos.router';
import { Room, RoomDetailParams } from '../model/Models';

/**
 * 教室卡片（对话结果、手动列表共用一套视觉）。
 * 空置率做成进度条 + 剩余座位大数字，让人一眼判断"能不能去"。
 */
@Component
export struct RoomCard {
  room: Room = {
    id: '', building: '', roomNo: '', floor: 0, capacity: 0,
    freeSeats: 0, hasSocket: false, hasAC: false, quietLevel: 0, distanceM: 0
  };
  /** 卡片右上角是否显示"约 3 分钟"这类步行提示 */
  showWalk: boolean = true;

  private freeRatio(): number {
    if (this.room.capacity <= 0) {
      return 0;
    }
    return this.room.freeSeats / this.room.capacity;
  }

  private ratioColor(): string {
    const r: number = this.freeRatio();
    if (r >= 0.5) {
      return '#12B76A';
    }
    if (r >= 0.25) {
      return '#F59E0B';
    }
    return '#EF4444';
  }

  build() {
    Column({ space: 10 }) {
      Row() {
        Column({ space: 4 }) {
          Row({ space: 8 }) {
            Text(`${this.room.building} ${this.room.roomNo}`)
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor('#101828')
            Text(`${this.room.floor}F`)
              .fontSize(10)
              .fontColor('#5B6B85')
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .backgroundColor('#F1F4F9')
              .borderRadius(6)
          }

          Text(`容量 ${this.room.capacity} 人 · 安静度 ${this.room.quietLevel}/5`)
            .fontSize(12)
            .fontColor('#8794AA')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Column({ space: 2 }) {
          Text(`${this.room.freeSeats}`)
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.ratioColor())
          Text('空座')
            .fontSize(10)
            .fontColor('#8794AA')
        }
        .alignItems(HorizontalAlign.End)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      // 空置率进度条（自绘，避免不同 API 版本 Progress 样式差异）
      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(6)
          .backgroundColor('#EEF2F7')
          .borderRadius(3)
        Row()
          .width(`${Math.max(this.freeRatio() * 100, 3)}%`)
          .height(6)
          .backgroundColor(this.ratioColor())
          .borderRadius(3)
      }
      .width('100%')
      .height(6)

      Row({ space: 6 }) {
        Text(this.room.hasSocket ? '插座' : '无插座')
          .fontSize(11)
          .fontColor(this.room.hasSocket ? '#1F6FEB' : '#A9B4C4')
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .backgroundColor(this.room.hasSocket ? '#EDF4FF' : '#F5F7FA')
          .borderRadius(8)
        Text(this.room.hasAC ? '空调' : '无空调')
          .fontSize(11)
          .fontColor(this.room.hasAC ? '#1F6FEB' : '#A9B4C4')
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .backgroundColor(this.room.hasAC ? '#EDF4FF' : '#F5F7FA')
          .borderRadius(8)
        if (this.showWalk) {
          Text(`步行 ${this.room.distanceM} 米`)
            .fontSize(11)
            .fontColor('#5B6B85')
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .backgroundColor('#F5F7FA')
            .borderRadius(8)
        }
        Blank()
        Text('看座位图 ›')
          .fontSize(11)
          .fontColor('#1F6FEB')
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding(14)
    .backgroundColor('#FFFFFF')
    .borderRadius(16)
    .shadow({ radius: 14, color: 'rgba(10,31,68,0.08)', offsetX: 0, offsetY: 4 })
    .onClick(() => {
      const params: RoomDetailParams = { room: this.room };
      router.pushUrl({ url: 'pages/RoomDetailPage', params: params });
    })
  }
}
