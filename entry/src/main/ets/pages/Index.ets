import { AgentEngine } from '../agent/AgentEngine';
import { AgentResult, ChatMessage, Role, Room } from '../model/Models';
import { Constants } from '../common/Constants';
import { Logger } from '../common/Logger';
import { RoomCard } from '../components/RoomCard';

let messageSeq: number = 0;

function nextMessageId(): string {
  messageSeq++;
  return `m_${Date.now()}_${messageSeq}`;
}

/**
 * AI 助手页（Tab 1）。
 * 状态：messages 用 @State 管数组增删；单条消息内部变化交给 @Observed ChatMessage + @ObjectLink，
 * 避免"占位气泡更新"导致整页重建；在线/本地模式用 AppStorage + @StorageLink。
 */
@Component
export struct Index {
  @State messages: ChatMessage[] = [];
  @State inputText: string = '';
  @State sending: boolean = false;
  @StorageLink('isLocalMode') isLocalMode: boolean = false;
  @StorageLink('lastSource') lastSource: string = '';
  private listScroller: Scroller = new Scroller();
  private inputCtl: TextInputController = new TextInputController();
  private suggestions: string[] = [
    '现在想找人少的教室自习两小时，最好有插座',
    '3 号楼有没有安静的空教室',
    '45 分钟后提醒我换教室'
  ];

  aboutToAppear(): void {
    AppStorage.setOrCreate<boolean>('isLocalMode', false);
    AppStorage.setOrCreate<number>('reminderVersion', 0);
    AppStorage.setOrCreate<string>('lastSource', '');
    this.messages.push(new ChatMessage(
      nextMessageId(),
      Role.AGENT,
      '下午好，我是空座雷达。说一句话就行，剩下的查课表、算距离、排空置我来。\n懒得说也可以直接切到「找教室」自己筛。'
    ));
  }

  build() {
    Column() {
      this.HeaderArea()

      List({ space: 12, scroller: this.listScroller }) {
        ForEach(this.messages, (item: ChatMessage) => {
          ListItem() {
            MessageItem({ msg: item })
          }
        }, (item: ChatMessage) => item.id)
      }
      .layoutWeight(1)
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 6 })
      .scrollBar(BarState.Off)
      .cachedCount(4)

