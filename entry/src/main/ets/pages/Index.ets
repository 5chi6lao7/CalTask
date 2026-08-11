import { Context } from '@kit.AbilityKit';
import { TaskItem } from '../model/TaskModel';
import { CalDavConfig, TaskStore } from '../service/TaskStore';
import { CardService } from '../service/CardService';
import { CalDavService } from '../service/CalDavService';

@Entry
@Component
struct Index {
  @State tasks: TaskItem[] = [];
  @State showComposer: boolean = false;
  @State showSettings: boolean = false;
  @State draftTitle: string = '';
  @State syncStatus: string = '';
  @State syncing: boolean = false;
  @State draftSyncEnabled: boolean = false;
  @State draftCalendarUrl: string = '';
  @State draftUsername: string = '';
  @State draftPassword: string = '';

  private context: Context = getContext(this);
  private config: CalDavConfig = new CalDavConfig();

  aboutToAppear(): void {
    this.reload();
    this.loadConfig();
    if (CalDavService.configured(this.config)) {
      this.syncNow();
    }
  }

  onPageShow(): void {
    this.reload();
  }

  private reload(): void {
    this.tasks = TaskStore.load(this.context);
    CardService.refreshAll(this.context, this.tasks);
  }

  private loadConfig(): void {
    this.config = TaskStore.loadCalDavConfig(this.context);
    this.draftSyncEnabled = this.config.enabled;
    this.draftCalendarUrl = this.config.calendarUrl;
    this.draftUsername = this.config.username;
    this.draftPassword = this.config.password;
  }

  private pendingCount(): number {
    return this.tasks.filter((task: TaskItem) => !task.completed).length;
  }

  private sortedTasks(): TaskItem[] {
    return this.tasks.slice().sort((left: TaskItem, right: TaskItem) => {
      if (left.completed === right.completed) {
        return 0;
      }
      return left.completed ? 1 : -1;
    });
  }

  private persist(tasks: TaskItem[]): void {
    this.tasks = tasks;
    TaskStore.save(this.context, tasks);
    CardService.refreshAll(this.context, tasks);
  }

  private async syncNow(): Promise<void> {
    if (this.syncing) {
      return;
    }
    this.config = TaskStore.loadCalDavConfig(this.context);
    if (!CalDavService.configured(this.config)) {
      this.syncStatus = '请先配置 CalDAV';
      return;
    }
    this.syncing = true;
    this.syncStatus = '同步中…';
    try {
      const tasks: TaskItem[] = await CalDavService.sync(this.context);
      this.tasks = tasks;
      CardService.refreshAll(this.context, tasks);
      this.syncStatus = '已同步';
    } catch (error) {
      this.syncStatus = '同步失败，请检查地址和账户';
    } finally {
      this.syncing = false;
    }
  }

  private toggleTask(taskId: string): void {
    let changed: TaskItem | undefined = undefined;
    const updated: TaskItem[] = this.tasks.map((task: TaskItem) => {
      if (task.id !== taskId) {
        return task;
      }
      changed = new TaskItem(task.id, task.title, task.due, '', !task.completed, '#6F7A77',
        task.remoteHref, task.remoteEtag, task.remoteUid);
      return changed;
    });
    this.persist(updated);
    if (changed !== undefined) {
      CalDavService.pushTask(this.context, changed).catch(() => this.syncStatus = 'CalDAV 回写失败');
    }
  }

  private deleteTask(taskId: string): void {
    const removed: TaskItem | undefined = this.tasks.find((task: TaskItem) => task.id === taskId);
    this.persist(this.tasks.filter((task: TaskItem) => task.id !== taskId));
    if (removed !== undefined) {
      CalDavService.deleteTask(this.context, removed).catch(() => this.syncStatus = 'CalDAV 删除失败');
    }
  }

  private addTask(): void {
    const title: string = this.draftTitle.trim();
    if (title.length === 0) {
      return;
    }
    const id: string = Date.now().toString();
    let remoteUid: string = '';
    let remoteHref: string = '';
    this.config = TaskStore.loadCalDavConfig(this.context);
    if (CalDavService.configured(this.config)) {
      remoteUid = `caltask-${id}`;
      remoteHref = CalDavService.taskUrl(this.config, remoteUid);
    }
    const task: TaskItem = new TaskItem(id, title, '', '', false, '#6F7A77', remoteHref, '', remoteUid);
    this.persist([task, ...this.tasks]);
    this.draftTitle = '';
    this.showComposer = false;
    if (remoteHref.length > 0) {
      CalDavService.pushTask(this.context, task).then(() => this.syncStatus = '已写入 CalDAV')
        .catch(() => this.syncStatus = 'CalDAV 新建失败');
    }
  }

