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
import {
  AbilityAware,
  AbilityPluginBinding,
  FlutterPlugin,
  FlutterPluginBinding,
  MethodChannel,
} from '@ohos/flutter_ohos';
import common from '@ohos.app.ability.common';
import { MethodCallHandlerImpl } from './MethodCallHandlerImpl';
import PermissionManager from '../permission/PermissionManager';
import { BackgroundTaskManagerUtil } from './BackgroundTaskManager';

export default class RecordOhosPlugin implements FlutterPlugin, AbilityAware {
  private readonly TAG: string = 'RecordOhosPlugin';
  private readonly MESSAGES_CHANNEL = 'com.llfbandit.record/messages';
  private channel: MethodChannel | null = null;
  private methodCallHandler: MethodCallHandlerImpl | null = null;
  private permissionManager: PermissionManager;
  private abilityBinding: AbilityPluginBinding | null = null;
  private backgroundTaskManager: BackgroundTaskManagerUtil;

  constructor() {
    this.permissionManager = new PermissionManager();
    this.backgroundTaskManager = BackgroundTaskManagerUtil.getInstance();
  }

  /**
   * 应用关闭时释放后台任务
   */
  private async releaseApplicationBackgroundTask(): Promise<void> {
    try {
      console.info(`${this.TAG}: Starting to release application background recording task...`);
      const result = await this.backgroundTaskManager.releaseBackgroundTask();
      if (result) {
        console.info(`${this.TAG}: Application background recording task released successfully.`);
      } else {
        console.warn(`${this.TAG}: Failed to release application background recording task.`);
      }
    } catch (error) {
      console.error(`${this.TAG}: Error releasing application background task: ${JSON.stringify(error)}`);
    }
  }

  getUniqueClassName(): string {
    return "RecordOhosPlugin"
  }

  onAttachedToEngine(binding: FlutterPluginBinding): void {
    this.channel = new MethodChannel(binding.getBinaryMessenger(), this.MESSAGES_CHANNEL);
    this.methodCallHandler = new MethodCallHandlerImpl(binding.getBinaryMessenger(), this.permissionManager);
    this.channel.setMethodCallHandler(this.methodCallHandler);
  }

  async onDetachedFromEngine(binding: FlutterPluginBinding): Promise<void> {
    console.info(`${this.TAG}: Detaching from engine, cleaning up resources...`);
    
    // 确保释放后台任务（如果有）
    await this.releaseApplicationBackgroundTask()
    
    if (this.methodCallHandler != null) {
      await this.methodCallHandler.dispose()
      this.methodCallHandler = null;
    }
    
    if (this.channel != null) {
      this.channel.setMethodCallHandler(null);
      this.channel = null;
    }
  }

  onAttachedToAbility(binding: AbilityPluginBinding): void {
    this.abilityBinding = binding;
    this.permissionManager.setUIAbility(this.abilityBinding.getAbility());
    const context = this.abilityBinding.getAbility().context as common.Context;
    BackgroundTaskManagerUtil.setContext(context);
  }

  onDetachedFromAbility(): void {
    console.info(`${this.TAG}: Detaching from ability, performing final cleanup...`);
    this.permissionManager.setUIAbility(null);
  }
}