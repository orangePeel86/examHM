/**
 * 常量。答辩前务必确认 LLM_API_KEY 没有提交到 git（.gitignore 已忽略 local.properties）。
 * 生产做法：密钥从 Preferences 读取，或由服务端下发短期 token。
 */
export class Constants {
  /** OpenAI 兼容的 chat/completions 地址，可换成 DeepSeek / 通义 / 自建网关 */
  static readonly LLM_ENDPOINT: string = 'https://api.deepseek.com/chat/completions';
  static readonly LLM_MODEL: string = 'deepseek-chat';
  static readonly LLM_API_KEY: string = 'sk-REPLACE_WITH_YOUR_KEY';

  static readonly CONNECT_TIMEOUT_MS: number = 4000;
  static readonly READ_TIMEOUT_MS: number = 8000;

  static readonly REMINDER_NOTIFICATION_ID: number = 1001;
  static readonly MAX_INPUT_LENGTH: number = 200;
}