  private openSettings(): void {
    this.loadConfig();
    this.showSettings = true;
    this.showComposer = false;
  }

  private saveSettings(): void {
    const config: CalDavConfig = new CalDavConfig();
    config.enabled = this.draftSyncEnabled;
    config.calendarUrl = this.draftCalendarUrl.trim().length > 0 ?
      CalDavService.normalizeCalendarUrl(this.draftCalendarUrl) : '';
    config.username = this.draftUsername.trim();
    config.password = this.draftPassword;
    if (config.enabled && (!/^https?:\/\//i.test(config.calendarUrl) || config.username.length === 0)) {
      this.syncStatus = '请填写完整的 CalDAV 日历 URL 和用户名';
      return;
    }
    TaskStore.saveCalDavConfig(this.context, config);
    this.config = config;
    this.showSettings = false;
    this.syncStatus = config.enabled ? '配置已保存' : 'CalDAV 已关闭';
    if (CalDavService.configured(config)) {
      this.syncNow();
    }
  }

  private clearSettings(): void {
    const empty: CalDavConfig = new CalDavConfig();
    TaskStore.saveCalDavConfig(this.context, empty);
    this.config = empty;
    this.draftSyncEnabled = false;
    this.draftCalendarUrl = '';
    this.draftUsername = '';
    this.draftPassword = '';
    this.persist(this.tasks.filter((task: TaskItem) => task.remoteHref.length === 0));
    this.showSettings = false;
    this.syncStatus = 'CalDAV 配置已清除';
  }

  @Builder
  private SettingsIcon() {
    Column({ space: 3 }) {
      Row({ space: 2 }) {
        Text('').width(6).height(1.5).backgroundColor($r('app.color.text_secondary')).borderRadius(1)
        Text('').width(4).height(4).border({ width: 1, color: $r('app.color.text_secondary') }).borderRadius(2)
        Text('').width(8).height(1.5).backgroundColor($r('app.color.text_secondary')).borderRadius(1)
      }
      Row({ space: 2 }) {
        Text('').width(10).height(1.5).backgroundColor($r('app.color.text_secondary')).borderRadius(1)
        Text('').width(4).height(4).border({ width: 1, color: $r('app.color.text_secondary') }).borderRadius(2)
        Text('').width(4).height(1.5).backgroundColor($r('app.color.text_secondary')).borderRadius(1)
      }
      Row({ space: 2 }) {
        Text('').width(3).height(1.5).backgroundColor($r('app.color.text_secondary')).borderRadius(1)
        Text('').width(4).height(4).border({ width: 1, color: $r('app.color.text_secondary') }).borderRadius(2)
        Text('').width(11).height(1.5).backgroundColor($r('app.color.text_secondary')).borderRadius(1)
      }
    }
    .width(24)
    .height(24)
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  private TaskRow(task: TaskItem) {
    Row({ space: 12 }) {
      Text(task.completed ? '✓' : '')
        .width(24).height(24).textAlign(TextAlign.Center).fontSize(15).fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.checkmark_text'))
        .backgroundColor(task.completed ? $r('app.color.completed') : $r('app.color.control_fill'))
        .border({ width: 1.5,
          color: task.completed ? $r('app.color.completed') : $r('app.color.control_border') }).borderRadius(12)
        .onClick(() => this.toggleTask(task.id))

      Text(task.title)
        .fontSize(17).fontColor(task.completed ? $r('app.color.completed') : $r('app.color.text_primary'))
        .decoration({ type: task.completed ? TextDecorationType.LineThrough : TextDecorationType.None,
          color: $r('app.color.completed') })
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
        .onClick(() => this.toggleTask(task.id))

      if (/^([01]\d|2[0-3]):[0-5]\d$/.test(task.due)) {
        Text(task.due).fontSize(13)
          .fontColor(task.completed ? $r('app.color.completed') : $r('app.color.text_secondary'))
      }

      Text('×').fontSize(20).fontColor($r('app.color.text_tertiary')).padding({ left: 5, right: 5 })
        .onClick(() => this.deleteTask(task.id))
    }
    .width('100%').height(58).padding({ left: 18, right: 12 }).backgroundColor($r('app.color.surface'))
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        Row({ space: 14 }) {
          Text('CalTask').fontSize(24).fontWeight(FontWeight.Bold).fontColor($r('app.color.text_primary'))
          Blank()
          Text(this.syncing ? '…' : '↻').fontSize(21).fontColor($r('app.color.text_secondary'))
            .onClick(() => this.syncNow())
          Stack({ alignContent: Alignment.Center }) {
            this.SettingsIcon()
          }
          .width(28)
          .height(28)
          .onClick(() => this.openSettings())
          Text(this.pendingCount().toString()).fontSize(14).fontColor($r('app.color.text_secondary'))
        }
        .width('100%').height(58).padding({ left: 20, right: 20 }).backgroundColor($r('app.color.surface'))

        if (this.syncStatus.length > 0) {
          Text(this.syncStatus).width('100%').height(24).padding({ left: 20 })
            .fontSize(11).fontColor($r('app.color.text_secondary')).backgroundColor($r('app.color.surface_muted'))
        }

        if (this.showSettings) {
          Column({ space: 9 }) {
            Row() {
              Text('CalDAV').fontSize(18).fontWeight(FontWeight.Bold).fontColor($r('app.color.text_primary'))
              Blank()
              Toggle({ type: ToggleType.Switch, isOn: this.draftSyncEnabled })
                .onChange((value: boolean) => this.draftSyncEnabled = value)
            }.width('100%')
            TextInput({ placeholder: '任务日历集合 URL', text: this.draftCalendarUrl })
              .height(40).fontColor($r('app.color.text_primary')).placeholderColor($r('app.color.text_tertiary'))
              .backgroundColor($r('app.color.surface_muted')).borderRadius(8)
              .onChange((value: string) => this.draftCalendarUrl = value)
            TextInput({ placeholder: '用户名', text: this.draftUsername })
              .height(40).fontColor($r('app.color.text_primary')).placeholderColor($r('app.color.text_tertiary'))
              .backgroundColor($r('app.color.surface_muted')).borderRadius(8)
              .onChange((value: string) => this.draftUsername = value)
            TextInput({ placeholder: '密码或应用专用密码', text: this.draftPassword })
              .type(InputType.Password).height(40).fontColor($r('app.color.text_primary'))
              .placeholderColor($r('app.color.text_tertiary'))
              .backgroundColor($r('app.color.surface_muted')).borderRadius(8)
              .onChange((value: string) => this.draftPassword = value)
            Text('请输入具体的 VTODO 任务日历 URL，而不是网站首页地址。')
              .fontSize(11).fontColor($r('app.color.text_secondary')).width('100%')
            Row({ space: 8 }) {
              Button('取消').layoutWeight(1).height(38).fontSize(13)
                .fontColor($r('app.color.button_secondary_text'))
                .backgroundColor($r('app.color.button_secondary_background'))
                .onClick(() => this.showSettings = false)
              Button('清除').layoutWeight(1).height(38).fontSize(13)
                .fontColor($r('app.color.button_secondary_text'))
                .backgroundColor($r('app.color.button_secondary_background'))
                .onClick(() => this.clearSettings())
              Button('保存并同步').layoutWeight(1.4).height(38).fontSize(13)
                .fontColor($r('app.color.button_primary_text'))
                .backgroundColor($r('app.color.button_primary_background'))
                .onClick(() => this.saveSettings())
            }.width('100%')
          }.padding(14).backgroundColor($r('app.color.surface'))
        }

        if (this.showComposer) {
          Row({ space: 8 }) {
            TextInput({ placeholder: '添加待办', text: this.draftTitle })
              .height(44).layoutWeight(1).fontColor($r('app.color.text_primary'))
              .placeholderColor($r('app.color.text_tertiary'))
              .backgroundColor($r('app.color.surface_muted')).borderRadius(8)
              .onChange((value: string) => this.draftTitle = value).onSubmit(() => this.addTask())
            Button('添加').height(44).fontColor($r('app.color.button_primary_text'))
              .backgroundColor($r('app.color.button_primary_background'))
              .onClick(() => this.addTask())
          }.padding(14).backgroundColor($r('app.color.surface'))
        }

        if (this.tasks.length === 0) {
          Text('暂无待办').fontSize(16).fontColor($r('app.color.text_tertiary')).width('100%').layoutWeight(1)
            .textAlign(TextAlign.Center)
        } else {
          List({ space: 1 }) {
            ForEach(this.sortedTasks(), (task: TaskItem) => {
              ListItem() { this.TaskRow(task) }
            }, (task: TaskItem) => `${task.id}-${task.completed}`)
          }.width('100%').layoutWeight(1).backgroundColor($r('app.color.divider'))
        }
      }.width('100%').height('100%').backgroundColor($r('app.color.page_background'))

      if (!this.showSettings) {
        Button(this.showComposer ? '×' : '+').type(ButtonType.Circle).width(54).height(54).fontSize(28)
          .fontColor($r('app.color.button_primary_text'))
          .backgroundColor($r('app.color.button_primary_background')).margin({ right: 20, bottom: 22 })
          .shadow({ radius: 10, color: $r('app.color.shadow'), offsetY: 4 })
          .onClick(() => this.showComposer = !this.showComposer)
      }
    }.width('100%').height('100%')
  }
}
