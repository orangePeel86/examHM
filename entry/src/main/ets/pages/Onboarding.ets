import router from '@ohos.router';
import common from '@ohos.app.ability.common';
import { AppPrefs } from '../service/AppPrefs';

/**
 * 引导页：三屏讲清"这是什么 / 怎么用 / 断网也能用"。
 * 只用矢量图形拼贴，不依赖图片资源，任何分辨率都不糊。
 */
@Entry
@Component
struct Onboarding {
  @State index: number = 0;
  private controller: SwiperController = new SwiperController();

  /** 看过就不再弹：写进 Preferences，下次启动直接进主页 */
  private markDone(): void {
    const ctx: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;
    AppPrefs.markOnboarded(ctx).then(() => {
      AppStorage.setOrCreate<boolean>('onboarded', true);
    });
  }

  private next(): void {
    if (this.index < 2) {
      this.controller.showNext();
    } else {
      AppStorage.setOrCreate<boolean>('fromOnboarding', true);
      this.markDone();
      router.replaceUrl({ url: 'pages/Main' });
    }
  }

  build() {
    Column() {
      Row() {
        Text('空座雷达')
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
        Blank()
        Text('跳过')
          .fontSize(14)
          .fontColor('#C9D8F5')
          .onClick(() => {
            this.markDone();
            router.replaceUrl({ url: 'pages/Main' });
          })
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 16, bottom: 4 })

      Swiper(this.controller) {
        this.SlideOne()
        this.SlideTwo()
        this.SlideThree()
      }
      .loop(false)
      .indicator(false)
      .layoutWeight(1)
      .width('100%')
      .onChange((i: number) => {
        this.index = i;
      })

      // 进度点
      Row({ space: 6 }) {
        ForEach([0, 1, 2], (i: number) => {
          Row()
            .width(this.index === i ? 20 : 6)
            .height(6)
            .borderRadius(3)
            .backgroundColor(this.index === i ? '#FFFFFF' : '#5B86D6')
        }, (i: number) => `dot_${i}`)
      }
      .margin({ top: 8, bottom: 20 })

      Button(this.index === 2 ? '开始使用' : '下一步')
        .width('84%')
        .height(50)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor('#1F6FEB')
        .backgroundColor('#FFFFFF')
        .borderRadius(25)
        .onClick(() => {
          this.next();
        })

      Text('校园空教室自习 Agent · HarmonyOS NEXT')
        .fontSize(11)
        .fontColor('#9FBBEE')
        .margin({ top: 14, bottom: 18 })
    }
    .width('100%')
    .height('100%')
    .linearGradient({ angle: 160, colors: [['#1F6FEB', 0.0], ['#0B3C9E', 1.0]] })
  }

  @Builder
  TitleBlock(title: string, desc: string) {
    Column({ space: 10 }) {
      Text(title)
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .textAlign(TextAlign.Center)
        .padding({ left: 20, right: 20 })
      Text(desc)
        .fontSize(14)
        .lineHeight(22)
        .fontColor('#D6E3FA')
        .textAlign(TextAlign.Center)
        .padding({ left: 36, right: 36 })
    }
    .width('100%')
    .margin({ top: 28 })
  }

  /** 第一屏：雷达 + 座位格子 */
  @Builder
  SlideOne() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        Circle().width(210).height(210).fill('#1B57C4')
        Circle().width(210).height(210).fillOpacity(0).stroke('#5C8DE0').strokeWidth(1)
        Circle().width(146).height(146).fillOpacity(0).stroke('#8FB2EA').strokeWidth(1)
        Circle().width(82).height(82).fillOpacity(0).stroke('#BBD1F5').strokeWidth(1)
        Circle().width(12).height(12).fill('#FFFFFF')
        // 三个"空座"标记
        Row().width(26).height(26).borderRadius(7).backgroundColor('#FFFFFF').margin({ left: 120, top: 40 })
        Row().width(26).height(26).borderRadius(7).backgroundColor('#7FC8A9').margin({ right: 130, bottom: 60 })
        Row().width(26).height(26).borderRadius(7).backgroundColor('#F5B26B').margin({ left: 60, bottom: 96 })
      }
      .width('100%')
      .height(250)

      this.TitleBlock('一句话，找到现在能坐的教室',
        '不用翻课表、不用逐层扫楼。说"想找个安静有插座的地方坐两小时"，雷达替你查完 5 栋楼、16 间教室。')
    }
    .width('100%')
    .height('100%')
  }

  /** 第二屏：对话 + 结果卡 */
  @Builder
  SlideTwo() {
    Column() {
      Column({ space: 10 }) {
        Row() {
          Blank()
          Text('想找个安静、有插座的地方坐两小时')
            .fontSize(13)
            .fontColor('#FFFFFF')
            .padding(12)
            .backgroundColor('#1F6FEB')
            .borderRadius({ topLeft: 14, topRight: 4, bottomLeft: 14, bottomRight: 14 })
        }
        .width('100%')

        Column({ space: 8 }) {
          Row({ space: 6 }) {
            Text('3号楼 205')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor('#101828')
            Text('剩 12 座')
              .fontSize(10)
              .fontColor('#12B76A')
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .backgroundColor('#E7F8F0')
              .borderRadius(6)
            Blank()
            Text('2F')
              .fontSize(10)
              .fontColor('#8794AA')
          }
          .width('100%')
          Stack({ alignContent: Alignment.Start }) {
            Row()
              .width('100%')
              .height(5)
              .borderRadius(3)
              .backgroundColor('#EEF2F7')
            Row()
              .width('72%')
              .height(5)
              .borderRadius(3)
              .backgroundColor('#12B76A')
          }
          .width('100%')
          .height(5)
          Text('步行 260 米 · 有插座 · 安静度 5/5')
            .fontSize(11)
            .fontColor('#8794AA')
        }
        .width('100%')
        .padding(12)
        .backgroundColor('#FFFFFF')
        .borderRadius(14)
        .alignItems(HorizontalAlign.Start)

        Row({ space: 6 }) {
          Text('本地模式 · 未联网')
            .fontSize(10)
            .fontColor('#B45309')
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .backgroundColor('#FFF4E5')
            .borderRadius(8)
          Blank()
        }
        .width('100%')
      }
      .width('86%')
      .margin({ top: 34 })
      .padding(14)
      .backgroundColor('#1AFFFFFF')
      .borderRadius(18)

      this.TitleBlock('模型只翻译，数字自己算',
        '它只决定"调哪个工具、传什么参数"，教室、座位、距离全部由确定性代码算出来，所以断网也不会编造。')
    }
    .width('100%')
    .height('100%')
  }

  /** 第三屏：座位图 + 通知 */
  @Builder
  SlideThree() {
    Column() {
      Column({ space: 10 }) {
        Row() {
          Text('3号楼 205 · 座位图')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor('#101828')
          Blank()
          Text('空 12/24')
            .fontSize(11)
            .fontColor('#1F6FEB')
        }
        .width('100%')

        Grid() {
          ForEach([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24],
            (n: number) => {
              GridItem() {
                Row()
                  .width('100%')
                  .height(18)
                  .borderRadius(4)
                  .backgroundColor(n % 5 === 0 ? '#E3E8EF' : (n === 9 ? '#1F6FEB' : '#DBE9FF'))
              }
            }, (n: number) => `s_${n}`)
        }
        .columnsTemplate('1fr 1fr 1fr 1fr 1fr 1fr 1fr 1fr')
        .rowsTemplate('1fr 1fr 1fr')
        .columnsGap(5)
        .rowsGap(5)
        .width('100%')
        .height(66)
      }
      .width('86%')
      .margin({ top: 26 })
      .padding(14)
      .backgroundColor('#FFFFFF')
      .borderRadius(16)

      Row({ space: 10 }) {
        Column()
          .width(4)
          .height(34)
          .borderRadius(2)
          .backgroundColor('#F59E0B')
        Column({ space: 3 }) {
          Text('该换教室了')
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor('#101828')
          Text('最近空教室：3号楼 205，剩 12 座')
            .fontSize(11)
            .fontColor('#8794AA')
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
      }
      .width('86%')
      .margin({ top: 12 })
      .padding(12)
      .backgroundColor('#FFFFFF')
      .borderRadius(14)

      this.TitleBlock('到点提醒，也能手动选座',
        '手动也能查：按楼栋、时间、插座筛，点进去看真实布局的座位图，挑一个空位再设提醒。')
    }
    .width('100%')
    .height('100%')
  }
}