      this.SuggestionRow()
      this.InputArea()
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F4F6FA')
  }

  @Builder
  HeaderArea() {
    Column({ space: 8 }) {
      Row() {
        Column({ space: 4 }) {
          Text('空座雷达')
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
          Text('说一句，就知道现在去哪自习')
            .fontSize(12)
            .fontColor('#CFE0FB')
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
        Text(this.badgeText())
          .fontSize(11)
          .fontColor(this.badgeText() === '在线' ? '#DCEBFF' : '#B45309')
          .padding({ left: 9, right: 9, top: 4, bottom: 4 })
          .backgroundColor(this.badgeText() === '在线' ? '#26FFFFFF' : '#FFF4E5')
          .borderRadius(10)
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 18, bottom: 18 })
    .linearGradient({ angle: 150, colors: [['#1F6FEB', 0.0], ['#0B4FD1', 1.0]] })
    .borderRadius({ bottomLeft: 24, bottomRight: 24 })
  }

  @Builder
  SuggestionRow() {
    Scroll() {
      Row({ space: 8 }) {
        ForEach(this.suggestions, (text: string) => {
          Text(text)
            .fontSize(11)
            .fontColor('#5B6B85')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .padding({ left: 12, right: 12, top: 7, bottom: 7 })
            .backgroundColor('#FFFFFF')
            .borderRadius(14)
            .border({ width: 1, color: '#E3E9F2' })
            .onClick(() => {
              this.inputText = text;
              this.send();
            })
        }, (text: string) => text)
      }
      .padding({ left: 16, right: 16, top: 2, bottom: 2 })
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
    .height(40)
  }

  @Builder
  InputArea() {
    Row({ space: 10 }) {
      TextInput({ text: this.inputText, placeholder: '想找什么样的教室？', controller: this.inputCtl })
        .layoutWeight(1)
        .height(46)
        .maxLength(Constants.MAX_INPUT_LENGTH)
        .backgroundColor('#FFFFFF')
        .borderRadius(23)
        .padding({ left: 16, right: 16 })
        .fontSize(14)
        .onChange((value: string) => {
          this.inputText = value;
        })
        .onSubmit(() => {
          this.send();
        })

      Button('发送')
        .height(46)
        .width(74)
        .fontSize(15)
        .backgroundColor(this.canSend() ? '#1F6FEB' : '#C9D3E3')
        .enabled(this.canSend())
        .onClick(() => {
          this.send();
        })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 10, bottom: 16 })
    .backgroundColor('#F4F6FA')
  }

  private canSend(): boolean {
    return this.inputText.trim().length > 0 && !this.sending;
  }

  private async send(): Promise<void> {
    const raw: string = this.inputText.trim();
    if (raw.length === 0 || this.sending) {
      return;
    }
    const text: string = raw.length > Constants.MAX_INPUT_LENGTH
      ? raw.substring(0, Constants.MAX_INPUT_LENGTH)
      : raw;

    this.messages.push(new ChatMessage(nextMessageId(), Role.USER, text));
    this.inputText = '';
    try {
      this.inputCtl.stopEditing();
    } catch (e) {
    }
    this.sending = true;

    const placeholder: ChatMessage = new ChatMessage(nextMessageId(), Role.AGENT, '', [], true);
    this.messages.push(placeholder);
    this.scrollToBottom();

    try {
      const result: AgentResult = await AgentEngine.run(text, this.isLocalMode);
      placeholder.text = result.answer;
      placeholder.rooms = result.rooms;
      placeholder.loading = false;
      this.lastSource = result.source;
    } catch (err) {
      Logger.error('Index', `发送失败：${JSON.stringify(err)}`);
      placeholder.text = '网络和本地兜底都出了点问题，请再说一次。';
      placeholder.loading = false;
    } finally {
      this.sending = false;
      this.scrollToBottom();
    }
  }

  private hasRealKey(): boolean {
    const k: string = Constants.LLM_API_KEY;
    return k.length > 12 && k.indexOf('REPLACE') < 0;
  }

  /** 顶部胶囊只说真话：没接模型 / 手动本地 / 本次降级 / 在线 */
  private badgeText(): string {
    if (!this.hasRealKey()) {
      return '未接模型 · 本地';
    }
    if (this.isLocalMode) {
      return '本地模式';
    }
    if (this.lastSource === 'local') {
      return '本次降级 · 本地';
    }
    return '在线';
  }

  private scrollToBottom(): void {
    setTimeout(() => {
      this.listScroller.scrollEdge(Edge.Bottom);
    }, 80);
  }
}

@Component
struct MessageItem {
  @ObjectLink msg: ChatMessage;

  build() {
    if (this.msg.role === Role.USER) {
      Row() {
        Blank()
        Text(this.msg.text)
          .fontSize(15)
          .fontColor(Color.White)
          .padding(12)
          .backgroundColor('#1F6FEB')
          .borderRadius({ topLeft: 14, topRight: 4, bottomLeft: 14, bottomRight: 14 })
          .constraintSize({ maxWidth: '78%' })
      }
      .width('100%')
    } else {
      Column({ space: 10 }) {
        if (this.msg.loading) {
          Row({ space: 8 }) {
            LoadingProgress()
              .width(18)
              .height(18)
              .color('#1F6FEB')
            Text('正在查课表和教室占用…')
              .fontSize(14)
              .fontColor('#6B7280')
          }
          .width('100%')
          .padding(12)
          .backgroundColor('#FFFFFF')
          .borderRadius(14)
        } else {
          Text(this.msg.text)
            .fontSize(15)
            .lineHeight(24)
            .fontColor('#101828')
            .padding(14)
            .backgroundColor('#FFFFFF')
            .borderRadius({ topLeft: 4, topRight: 14, bottomLeft: 14, bottomRight: 14 })
            .width('100%')

          if (this.msg.rooms.length > 0) {
            ForEach(this.msg.rooms, (room: Room) => {
              RoomCard({ room: room })
            }, (room: Room) => `${this.msg.id}_${room.id}`)
          }
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }
}
