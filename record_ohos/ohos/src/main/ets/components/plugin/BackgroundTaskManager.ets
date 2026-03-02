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
import { wantAgent, bundleManager } from '@kit.AbilityKit';

let globalAbilityContext: Context | undefined;

export class BackgroundTaskManagerUtil {
  private static instance: BackgroundTaskManagerUtil;
  private isBackgroundTaskRunning: boolean = false;
  private hasInitialized: boolean = false;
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

  /**
   * 申请后台任务
   */
  async initializeBackgroundTask(): Promise<boolean> {
    if (this.isBackgroundTaskRunning && this.hasInitialized) {
      console.info(`${this.TAG}: Background task is already running.`);
      return true;
    }

    const context = this.getContext();
    if (!context) {
      console.error(`${this.TAG}: Cannot initialize background task without context.`);
      return false;
    }

    try {
      console.info(`${this.TAG}: Initializing background recording task...`);
      
      // 清理可能存在的残留任务（包括其他插件申请的任务）
      await this.cleanupExistingTasks(context);

      let data: bundleManager.BundleInfo = await bundleManager.getBundleInfoForSelf(bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_HAP_MODULE | bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_ABILITY)
      if (!data) {
        console.error(`${this.TAG}: Failed to get bundle info.`);
        return false;
      }
      let myAbilityName = 'EntryAbility'; // 注意：此处为默认回退值，若模块名变更需同步更新
      if (data.hapModulesInfo && data.hapModulesInfo.length > 0) {
        const moduleInfo = data.hapModulesInfo[0];
        if (moduleInfo.abilitiesInfo && moduleInfo.abilitiesInfo.length > 0 && moduleInfo.abilitiesInfo[0].name) {
          myAbilityName = moduleInfo.abilitiesInfo[0].name;
        } else {
          console.warn(`${this.TAG}: No valid ability name found, using default.`);
        }
      } else {
        console.warn(`${this.TAG}: No hap module info found, using default ability name.`);
      }
      let wantAgentInfo: wantAgent.WantAgentInfo = {
        wants: [
          {
            bundleName: data.name,
            abilityName: myAbilityName
          }
        ],
        actionType: wantAgent.OperationType.START_ABILITY,
        requestCode: 0,
        actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
      };
      const wantAgentObj = await wantAgent.getWantAgent(wantAgentInfo);
      if (!wantAgentObj) {
        console.error(`${this.TAG}: Failed to get WantAgent.`);
        return false;
      }
      // 申请后台任务
      await backgroundTaskManager.startBackgroundRunning(
        context,
        ['audioRecording'],
        wantAgentObj
      );

      this.isBackgroundTaskRunning = true;
      this.hasInitialized = true;
      console.info(`${this.TAG}: Background recording task initialized successfully.`);
      return true;
    } catch (error) {
      const businessError = error as BusinessError;
      console.error(`${this.TAG}: Failed to initialize background task. Error: ${businessError.message}`);
      this.isBackgroundTaskRunning = false;
      this.hasInitialized = false;
      return false;
    }
  }

  /**
   * 释放后台任务
   */
  async releaseBackgroundTask(): Promise<boolean> {
    const context = this.getContext();
    if (!context) {
      console.error(`${this.TAG}: Cannot release background task without context.`);
      this.resetState();
      return false;
    }

    try {
      console.info(`${this.TAG}: Releasing background recording task...`);
      
      // 强制停止后台任务
      await backgroundTaskManager.stopBackgroundRunning(context);

      this.resetState();
      console.info(`${this.TAG}: Application background recording task released successfully.`);
      return true;
    } catch (error) {
      const businessError = error as BusinessError;
      console.warn(`${this.TAG}: Error releasing background task: ${businessError.message}`);
      this.resetState();
      return false;
    }
  }


  isTaskRunning(): boolean {
    return this.isBackgroundTaskRunning;
  }

  /**
   * 清理已存在的后台任务
   */
  private async cleanupExistingTasks(context: Context): Promise<void> {
    try {
      console.info(`${this.TAG}: Cleaning up existing background tasks...`);
      await backgroundTaskManager.stopBackgroundRunning(context);
      console.info(`${this.TAG}: Existing background tasks cleanup completed.`);
      this.isBackgroundTaskRunning = false;
    } catch (error) {
      const businessError = error as BusinessError;
      console.debug(`${this.TAG}: No existing tasks found or cleanup failed: ${businessError.message}`);
    }
  }

  /**
   * 重置所有状态
   */
  private resetState(): void {
    this.isBackgroundTaskRunning = false;
    this.hasInitialized = false;
    console.info(`${this.TAG}: Background task state reset.`);
  }

  /**
   * 检查后台任务是否可用
   */
  isBackgroundTaskAvailable(): boolean {
    return this.hasInitialized && this.isBackgroundTaskRunning;
  }

  /**
   * 获取初始化状态
   */
  isInitialized(): boolean {
    return this.hasInitialized;
  }


  async updateBackgroundTask(content: string): Promise<boolean> {
    console.info(`${this.TAG}: Update background task content: ${content}`);
    return true;
  }
}