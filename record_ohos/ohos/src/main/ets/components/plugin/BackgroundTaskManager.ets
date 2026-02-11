/*
 * Copyright (C) 2025 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */
import { BusinessError } from '@kit.BasicServicesKit';
import { Context } from '@kit.AbilityKit';
import backgroundTaskManager from '@ohos.resourceschedule.backgroundTaskManager';


let globalAbilityContext: Context | undefined;

export class BackgroundTaskManagerUtil {
  private static instance: BackgroundTaskManagerUtil;
  private isBackgroundTaskRunning: boolean = false;
  private readonly TAG = 'BackgroundTaskManagerUtil';

  static getInstance(): BackgroundTaskManagerUtil {
    if (!BackgroundTaskManagerUtil.instance) {
      BackgroundTaskManagerUtil.instance = new BackgroundTaskManagerUtil();
    }
    return BackgroundTaskManagerUtil.instance;
  }


  static setContext(context: Context) {
    globalAbilityContext = context;
  }


  private getContext(): Context | null {
    const context = globalAbilityContext;
    if (!context) {
      console.error(`${this.TAG}: Ability context is not available.`);
    }
    return context || null;
  }

  async requestBackgroundTask(): Promise<boolean> {
    const context = this.getContext();
    if (!context) {
      console.error(`${this.TAG}: Cannot request background task without context.`);
      return false;
    }

    try {
      await backgroundTaskManager.startBackgroundRunning(
        context,
        ['audioRecording'],
        undefined
      );

      this.isBackgroundTaskRunning = true;
      console.info(`${this.TAG}: Background task started successfully.`);
      return true;
    } catch (error) {
      const businessError = error as BusinessError;
      console.error(`${this.TAG}: Failed to start background task. Error: ${businessError.message}`);
      return false;
    }
  }


  async stopBackgroundTask(): Promise<boolean> {
    if (!this.isBackgroundTaskRunning) {
      console.warn(`${this.TAG}: Background task is not running.`);
      return true;
    }

    const context = this.getContext();
    if (!context) {
      console.error(`${this.TAG}: Cannot stop background task without context.`);
      return false;
    }

    try {
      await backgroundTaskManager.stopBackgroundRunning(context);

      this.isBackgroundTaskRunning = false;
      console.info(`${this.TAG}: Background task stopped successfully.`);
      return true;
    } catch (error) {
      const businessError = error as BusinessError;
      console.error(`${this.TAG}: Failed to stop background task. Error: ${businessError.message}`);
      return false;
    }
  }


  isTaskRunning(): boolean {
    return this.isBackgroundTaskRunning;
  }


  async updateBackgroundTask(content: string): Promise<boolean> {
    console.info(`${this.TAG}: Update background task content: ${content}`);
    return true;
  }
}