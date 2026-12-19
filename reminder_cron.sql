-- 邮件提醒定时任务配置（在 Supabase SQL Editor 执行）

-- 1. 启用必要扩展
CREATE EXTENSION IF NOT EXISTS pg_cron;
CREATE EXTENSION IF NOT EXISTS pg_net;

-- 2. 给 pg_cron 授权
GRANT USAGE ON SCHEMA cron TO postgres;

-- 3. 创建定时任务：每小时第 5 分钟执行一次邮件提醒
-- 替换下面的 URL 为你的项目 URL，KEY 为 service_role 密钥（不是 anon）
SELECT cron.schedule(
  'send-activity-reminders',
  '5 * * * *',
  $$
  SELECT net.http_post(
    url := 'https://wadkieqhvfkwzmeqvbfu.supabase.co/functions/v1/send-reminders',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer YOUR_SERVICE_ROLE_KEY'
    ),
    body := '{}'::jsonb
  ) AS request_id;
  $$
);

-- 4. 查看定时任务是否创建成功
SELECT * FROM cron.job WHERE jobname = 'send-activity-reminders';

-- 如需删除任务：SELECT cron.unschedule('send-activity-reminders');
