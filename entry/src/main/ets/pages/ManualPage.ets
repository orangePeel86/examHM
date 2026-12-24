import { Room, RoomQueryParams } from '../model/Models';
import { RoomRepository } from '../repository/RoomRepository';
import { RoomCard } from '../components/RoomCard';

/**
 * 手动页：不信任 AI 的时候自己筛。
 * 与 AI 页共用 RoomRepository 与 RoomCard，所以两条路径给出的"剩几座"永远一致。
 */
@Component
export struct ManualPage {
  @State building: string = '';
  @State needSocket: boolean = false;
  @State quietOnly: boolean = false;
  @State hours: number = 2;
  @State sortMode: number = 0; // 0 空置率 1 空位最多 2 最近
  @State rooms: Room[] = [];
  private repo: RoomRepository = RoomRepository.getInstance();

  aboutToAppear(): void {
    this.reload();
  }

  private reload(): void {
    const params: RoomQueryParams = {
      building: this.building,
      roomNo: '',
      needSocket: this.needSocket,
      quietOnly: this.quietOnly,
      hours: this.hours
    };
    const list: Room[] = this.repo.query(params);
    if (this.sortMode === 1) {
      list.sort((a: Room, b: Room) => b.freeSeats - a.freeSeats);
    } else if (this.sortMode === 2) {
      list.sort((a: Room, b: Room) => a.distanceM - b.distanceM);
    } else {
      list.sort((a: Room, b: Room) => (b.freeSeats / b.capacity) - (a.freeSeats / a.capacity));
    }
    this.rooms = list;
  }

  private onChip(key: string): void {
    if (key === 'all') {
      this.building = '';
    } else if (key === 'socket') {
      this.needSocket = !this.needSocket;
    } else if (key === 'quiet') {
      this.quietOnly = !this.quietOnly;
    } else if (key === 'h1') {
      this.hours = 1;
    } else if (key === 'h2') {
      this.hours = 2;
    } else if (key === 'h3') {
      this.hours = 3;
    } else if (key.startsWith('bld:')) {
      this.building = key.substring(4);
    }
    this.reload();
  }

  private totalFree(): number {
    let n: number = 0;
    for (const r of this.rooms) {
      n += r.freeSeats;
    }
    return n;
  }

  private nearest(): number {
    if (this.rooms.length === 0) {
      return 0;
    }
    let d: number = this.rooms[0].distanceM;
    for (const r of this.rooms) {
      if (r.distanceM < d) {
        d = r.distanceM;
      }
    }
    return d;
  }

  private sortLabel(): string {
    if (this.sortMode === 1) {
      return '按空位最多 ⇅';
    }
    if (this.sortMode === 2) {
      return '按距离最近 ⇅';
    }
    return '按空置率 ⇅';
  }

  private clock(): string {
    const now: Date = new Date();
    const min: number = now.getMinutes();
    return `${now.getHours()}:${min < 10 ? '0' : ''}${min}`;
  }

