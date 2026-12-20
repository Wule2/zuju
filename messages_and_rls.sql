-- 留言功能 + 成员列表可见性修复（在 Supabase SQL Editor 执行）

-- ========== 1. 修复报名成员列表可见性 ==========
-- 删除旧的"只能看自己报名"策略，改为"所有人都能看报名记录"
DROP POLICY IF EXISTS "用户查看自己报名" ON participants;
CREATE POLICY "所有人查看报名记录" ON participants FOR SELECT USING (TRUE);

-- ========== 2. 留言表 ==========
CREATE TABLE IF NOT EXISTS messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  activity_id UUID NOT NULL REFERENCES activities(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  nickname TEXT DEFAULT '',
  content TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);
ALTER TABLE messages ALTER COLUMN created_at TYPE TIMESTAMPTZ USING created_at AT TIME ZONE 'UTC';
CREATE INDEX IF NOT EXISTS idx_messages_activity ON messages(activity_id, created_at);

-- ========== 3. 留言表 RLS ==========
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "所有人查看留言" ON messages;
CREATE POLICY "所有人查看留言" ON messages FOR SELECT USING (TRUE);

DROP POLICY IF EXISTS "登录用户发留言" ON messages;
CREATE POLICY "登录用户发留言" ON messages FOR INSERT
  WITH CHECK (auth.uid() = user_id AND auth.role() = 'authenticated');

DROP POLICY IF EXISTS "用户删除自己留言" ON messages;
CREATE POLICY "用户删除自己留言" ON messages FOR DELETE USING (auth.uid() = user_id);

-- ========== 4. 授权 ==========
GRANT SELECT, INSERT, DELETE ON messages TO authenticated;

-- ========== 5. 启用留言表实时订阅 ==========
ALTER PUBLICATION supabase_realtime ADD TABLE messages;

SELECT '留言功能配置完成' AS result;
