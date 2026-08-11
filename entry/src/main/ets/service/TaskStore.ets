import { preferences } from '@kit.ArkData';
import { Context } from '@kit.AbilityKit';
import { TaskItem } from '../model/TaskModel';

const STORE_OPTIONS: preferences.Options = {
  name: 'caltask_store',
  storageType: preferences.StorageType.GSKV
};
const TASKS_KEY: string = 'tasks_json';
const FORM_IDS_KEY: string = 'form_ids';
const CALDAV_CONFIG_KEY: string = 'caldav_config';

export class CalDavConfig {
  enabled: boolean = false;
  calendarUrl: string = '';
  username: string = '';
  password: string = '';
}

export class TaskStore {
  private static open(context: Context): preferences.Preferences {
    try {
      preferences.removePreferencesFromCacheSync(context, STORE_OPTIONS);
    } catch (error) {
    }
    return preferences.getPreferencesSync(context, STORE_OPTIONS);
  }

  private static defaults(): TaskItem[] {
    return [
      new TaskItem('sample-1', '整理本周工作计划', '09:30', '工作', false, '#E26A3F'),
      new TaskItem('sample-2', '回复重要邮件', '今天', '收件箱', false, '#2878D0'),
      new TaskItem('sample-3', '连接 CalDAV 账户', '18:00', '个人', false, '#008577')
    ];
  }

  static load(context: Context): TaskItem[] {
    const store: preferences.Preferences = TaskStore.open(context);
    const value: preferences.ValueType = store.getSync(TASKS_KEY, '');
    if (typeof value !== 'string' || value.length === 0) {
      const initialTasks: TaskItem[] = TaskStore.defaults();
      TaskStore.save(context, initialTasks);
      return initialTasks;
    }

    try {
      const tasks: TaskItem[] = JSON.parse(value) as TaskItem[];
      return tasks.map((task: TaskItem) => new TaskItem(task.id, task.title, task.due, task.listName,
        task.completed, task.color, task.remoteHref ?? '', task.remoteEtag ?? '', task.remoteUid ?? ''));
    } catch (error) {
      const fallbackTasks: TaskItem[] = TaskStore.defaults();
      TaskStore.save(context, fallbackTasks);
      return fallbackTasks;
    }
  }

  static save(context: Context, tasks: TaskItem[]): void {
    const store: preferences.Preferences = TaskStore.open(context);
    store.putSync(TASKS_KEY, JSON.stringify(tasks));
    store.flushSync();
  }

  static toggle(context: Context, taskId: string): TaskItem[] {
    const tasks: TaskItem[] = TaskStore.load(context);
    const updated: TaskItem[] = tasks.map((task: TaskItem) => {
      if (task.id !== taskId) {
        return task;
      }
      return new TaskItem(task.id, task.title, task.due, task.listName, !task.completed, task.color,
        task.remoteHref, task.remoteEtag, task.remoteUid);
    });
    TaskStore.save(context, updated);
    return updated;
  }

  static addFormId(context: Context, formId: string): void {
    if (formId.length === 0) {
      return;
    }
    const ids: string[] = TaskStore.loadFormIds(context);
    if (!ids.includes(formId)) {
      ids.push(formId);
      const store: preferences.Preferences = TaskStore.open(context);
      store.putSync(FORM_IDS_KEY, ids);
      store.flushSync();
    }
  }

  static removeFormId(context: Context, formId: string): void {
    const ids: string[] = TaskStore.loadFormIds(context).filter((id: string) => id !== formId);
    const store: preferences.Preferences = TaskStore.open(context);
    store.putSync(FORM_IDS_KEY, ids);
    store.flushSync();
  }

  static loadFormIds(context: Context): string[] {
    const store: preferences.Preferences = TaskStore.open(context);
    const value: preferences.ValueType = store.getSync(FORM_IDS_KEY, new Array<string>());
    return value as string[];
  }

  static loadCalDavConfig(context: Context): CalDavConfig {
    const store: preferences.Preferences = TaskStore.open(context);
    const value: preferences.ValueType = store.getSync(CALDAV_CONFIG_KEY, '');
    if (typeof value !== 'string' || value.length === 0) {
      return new CalDavConfig();
    }
    try {
      return JSON.parse(value) as CalDavConfig;
    } catch (error) {
      return new CalDavConfig();
    }
  }

  static saveCalDavConfig(context: Context, config: CalDavConfig): void {
    const store: preferences.Preferences = TaskStore.open(context);
    store.putSync(CALDAV_CONFIG_KEY, JSON.stringify(config));
    store.flushSync();
  }
}
