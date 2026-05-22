import { UIAbility } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';

export default class EntryAbility extends UIAbility {
  async onWindowStageCreate(windowStage: window.WindowStage): Promise<void> {
    windowStage.loadContent('pages/Index', (err) => {
      if (err) {
        console.error(`EntryAbility loadContent failed: ${JSON.stringify(err)}`);
        return;
      }
      console.info('EntryAbility loadContent succeeded');
    });
  }
}
