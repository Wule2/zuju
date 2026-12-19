<template>
  <div class="container" style="max-width:700px">
    <div v-if="loading" class="card">加载中...</div>
    <template v-else-if="activity">
      <div class="card">
        <span class="tag">{{ activity.type || '活动' }}</span>
        <h1 class="page-title" style="margin-top:12px">{{ activity.title }}</h1>
        <p style="color:#666">发起人：{{ activity.creator_nickname || '未知' }}</p>
        <div style="margin:20px 0;line-height:2">
          <p>🕐 <b>活动时间：</b>{{ formatTime(activity.event_time) }}</p>
          <p>📍 <b>活动地点：</b>{{ activity.location }}</p>
          <p>⏰ <b>报名截止：</b>{{ formatTime(activity.signup_deadline) }}</p>
          <p>👥 <b>人数：</b>{{ activity.current_people || 0 }} / {{ activity.max_people }}</p>
        </div>
        <h3>活动描述</h3>
        <p style="color:#555;white-space:pre-line">{{ activity.description }}</p>
        <div style="margin-top:24px">
          <button v-if="!user" @click="$router.push('/auth')" class="btn-primary">登录后报名</button>
          <button v-else-if="alreadyJoined && canCancel" @click="cancelJoin" class="btn-outline">取消报名</button>
          <span v-else-if="alreadyJoined" style="color:#999;font-size:13px">活动即将开始，无法取消报名</span>
          <button v-else-if="isFull" disabled class="btn-outline" style="opacity:.5">人数已满</button>
          <button v-else-if="isExpired" disabled class="btn-outline" style="opacity:.5">报名已截止</button>
          <button v-else @click="join" class="btn-primary">立即报名</button>
        </div>
        <p v-if="message" class="error" style="margin-top:10px">{{ message }}</p>
        <div v-if="members.length > 0" style="margin-top:24px">
          <h3>已报名成员（{{ members.length }}人）</h3>
          <div style="display:flex;flex-wrap:wrap;gap:8px;margin-top:10px">
            <span v-for="m in members" :key="m.id" class="tag"
                  style="background:#f1f3f5;color:#495057">{{ m.profiles?.nickname || m.user_id?.slice(0,8) }}</span>
          </div>
        </div>
      </div>
    </template>
  </div>
</template>

<script setup>
import { ref, onMounted, computed, onUnmounted } from 'vue'
import { useRoute } from 'vue-router'
import { supabase } from '../supabase'

const route = useRoute()
const activity = ref(null)
const loading = ref(true)
const alreadyJoined = ref(false)
const message = ref('')
const members = ref([])
const user = JSON.parse(localStorage.getItem('juju_user') || 'null')
let channel = null

const isFull = computed(() => activity.value && (activity.value.current_people || 0) >= activity.value.max_people)
const isExpired = computed(() => activity.value && new Date(activity.value.signup_deadline) < new Date())
const canCancel = computed(() => activity.value &&
  (new Date(activity.value.event_time).getTime() - Date.now()) > 2 * 60 * 60 * 1000)

onMounted(async () => {
  const { data } = await supabase.from('activities').select('*').eq('id', route.params.id).single()
  activity.value = data
  loading.value = false
  const { data: memberData } = await supabase.from('participants')
    .select('id, user_id, profiles(nickname)')
    .eq('activity_id', route.params.id)
  members.value = memberData || []
  if (user) {
    const { data: joined } = await supabase.from('participants')
      .select('id').eq('activity_id', route.params.id).eq('user_id', user.id).single()
    alreadyJoined.value = !!joined
  }
  // 实时订阅：人数变化自动刷新（技术亮点）
  channel = supabase.channel('activity-' + route.params.id)
    .on('postgres_changes', {
      event: 'UPDATE', schema: 'public', table: 'activities',
      filter: 'id=eq.' + route.params.id
    }, (payload) => {
      activity.value = { ...activity.value, ...payload.new }
    })
    .subscribe()
})

onUnmounted(() => {
  if (channel) supabase.removeChannel(channel)
})

const join = async () => {
  message.value = ''
  const { error } = await supabase.rpc('join_activity', { p_activity_id: route.params.id })
  if (error) { message.value = error.message.includes('人数') ? '人数已满' : error.message.includes('截止') ? '报名已截止' : error.message; return }
  alreadyJoined.value = true
  message.value = '报名成功！'
}

const cancelJoin = async () => {
  if (!canCancel.value) { message.value = '活动即将开始，无法取消报名'; return }
  const { error } = await supabase.from('participants').delete()
    .eq('activity_id', route.params.id).eq('user_id', user.id)
  if (error) { message.value = error.message; return }
  alreadyJoined.value = false
  members.value = members.value.filter(m => m.user_id !== user.id)
  message.value = '已取消报名'
}

const formatTime = (t) => t ? new Date(t).toLocaleString('zh-CN') : ''
</script>
