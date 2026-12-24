import { Seat } from '../model/Models';

/**
 * 教室座位图：8 列网格，每格一个座位。
 * 颜色语义与市面选座产品一致：浅蓝=可坐、灰=已占、深蓝=我选的、右上小点=有插座。
 */
@Component
export struct SeatGrid {
  @Prop seats: Seat[] = [];
  @Prop cols: number = 8;
  @Prop selectedId: string = '';
  onSelect: (seat: Seat) => void = () => {
  };

  private template(): string {
    let t: string = '';
    for (let i = 0; i < this.cols; i++) {
      t += i === 0 ? '1fr' : ' 1fr';
    }
    return t;
  }

  private keyOf(seat: Seat): string {
    return `${seat.id}-${seat.mine ? 'm' : 'f'}-${seat.id === this.selectedId ? 's' : 'o'}`;
  }

  private seatNo(seat: Seat): string {
    return `${seat.row}-${seat.col}`;
  }

  private fill(seat: Seat): string {
    if (seat.mine) {
      return '#0E7A5F';
    }
    if (seat.occupied) {
      return '#E3E8EF';
    }
    return seat.id === this.selectedId ? '#1F6FEB' : '#DBE9FF';
  }

  private textColor(seat: Seat): string {
    if (seat.mine) {
      return '#FFFFFF';
    }
    if (seat.occupied) {
      return '#B4BECD';
    }
    return seat.id === this.selectedId ? '#FFFFFF' : '#1F4E9C';
  }

  build() {
    Grid() {
      ForEach(this.seats, (seat: Seat) => {
        GridItem() {
          Stack({ alignContent: Alignment.TopEnd }) {
            Text(this.seatNo(seat))
              .fontSize(9)
              .fontColor(this.textColor(seat))
              .width('100%')
              .height('100%')
              .textAlign(TextAlign.Center)
            if (seat.hasSocket && !seat.occupied && !seat.mine) {
              Circle()
                .width(5)
                .height(5)
                .fill(seat.id === this.selectedId ? '#FFFFFF' : '#F59E0B')
                .margin({ top: 4, right: 4 })
            }
          }
          .width('100%')
          .height(34)
          .backgroundColor(this.fill(seat))
          .borderRadius(7)
          .border({
            width: seat.id === this.selectedId ? 0 : 1,
            color: seat.occupied ? '#DCE3EC' : '#B9D2FA'
          })
          .onClick(() => {
            if (!seat.occupied && !seat.mine) {
              this.onSelect(seat);
            }
          })
        }
      }, (seat: Seat) => this.keyOf(seat))
    }
    .columnsTemplate(this.template())
    .columnsGap(7)
    .rowsGap(7)
    .width('100%')
  }
}
