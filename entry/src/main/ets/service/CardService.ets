import { formBindingData, formProvider } from '@kit.FormKit';
import { Context } from '@kit.AbilityKit';
import { TaskItem } from '../model/TaskModel';
import { TaskStore } from './TaskStore';

export class TodayCardData {
  task1Id: string = '';
  task1Title: string = '';
  task1Due: string = '';
  task1Completed: boolean = false;
  task2Id: string = '';
  task2Title: string = '';
  task2Due: string = '';
  task2Completed: boolean = false;
  task3Id: string = '';
  task3Title: string = '';
  task3Due: string = '';
  task3Completed: boolean = false;
  task4Id: string = '';
  task4Title: string = '';
  task4Due: string = '';
  task4Completed: boolean = false;
}

export class CardService {
  private static displayTime(value: string): string {
    return /^([01]\d|2[0-3]):[0-5]\d$/.test(value) ? value : '';
  }

  private static sorted(tasks: TaskItem[]): TaskItem[] {
    return tasks.slice().sort((left: TaskItem, right: TaskItem) => {
      if (left.completed === right.completed) {
        return 0;
      }
      return left.completed ? 1 : -1;
    });
  }

  static createData(tasks: TaskItem[]): TodayCardData {
    const visible: TaskItem[] = CardService.sorted(tasks).slice(0, 4);
    const data: TodayCardData = new TodayCardData();
    if (visible.length > 0) {
      data.task1Id = visible[0].id; data.task1Title = visible[0].title;
      data.task1Due = CardService.displayTime(visible[0].due);
      data.task1Completed = visible[0].completed;
    }
    if (visible.length > 1) {
      data.task2Id = visible[1].id; data.task2Title = visible[1].title;
      data.task2Due = CardService.displayTime(visible[1].due);
      data.task2Completed = visible[1].completed;
    }
    if (visible.length > 2) {
      data.task3Id = visible[2].id; data.task3Title = visible[2].title;
      data.task3Due = CardService.displayTime(visible[2].due);
      data.task3Completed = visible[2].completed;
    }
    if (visible.length > 3) {
      data.task4Id = visible[3].id; data.task4Title = visible[3].title;
      data.task4Due = CardService.displayTime(visible[3].due);
      data.task4Completed = visible[3].completed;
    }
    return data;
  }

  static createBinding(tasks: TaskItem[]): formBindingData.FormBindingData {
    return formBindingData.createFormBindingData(CardService.createData(tasks));
  }

  static refreshForm(formId: string, tasks: TaskItem[]): void {
    formProvider.updateForm(formId, CardService.createBinding(tasks)).then(() => {}).catch(() => {});
  }

  static refreshAll(context: Context, tasks: TaskItem[]): void {
    TaskStore.loadFormIds(context).forEach((formId: string) => CardService.refreshForm(formId, tasks));
  }
}
