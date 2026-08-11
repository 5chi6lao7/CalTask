import { formBindingData, FormExtensionAbility, formInfo } from '@kit.FormKit';
import { Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { TaskItem } from '../model/TaskModel';
import { TaskStore } from '../service/TaskStore';
import { CardService } from '../service/CardService';
import { CalDavService } from '../service/CalDavService';

class CardMessage {
  action: string = '';
  command: string = '';
  taskId: string = '';
}

export default class EntryFormAbility extends FormExtensionAbility {
  private syncing: boolean = false;

  private syncInBackground(formId: string): void {
    if (this.syncing || !CalDavService.configured(TaskStore.loadCalDavConfig(this.context))) {
      return;
    }
    this.syncing = true;
    CalDavService.sync(this.context).then((tasks: TaskItem[]) => {
      CardService.refreshForm(formId, tasks);
      this.syncing = false;
    }).catch(() => {
      this.syncing = false;
    });
  }

  private restoreForm(formId: string): void {
    if (formId.length === 0) {
      return;
    }
    TaskStore.addFormId(this.context, formId);
    CardService.refreshForm(formId, TaskStore.load(this.context));
    this.syncInBackground(formId);
  }

  onAddForm(want: Want): formBindingData.FormBindingData {
    const formId: string = want.parameters?.[formInfo.FormParam.IDENTITY_KEY] as string;
    TaskStore.addFormId(this.context, formId);
    const tasks: TaskItem[] = TaskStore.load(this.context);
    this.syncInBackground(formId);
    return CardService.createBinding(tasks);
  }

  onCastToNormalForm(formId: string): void {
    this.restoreForm(formId);
  }

  onUpdateForm(formId: string): void {
    this.restoreForm(formId);
  }

  onChangeFormVisibility(newStatus: Record<string, number>): void {
    Object.keys(newStatus).forEach((formId: string) => {
      if (newStatus[formId] === formInfo.VisibilityType.FORM_VISIBLE) {
        this.restoreForm(formId);
      }
    });
  }

  onFormEvent(formId: string, message: string): void {
    hilog.info(0x0000, 'CalTaskForm', `onFormEvent: ${formId}, ${message}`);
    try {
      const event: CardMessage = JSON.parse(message) as CardMessage;
      if ((event.command === 'toggle' || event.action === 'toggle') && event.taskId.length > 0) {
        const tasks: TaskItem[] = TaskStore.toggle(this.context, event.taskId);
        CardService.refreshForm(formId, tasks);
        CardService.refreshAll(this.context, tasks);
        const changed: TaskItem | undefined = tasks.find((task: TaskItem) => task.id === event.taskId);
        if (changed !== undefined) {
          CalDavService.pushTask(this.context, changed).catch(() => {});
        }
      }
    } catch (error) {
      hilog.error(0x0000, 'CalTaskForm', `onFormEvent failed: ${JSON.stringify(error)}`);
    }
  }

  onRemoveForm(formId: string): void {
    TaskStore.removeFormId(this.context, formId);
  }

  onAcquireFormState(want: Want): formInfo.FormState {
    const formId: string = want.parameters?.[formInfo.FormParam.IDENTITY_KEY] as string;
    if (formId !== undefined && formId.length > 0) {
      this.restoreForm(formId);
    }
    return formInfo.FormState.READY;
  }
}
