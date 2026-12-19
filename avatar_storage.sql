-- 头像存储配置（在 Supabase SQL Editor 执行）

-- 1. 创建公开的头像存储桶
INSERT INTO storage.buckets (id, name, public)
VALUES ('avatars', 'avatars', true)
ON CONFLICT (id) DO UPDATE SET public = true;

-- 2. 允许所有人查看头像
DROP POLICY IF EXISTS "头像公开读取" ON storage.objects;
CREATE POLICY "头像公开读取" ON storage.objects FOR SELECT
  USING (bucket_id = 'avatars');

-- 3. 允许用户上传自己的头像（路径格式：用户ID/文件名）
DROP POLICY IF EXISTS "用户上传头像" ON storage.objects;
CREATE POLICY "用户上传头像" ON storage.objects FOR INSERT
  WITH CHECK (bucket_id = 'avatars' AND auth.uid()::text = (storage.foldername(name))[1]);

-- 4. 允许用户更新自己的头像
DROP POLICY IF EXISTS "用户更新头像" ON storage.objects;
CREATE POLICY "用户更新头像" ON storage.objects FOR UPDATE
  USING (bucket_id = 'avatars' AND auth.uid()::text = (storage.foldername(name))[1]);

-- 5. 允许用户删除自己的头像
DROP POLICY IF EXISTS "用户删除头像" ON storage.objects;
CREATE POLICY "用户删除头像" ON storage.objects FOR DELETE
  USING (bucket_id = 'avatars' AND auth.uid()::text = (storage.foldername(name))[1]);

SELECT '头像存储配置完成' AS result;
