-- 诊断邮件提醒为什么没发送（在 SQL Editor 执行）

-- 1. 查看活动数据
SELECT id, title, event_time, current_people, 
       NOW() AS db_now,
       event_time - NOW() AS time_until,
       reminded_12h, reminded_1h
FROM activities
ORDER BY created_at DESC
LIMIT 10;

-- 2. 查看报名记录
SELECT p.id, p.activity_id, p.user_id, p.reminded_12h, p.reminded_1h,
       a.title, pr.email
FROM participants p
JOIN activities a ON p.activity_id = a.id
LEFT JOIN profiles pr ON p.user_id = pr.id
ORDER BY p.joined_at DESC
LIMIT 10;

-- 3. 强制把第一个有人报名的活动改到 12 小时后（并重置提醒标记）
UPDATE activities 
SET event_time = NOW() + INTERVAL '12 hours',
    signup_deadline = NOW() + INTERVAL '11 hours'
WHERE id = (SELECT activity_id FROM participants LIMIT 1);

UPDATE participants SET reminded_12h = false, reminded_1h = false;

-- 4. 验证修改结果
SELECT id, title, event_time - NOW() AS hours_until FROM activities ORDER BY created_at DESC LIMIT 3;
