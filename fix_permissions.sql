-- 修复数据库权限问题（在 Supabase SQL Editor 中执行）

-- 1. 给已登录用户授予表操作权限
GRANT SELECT, INSERT, UPDATE, DELETE ON activities TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON participants TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON profiles TO authenticated;

-- 2. 给已登录用户授予序列和函数权限
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT EXECUTE ON FUNCTION join_activity(UUID) TO authenticated;

-- 3. 删除旧策略并重建（避免策略冲突）
DROP POLICY IF EXISTS "登录用户创建活动" ON activities;
DROP POLICY IF EXISTS "发起人修改活动" ON activities;
DROP POLICY IF EXISTS "发起人删除活动" ON activities;
DROP POLICY IF EXISTS "公开读取活动" ON activities;

CREATE POLICY "公开读取活动" ON activities FOR SELECT USING (TRUE);
CREATE POLICY "登录用户创建活动" ON activities FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);
CREATE POLICY "发起人修改活动" ON activities FOR UPDATE USING (auth.uid() = creator_id);
CREATE POLICY "发起人删除活动" ON activities FOR DELETE USING (auth.uid() = creator_id);

-- 4. 修复 participants 表策略
DROP POLICY IF EXISTS "用户查看自己报名" ON participants;
DROP POLICY IF EXISTS "用户报名" ON participants;
DROP POLICY IF EXISTS "用户取消自己报名" ON participants;

CREATE POLICY "用户查看自己报名" ON participants FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "用户报名" ON participants FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "用户取消自己报名" ON participants FOR DELETE USING (auth.uid() = user_id);

-- 5. 修复 profiles 表策略
DROP POLICY IF EXISTS "公开读取资料" ON profiles;
DROP POLICY IF EXISTS "用户创建自己资料" ON profiles;
DROP POLICY IF EXISTS "用户修改自己资料" ON profiles;

CREATE POLICY "公开读取资料" ON profiles FOR SELECT USING (TRUE);
CREATE POLICY "用户创建自己资料" ON profiles FOR INSERT WITH CHECK (auth.uid() = id);
CREATE POLICY "用户修改自己资料" ON profiles FOR UPDATE USING (auth.uid() = id);

SELECT '权限修复完成' AS result;
