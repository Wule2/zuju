-- 彻底重置提醒测试数据
-- 在 Supabase SQL Editor 执行

-- 1. 把所有报名记录的提醒标记重置
UPDATE participants SET reminded_12h = false, reminded_1h = false;

-- 2. 把所有活动的提醒标记也重置
UPDATE activities SET reminded_12h = false, reminded_1h = false;

-- 3. 把ID为 '3d83b56f-737a-407b-a867-7744bf9e7be8' 的活动（我的活动3）改到精确的12小时后
-- 如果ID不同，先从 diagnose.sql 的结果里找到有报名的活动ID，替换下面
UPDATE activities 
SET event_time = NOW() + INTERVAL '12 hours',
    signup_deadline = NOW() + INTERVAL '11 hours'
WHERE id = '3d83b56f-737a-407b-a867-7744bf9e7be8';

-- 4. 验证：确认这个活动在12小时窗口内，且有人报名未标记
SELECT 
  a.id, a.title, a.event_time, 
  a.event_time - NOW() AS time_until,
  (SELECT COUNT(*) FROM participants p WHERE p.activity_id = a.id AND p.reminded_12h = false) AS pending_reminders,
  (SELECT pr.email FROM participants p JOIN profiles pr ON p.user_id = pr.id WHERE p.activity_id = a.id LIMIT 1) AS email
FROM activities a
WHERE a.id = '3d83b56f-737a-407b-a867-7744bf9e7be8';
