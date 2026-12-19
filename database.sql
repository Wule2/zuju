-- 组局平台数据库建表脚本（在 Supabase SQL Editor 中执行）

-- 1. 用户资料表
CREATE TABLE IF NOT EXISTS profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT NOT NULL,
  nickname TEXT UNIQUE,
  bio TEXT DEFAULT '',
  avatar_url TEXT DEFAULT '',
  created_at TIMESTAMP DEFAULT NOW()
);

-- 2. 活动表
CREATE TABLE IF NOT EXISTS activities (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  type TEXT DEFAULT '活动',
  description TEXT DEFAULT '',
  location TEXT NOT NULL,
  event_time TIMESTAMP NOT NULL,
  signup_deadline TIMESTAMP NOT NULL,
  max_people INT NOT NULL CHECK (max_people BETWEEN 2 AND 50),
  current_people INT DEFAULT 0,
  creator_id UUID NOT NULL REFERENCES auth.users(id),
  creator_nickname TEXT DEFAULT '',
  reminded_12h BOOLEAN DEFAULT FALSE,
  reminded_1h BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_activities_time ON activities(event_time);

-- 3. 报名关联表
CREATE TABLE IF NOT EXISTS participants (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  activity_id UUID NOT NULL REFERENCES activities(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  joined_at TIMESTAMP DEFAULT NOW(),
  reminded_12h BOOLEAN DEFAULT FALSE,
  reminded_1h BOOLEAN DEFAULT FALSE,
  UNIQUE(activity_id, user_id)
);

-- 4. 行级安全策略 (RLS)
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE activities ENABLE ROW LEVEL SECURITY;
ALTER TABLE participants ENABLE ROW LEVEL SECURITY;

CREATE POLICY "公开读取活动" ON activities FOR SELECT USING (TRUE);
CREATE POLICY "登录用户创建活动" ON activities FOR INSERT WITH CHECK (auth.role() = 'authenticated');
CREATE POLICY "发起人修改活动" ON activities FOR UPDATE USING (auth.uid() = creator_id);
CREATE POLICY "发起人删除活动" ON activities FOR DELETE USING (auth.uid() = creator_id);

CREATE POLICY "公开读取资料" ON profiles FOR SELECT USING (TRUE);
CREATE POLICY "用户创建自己资料" ON profiles FOR INSERT WITH CHECK (auth.uid() = id);
CREATE POLICY "用户修改自己资料" ON profiles FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "用户查看自己报名" ON participants FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "用户报名" ON participants FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "用户取消自己报名" ON participants FOR DELETE USING (auth.uid() = user_id);

-- 5. 注册时自动创建资料（触发器）
CREATE OR REPLACE FUNCTION handle_new_user() RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, email, nickname)
  VALUES (NEW.id, NEW.email, COALESCE(NEW.raw_user_meta_data->>'nickname', split_part(NEW.email, '@', 1)));
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION handle_new_user();

-- 6. 自动维护活动报名人数（触发器，避免前端越权修改）
CREATE OR REPLACE FUNCTION update_participant_count() RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    UPDATE activities SET current_people = current_people + 1 WHERE id = NEW.activity_id;
    RETURN NEW;
  ELSIF TG_OP = 'DELETE' THEN
    UPDATE activities SET current_people = GREATEST(0, current_people - 1) WHERE id = OLD.activity_id;
    RETURN OLD;
  END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_participant_change
  AFTER INSERT OR DELETE ON participants
  FOR EACH ROW EXECUTE FUNCTION update_participant_count();

-- 7. 报名存储过程（含人数和截止时间校验，防止并发超卖）
CREATE OR REPLACE FUNCTION join_activity(p_activity_id UUID)
RETURNS VOID AS $$
DECLARE
  v_max INT;
  v_current INT;
  v_deadline TIMESTAMP;
BEGIN
  SELECT max_people, current_people, signup_deadline
  INTO v_max, v_current, v_deadline
  FROM activities WHERE id = p_activity_id FOR UPDATE;

  IF v_current >= v_max THEN RAISE EXCEPTION '人数已满'; END IF;
  IF v_deadline < NOW() THEN RAISE EXCEPTION '报名已截止'; END IF;

  INSERT INTO participants (activity_id, user_id)
  VALUES (p_activity_id, auth.uid());
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

GRANT EXECUTE ON FUNCTION join_activity(UUID) TO authenticated;

-- 8. 启用 activities 表的实时订阅（支持人数实时更新）
ALTER PUBLICATION supabase_realtime ADD TABLE activities;
