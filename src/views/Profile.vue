<template>
  <div class="container" style="max-width:560px">
    <h2 class="page-title">个人中心</h2>
    <div class="card">
      <div class="form-group"><label>邮箱（不可修改）</label><input :value="email" disabled style="background:#f5f5f5" /></div>
      <div class="form-group"><label>昵称</label><input v-model="nickname" /></div>
      <div class="form-group"><label>个人简介</label><textarea v-model="bio" maxlength="200"></textarea></div>
      <p v-if="message" :class="message.includes('成功') ? '' : 'error'">{{ message }}</p>
      <button @click="save" class="btn-primary" style="width:100%">保存</button>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { supabase } from '../supabase'
const user = JSON.parse(localStorage.getItem('juju_user') || 'null')
const email = ref(user?.email || '')
const nickname = ref('')
const bio = ref('')
const message = ref('')

onMounted(async () => {
  const { data } = await supabase.from('profiles').select('nickname, bio').eq('id', user.id).single()
  if (data) { nickname.value = data.nickname || ''; bio.value = data.bio || '' }
})

const save = async () => {
  const { error } = await supabase.from('profiles').upsert({
    id: user.id, email: email.value, nickname: nickname.value, bio: bio.value
  })
  message.value = error ? error.message : '保存成功'
}
</script>
