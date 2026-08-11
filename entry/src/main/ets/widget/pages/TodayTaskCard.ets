const storage: LocalStorage = new LocalStorage();

@Entry(storage)
@Component
struct TodayTaskCard {
  @LocalStorageProp('task1Id') task1Id: string = '';
  @LocalStorageProp('task1Title') task1Title: string = '';
  @LocalStorageProp('task1Due') task1Due: string = '';
  @LocalStorageProp('task1Completed') task1Completed: boolean = false;
  @LocalStorageProp('task2Id') task2Id: string = '';
  @LocalStorageProp('task2Title') task2Title: string = '';
  @LocalStorageProp('task2Due') task2Due: string = '';
  @LocalStorageProp('task2Completed') task2Completed: boolean = false;
  @LocalStorageProp('task3Id') task3Id: string = '';
  @LocalStorageProp('task3Title') task3Title: string = '';
  @LocalStorageProp('task3Due') task3Due: string = '';
  @LocalStorageProp('task3Completed') task3Completed: boolean = false;
  @LocalStorageProp('task4Id') task4Id: string = '';
  @LocalStorageProp('task4Title') task4Title: string = '';
  @LocalStorageProp('task4Due') task4Due: string = '';
  @LocalStorageProp('task4Completed') task4Completed: boolean = false;

  build() {
    Column() {
      Row() {
        Text('CalTask')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Blank()
        Text('›')
          .fontSize(18)
          .fontColor($r('app.color.text_secondary'))
      }
      .width('100%')
      .height(30)
      .padding({ left: 13, right: 13 })
      .onClick(() => {
        postCardAction(this, {
          action: 'router', abilityName: 'EntryAbility', params: { source: 'CalTaskCard' }
        });
      })

      if (this.task1Id.length > 0) {
        Row({ space: 8 }) {
        Text(this.task1Completed ? '✓' : '')
          .width(17).height(17).textAlign(TextAlign.Center).fontSize(11).fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.checkmark_text'))
          .backgroundColor(this.task1Completed ? $r('app.color.completed') : $r('app.color.control_fill'))
          .border({ width: 1,
            color: this.task1Completed ? $r('app.color.completed') : $r('app.color.control_border') }).borderRadius(9)
          .onClick(() => {
            if (this.task1Id.length > 0) {
              postCardAction(this, {
                action: 'message', params: { command: 'toggle', taskId: this.task1Id }
              });
            }
          })
        Text(this.task1Title)
          .fontSize(13)
          .fontColor(this.task1Completed ? $r('app.color.completed') : $r('app.color.text_primary'))
          .decoration({ type: this.task1Completed ? TextDecorationType.LineThrough : TextDecorationType.None,
            color: $r('app.color.completed') })
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
        Text(this.task1Due).fontSize(9).fontColor($r('app.color.text_secondary'))
        }.width('100%').height(30).padding({ left: 12, right: 12 })
      }

      if (this.task2Id.length > 0) {
        Row({ space: 8 }) {
        Text(this.task2Completed ? '✓' : '')
          .width(17).height(17).textAlign(TextAlign.Center).fontSize(11).fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.checkmark_text'))
          .backgroundColor(this.task2Completed ? $r('app.color.completed') : $r('app.color.control_fill'))
          .border({ width: 1,
            color: this.task2Completed ? $r('app.color.completed') : $r('app.color.control_border') }).borderRadius(9)
          .onClick(() => {
            if (this.task2Id.length > 0) {
              postCardAction(this, {
                action: 'message', params: { command: 'toggle', taskId: this.task2Id }
              });
            }
          })
        Text(this.task2Title)
          .fontSize(13)
          .fontColor(this.task2Completed ? $r('app.color.completed') : $r('app.color.text_primary'))
          .decoration({ type: this.task2Completed ? TextDecorationType.LineThrough : TextDecorationType.None,
            color: $r('app.color.completed') })
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
        Text(this.task2Due).fontSize(9).fontColor($r('app.color.text_secondary'))
        }.width('100%').height(30).padding({ left: 12, right: 12 })
      }

      if (this.task3Id.length > 0) {
        Row({ space: 8 }) {
        Text(this.task3Completed ? '✓' : '')
          .width(17).height(17).textAlign(TextAlign.Center).fontSize(11).fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.checkmark_text'))
          .backgroundColor(this.task3Completed ? $r('app.color.completed') : $r('app.color.control_fill'))
          .border({ width: 1,
            color: this.task3Completed ? $r('app.color.completed') : $r('app.color.control_border') }).borderRadius(9)
          .onClick(() => {
            if (this.task3Id.length > 0) {
              postCardAction(this, {
                action: 'message', params: { command: 'toggle', taskId: this.task3Id }
              });
            }
          })
        Text(this.task3Title)
          .fontSize(13)
          .fontColor(this.task3Completed ? $r('app.color.completed') : $r('app.color.text_primary'))
          .decoration({ type: this.task3Completed ? TextDecorationType.LineThrough : TextDecorationType.None,
            color: $r('app.color.completed') })
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
        Text(this.task3Due).fontSize(9).fontColor($r('app.color.text_secondary'))
        }.width('100%').height(30).padding({ left: 12, right: 12 })
      }

      if (this.task4Id.length > 0) {
        Row({ space: 8 }) {
        Text(this.task4Completed ? '✓' : '')
          .width(17).height(17).textAlign(TextAlign.Center).fontSize(11).fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.checkmark_text'))
          .backgroundColor(this.task4Completed ? $r('app.color.completed') : $r('app.color.control_fill'))
          .border({ width: 1,
            color: this.task4Completed ? $r('app.color.completed') : $r('app.color.control_border') }).borderRadius(9)
          .onClick(() => {
            if (this.task4Id.length > 0) {
              postCardAction(this, {
                action: 'message', params: { command: 'toggle', taskId: this.task4Id }
              });
            }
          })
        Text(this.task4Title)
          .fontSize(13)
          .fontColor(this.task4Completed ? $r('app.color.completed') : $r('app.color.text_primary'))
          .decoration({ type: this.task4Completed ? TextDecorationType.LineThrough : TextDecorationType.None,
            color: $r('app.color.completed') })
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
        Text(this.task4Due).fontSize(9).fontColor($r('app.color.text_secondary'))
        }.width('100%').height(30).padding({ left: 12, right: 12 })
      }
    }
    .width('100%')
    .height('100%')
    .padding({ top: 4, bottom: 4 })
    .backgroundColor($r('app.color.surface'))
  }
}