  build() {
    Column() {
      this.Header()

      Scroll() {
        Column({ space: 14 }) {
          this.BuildingChips()
          this.ConditionRow()

          Row() {
            Text(`符合条件 ${this.rooms.length} 间`)
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor('#101828')
            Blank()
            Text(this.sortLabel())
              .fontSize(12)
              .fontColor('#1F6FEB')
              .onClick(() => {
                this.sortMode = (this.sortMode + 1) % 3;
                this.reload();
              })
          }
          .width('100%')
          .padding({ left: 4, right: 4 })

          if (this.rooms.length === 0) {
            this.EmptyState()
          } else {
            ForEach(this.rooms, (room: Room) => {
              RoomCard({ room: room })
            }, (room: Room) => room.id)
          }

          Text('数据为教学 Mock：占用率 = f(教室, 楼层, 当前小时)，同一小时内多次刷新结果稳定；19:00 后按晚自习满座处理。')
            .fontSize(11)
            .lineHeight(17)
            .fontColor('#9AA5B4')
            .width('100%')
            .padding({ top: 4, bottom: 12 })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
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
    if (kind === 'rooms') {
      return `${this.rooms.length}`;
    }
    if (kind === 'free') {
      return `${this.totalFree()}`;
    }
    return `${this.nearest()}`;
  }

  private statLabel(kind: string): string {
    if (kind === 'rooms') {
      return '间可坐';
    }
    if (kind === 'free') {
      return '个空位';
    }
    return '米最近';
  }

  private isActive(key: string): boolean {
    if (key === 'all') {
      return this.building === '';
    }
    if (key.startsWith('bld:')) {
      return this.building === key.substring(4);
    }
    if (key === 'socket') {
      return this.needSocket;
    }
    if (key === 'quiet') {
      return this.quietOnly;
    }
    if (key === 'h1') {
      return this.hours === 1;
    }
    if (key === 'h2') {
      return this.hours === 2;
    }
    if (key === 'h3') {
      return this.hours === 3;
    }
    return false;
  }

  @Builder
  Header() {
    Column({ space: 14 }) {
      Row() {
        Column({ space: 3 }) {
          Text('找教室')
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
          Text(`现在 ${this.clock()} · 教学楼实时空位`)
            .fontSize(12)
            .fontColor('#CFE0FB')
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
        Text(this.hours === 1 ? '1 小时' : (this.hours === 2 ? '2 小时' : '3 小时'))
          .fontSize(12)
          .fontColor('#FFFFFF')
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .backgroundColor('#26FFFFFF')
          .borderRadius(12)
      }
      .width('100%')

      Row() {
        this.Stat('rooms')
        Divider().vertical(true).height(26).color('#33FFFFFF')
        this.Stat('free')
        Divider().vertical(true).height(26).color('#33FFFFFF')
        this.Stat('near')
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 20, bottom: 20 })
    .linearGradient({ angle: 150, colors: [['#1F6FEB', 0.0], ['#0B4FD1', 1.0]] })
    .borderRadius({ bottomLeft: 24, bottomRight: 24 })
  }

  @Builder
  Stat(kind: string) {
    Column({ space: 3 }) {
      Text(this.statValue(kind))
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
      Text(this.statLabel(kind))
        .fontSize(11)
        .fontColor('#CFE0FB')
    }
    .alignItems(HorizontalAlign.Center)
    .layoutWeight(1)
  }

  @Builder
  BuildingChips() {
    Column({ space: 8 }) {
      Text('楼栋')
        .fontSize(12)
        .fontColor('#8794AA')
        .width('100%')
      Scroll() {
        Row({ space: 6 }) {
          this.Chip('全部', 'all')
          ForEach(this.repo.buildings(), (b: string) => {
            this.Chip(b, `bld:${b}`)
          }, (b: string) => `b_${b}`)
        }
        .constraintSize({ minWidth: '100%' })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
      .height(34)
    }
    .width('100%')
  }

  @Builder
  ConditionRow() {
    Column({ space: 8 }) {
      Text('条件')
        .fontSize(12)
        .fontColor('#8794AA')
        .width('100%')
      Scroll() {
        Row({ space: 6 }) {
          this.Chip('有插座', 'socket')
          this.Chip('要安静', 'quiet')
          this.Chip('1 小时', 'h1')
          this.Chip('2 小时', 'h2')
          this.Chip('3 小时', 'h3')
        }
        .width('100%')
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
      .height(34)
    }
    .width('100%')
  }

  @Builder
  Chip(label: string, key: string) {
    Text(label)
      .fontSize(12)
      .fontColor(this.isActive(key) ? '#FFFFFF' : '#5B6B85')
      .fontWeight(this.isActive(key) ? FontWeight.Medium : FontWeight.Normal)
      .padding({ left: 10, right: 10, top: 7, bottom: 7 })
      .backgroundColor(this.isActive(key) ? '#1F6FEB' : '#FFFFFF')
      .borderRadius(15)
      .border({ width: this.isActive(key) ? 0 : 1, color: '#E3E9F2' })
      .maxLines(1)
      .onClick(() => {
        this.onChip(key);
      })
  }

  @Builder
  EmptyState() {
    Column({ space: 10 }) {
      Stack({ alignContent: Alignment.Center }) {
        Circle().width(74).height(74).fill('#EEF3FB')
        Text('0')
          .fontSize(26)
          .fontWeight(FontWeight.Bold)
          .fontColor('#B4C6E0')
      }
      Text('这个条件下没有空教室')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor('#5B6B85')
      Text('试试放宽楼栋、去掉"必须有插座"，或者去图书馆')
        .fontSize(12)
        .fontColor('#8794AA')
        .textAlign(TextAlign.Center)
      Button('重置条件')
        .height(38)
        .fontSize(13)
        .fontColor('#1F6FEB')
        .backgroundColor('#EDF4FF')
        .borderRadius(19)
        .margin({ top: 4 })
        .onClick(() => {
          this.building = '';
          this.needSocket = false;
          this.quietOnly = false;
          this.hours = 2;
          this.reload();
        })
    }
    .width('100%')
    .padding({ top: 40, bottom: 40 })
  }
}
