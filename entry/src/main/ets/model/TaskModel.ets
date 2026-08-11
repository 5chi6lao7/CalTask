export class TaskItem {
  id: string;
  title: string;
  due: string;
  listName: string;
  completed: boolean;
  color: string;
  remoteHref: string;
  remoteEtag: string;
  remoteUid: string;

  constructor(id: string, title: string, due: string, listName: string, completed: boolean, color: string,
    remoteHref: string = '', remoteEtag: string = '', remoteUid: string = '') {
    this.id = id;
    this.title = title;
    this.due = due;
    this.listName = listName;
    this.completed = completed;
    this.color = color;
    this.remoteHref = remoteHref;
    this.remoteEtag = remoteEtag;
    this.remoteUid = remoteUid;
  }
}

export function getTodayLabel(): string {
  const date: Date = new Date();
  const weekdays: string[] = ['星期日', '星期一', '星期二', '星期三', '星期四', '星期五', '星期六'];
  return `${date.getMonth() + 1}月${date.getDate()}日 · ${weekdays[date.getDay()]}`;
}
