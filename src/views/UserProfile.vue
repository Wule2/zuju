<template>
  <div class="container" style="max-width:560px">
    <h2 class="page-title">个人主页</h2>
    <div v-if="loading" class="card">加载中...</div>
    <div v-else-if="profile" class="card">
      <div style="display:flex;align-items:center;gap:16px;margin-bottom:20px">
        <div style="width:72px;height:72px;border-radius:50%;background:#e8590c;color:#fff;
                    display:flex;align-items:center;justify-content:center;font-size:28px;font-weight:bold;overflow:hidden;flex-shrink:0">
          <img v-if="profile.avatar_url" :src="profile.avatar_url" alt="头像" style="width:100%;height:100%;object-fit:cover" />
          <span v-else>{{ (profile.nickname || '?').charAt(0).toUpperCase() }}</span>
        </div>
        <div>
          <div style="font-size:18px;font-weight:600">{{ profile.nickname || '用户' }}</div>
          <div style="font-size:13px;color:#999">注册时间：{{ formatDate(profile.created_at) }}</div>
        </div>
      </div>
      <div class="form-group"><label>个人简介</label>
        <div style="min-height:80px;padding:10px 12px;border:1px solid #ddd;border-radius:8px;font-size:14px;white-space:pre-line;color:#444">
          {{ profile.bio || '这个人很神秘，还没有填写个人简介～' }}
        </div>
      </div>
    </div>
    <div v-else class="card">未找到该用户资料</div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useRoute } from 'vue-router'
import { supabase } from '../supabase'

const route = useRoute()
const profile = ref(null)
const loading = ref(true)

onMounted(async () => {
  const { data } = await supabase.from('profiles')
    .select('nickname, bio, avatar_url, created_at').eq('id', route.params.userId).maybeSingle()
  profile.value = data
  loading.value = false
})

const formatDate = (t) => t ? new Date(t).toLocaleDateString('zh-CN') : '未知'
</script>
