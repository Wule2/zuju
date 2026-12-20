<template>
  <div class="container" style="max-width:640px">
    <h2 class="page-title">发起组局活动</h2>
    <div class="card">
      <div class="form-group"><label>活动标题</label><input v-model="form.title" placeholder="4-30个字符" /></div>
      <div class="form-group"><label>活动类型</label>
        <select v-model="form.type">
          <option value="运动">运动</option><option value="饭局">饭局</option>
          <option value="桌游">桌游</option><option value="观影">观影</option>
          <option value="学习">学习</option><option value="户外">户外</option><option value="旅行">旅行</option>
        </select>
      </div>
      <div class="form-group"><label>详细描述</label><textarea v-model="form.description" placeholder="介绍活动内容和注意事项"></textarea></div>
      <div class="form-group"><label>活动时间</label><input v-model="form.event_time" type="datetime-local" /></div>
      <div class="form-group"><label>报名截止时间</label><input v-model="form.signup_deadline" type="datetime-local" /></div>
      <div class="form-group"><label>活动地点</label><input v-model="form.location" placeholder="具体集合地点" /></div>
      <div class="form-group"><label>人数上限（2-50）</label><input v-model="form.max_people" type="number" min="2" max="50" /></div>
      <p v-if="error" class="error">{{ error }}</p>
      <button @click="submit" class="btn-primary" style="width:100%" :disabled="submitting">
        {{ submitting ? '提交中，请稍候...' : '提交' }}
      </button>
    </div>
  </div>
</template>

<script setup>
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { supabase } from '../supabase'

const router = useRouter()
const user = JSON.parse(localStorage.getItem('juju_user') || 'null')
const error = ref('')
const submitting = ref(false)
const form = ref({
  title: '', type: '运动', description: '', event_time: '',
  location: '', max_people: 10, signup_deadline: ''
})

const submit = async () => {
  if (submitting.value) return
  error.value = ''
  const f = form.value
  if (f.title.length < 4 || f.title.length > 30) { error.value = '标题需 4-30 个字符'; return }
  if (!f.event_time || new Date(f.event_time) <= new Date()) { error.value = '活动时间须晚于当前时间'; return }
  if (!f.signup_deadline) { error.value = '请填写报名截止时间'; return }
  if (new Date(f.signup_deadline) >= new Date(f.event_time)) { error.value = '报名截止时间须早于活动时间'; return }
  if (f.max_people < 2 || f.max_people > 50) { error.value = '人数上限须 2-50'; return }

  submitting.value = true
  try {
    const { data: activity, error: err } = await supabase.from('activities').insert({
      title: f.title, type: f.type, description: f.description,
      event_time: new Date(f.event_time).toISOString(), location: f.location,
      max_people: f.max_people, signup_deadline: new Date(f.signup_deadline).toISOString(),
      creator_id: user.id, creator_nickname: user.user_metadata?.nickname || user.email.split('@')[0],
      current_people: 0
    }).select().single()
    if (err) { error.value = err.message; return }
    // 发起人自动成为参与者（验收条件 ID005-7），人数由数据库触发器自动 +1
    const { error: joinErr } = await supabase.from('participants').insert({
      activity_id: activity.id, user_id: user.id
    })
    if (joinErr) { error.value = joinErr.message; return }
    router.push('/')
  } finally {
    submitting.value = false
  }
}
</script>
