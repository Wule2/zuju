<template>
  <div class="container" style="max-width:560px">
    <h2 class="page-title">个人中心</h2>
    <div class="card">
      <div style="display:flex;align-items:center;gap:16px;margin-bottom:20px">
        <div style="width:72px;height:72px;border-radius:50%;background:#e8590c;color:#fff;
                    display:flex;align-items:center;justify-content:center;font-size:28px;font-weight:bold;overflow:hidden;flex-shrink:0">
          <img v-if="avatarUrl" :src="avatarUrl" alt="头像" style="width:100%;height:100%;object-fit:cover" />
          <span v-else>{{ (nickname || email).charAt(0).toUpperCase() }}</span>
        </div>
        <div>
          <div style="font-size:18px;font-weight:600">{{ nickname || email.split('@')[0] }}</div>
          <div style="font-size:13px;color:#999">注册时间：{{ formatTime(createdAt) }}</div>
        </div>
      </div>
      <div class="form-group"><label>邮箱（不可修改）</label><input :value="email" disabled style="background:#f5f5f5" /></div>
      <div class="form-group"><label>昵称</label><input v-model="nickname" /></div>
      <div class="form-group">
        <label>头像（从本地选择图片）</label>
        <input type="file" accept="image/jpeg,image/png" @change="uploadAvatar" ref="fileInput"
               style="font-size:13px" />
        <p v-if="uploading" style="color:#e8590c;font-size:12px;margin-top:4px">上传中...</p>
      </div>
      <div class="form-group"><label>个人简介</label><textarea v-model="bio" maxlength="200"></textarea></div>
      <p v-if="message" :class="message.includes('成功') ? '' : 'error'">{{ message }}</p>
      <button @click="save" class="btn-primary" style="width:100%">保存</button>
      <div style="margin-top:24px;padding-top:20px;border-top:1px solid #eee;text-align:center">
        <button @click="logout" class="btn-outline" style="color:#e03131;border-color:#e03131">退出登录</button>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { supabase } from '../supabase'
const router = useRouter()
const user = JSON.parse(localStorage.getItem('juju_user') || 'null')
const email = ref(user?.email || '')
const nickname = ref('')
const bio = ref('')
const avatarUrl = ref('')
const createdAt = ref(user?.created_at || '')
const message = ref('')
const uploading = ref(false)
const fileInput = ref(null)

onMounted(async () => {
  const { data } = await supabase.from('profiles')
    .select('nickname, bio, avatar_url, created_at').eq('id', user.id).single()
  if (data) {
    nickname.value = data.nickname || ''
    bio.value = data.bio || ''
    avatarUrl.value = data.avatar_url || ''
    createdAt.value = data.created_at || createdAt.value
  }
})

const save = async () => {
  const { error } = await supabase.from('profiles').upsert({
    id: user.id, email: email.value, nickname: nickname.value,
    bio: bio.value, avatar_url: avatarUrl.value
  })
  message.value = error ? error.message : '保存成功'
}

const uploadAvatar = async (event) => {
  const file = event.target.files?.[0]
  if (!file) return
  if (!['image/jpeg', 'image/png'].includes(file.type)) {
    message.value = '仅支持 jpg/png 格式'; return
  }
  if (file.size > 2 * 1024 * 1024) {
    message.value = '图片大小不能超过 2MB'; return
  }
  uploading.value = true
  message.value = ''
  const ext = file.type === 'image/png' ? 'png' : 'jpg'
  const fileName = `${user.id}/${Date.now()}.${ext}`
  const { error } = await supabase.storage.from('avatars').upload(fileName, file, { upsert: true })
  if (error) {
    message.value = '上传失败：' + error.message
  } else {
    const { data: urlData } = supabase.storage.from('avatars').getPublicUrl(fileName)
    avatarUrl.value = urlData.publicUrl
    const { error: dbErr } = await supabase.from('profiles')
      .update({ avatar_url: avatarUrl.value }).eq('id', user.id)
    message.value = dbErr ? dbErr.message : '头像上传成功'
  }
  uploading.value = false
}

const formatTime = (t) => t ? new Date(t).toLocaleString('zh-CN') : '未知'

const logout = async () => {
  if (!confirm('确定要退出登录吗？')) return
  await supabase.auth.signOut()
  localStorage.removeItem('juju_user')
  router.push('/')
}
</script>
