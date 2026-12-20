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
        <div style="margin-top:24px">
          <h3>已报名成员（{{ members.length }}人）</h3>
          <div v-if="members.length === 0" style="color:#999;font-size:13px;margin-top:10px">暂无报名成员</div>
          <div v-else style="display:flex;flex-wrap:wrap;gap:10px;margin-top:10px">
            <router-link v-for="m in members" :key="m.id" :to="'/user/' + m.user_id"
                         style="display:inline-flex;align-items:center;gap:6px;padding:4px 10px 4px 4px;
                                background:#f1f3f5;color:#495057;border-radius:16px;font-size:12px">
              <span style="width:24px;height:24px;border-radius:50%;background:#e8590c;color:#fff;
                           display:inline-flex;align-items:center;justify-content:center;font-weight:700;overflow:hidden;flex-shrink:0">
                <img v-if="m.profiles?.avatar_url" :src="m.profiles.avatar_url" alt="头像" style="width:100%;height:100%;object-fit:cover" />
                <span v-else>{{ (m.profiles?.nickname || m.user_id).charAt(0).toUpperCase() }}</span>
              </span>
              {{ m.profiles?.nickname || m.user_id?.slice(0,8) }}
            </router-link>
          </div>
        </div>

        <!-- 活动留言区 -->
        <div style="margin-top:28px;padding-top:20px;border-top:1px solid #eee">
          <h3>活动留言（{{ messages.length }}条）</h3>
          <div v-if="messages.length === 0" style="color:#999;font-size:13px;margin:12px 0">
            还没有留言，来说点什么吧～
          </div>
          <div v-else style="margin-top:12px">
            <div v-for="m in messages" :key="m.id" style="padding:10px 0;border-bottom:1px solid #f5f5f5">
              <div style="display:flex;justify-content:space-between;align-items:center">
                <span style="font-weight:600;font-size:13px;color:#e8590c">{{ m.nickname || '用户' }}</span>
                <span style="font-size:11px;color:#aaa">{{ formatTime(m.created_at) }}</span>
              </div>
              <p style="margin-top:4px;font-size:14px;color:#444;white-space:pre-line">{{ m.content }}</p>
            </div>
          </div>
          <div v-if="user && alreadyJoined" style="margin-top:16px">
            <div class="form-group">
              <textarea v-model="newMessage" placeholder="输入留言，和一起参加活动的人交流..." maxlength="200"></textarea>
            </div>
            <button @click="sendMessage" class="btn-primary" style="margin-top:2px;font-size:13px">发送留言</button>
          </div>
          <div v-else style="margin-top:12px;font-size:12px;color:#999">
            {{ user ? '报名该活动后即可留言交流' : '登录后报名该活动即可留言交流' }}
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
const messages = ref([])
const newMessage = ref('')
const user = JSON.parse(localStorage.getItem('juju_user') || 'null')
let channel = null
let msgChannel = null

const isFull = computed(() => activity.value && (activity.value.current_people || 0) >= activity.value.max_people)
const isExpired = computed(() => activity.value && new Date(activity.value.signup_deadline) < new Date())
const canCancel = computed(() => activity.value &&
  (new Date(activity.value.event_time).getTime() - Date.now()) > 2 * 60 * 60 * 1000)

onMounted(async () => {
  const { data } = await supabase.from('activities').select('*').eq('id', route.params.id).single()
  activity.value = data
  loading.value = false
  const { data: memberData } = await supabase.from('participants')
    .select('id, user_id').eq('activity_id', route.params.id)
  const userIds = (memberData || []).map(m => m.user_id)
  const { data: profileData } = userIds.length
    ? await supabase.from('profiles').select('id, nickname, avatar_url').in('id', userIds)
    : { data: [] }
  const profileMap = Object.fromEntries((profileData || []).map(p => [p.id, p]))
  members.value = (memberData || []).map(m => ({ ...m, profiles: profileMap[m.user_id] || null }))
  if (user) {
    const { data: joined } = await supabase.from('participants')
      .select('id').eq('activity_id', route.params.id).eq('user_id', user.id).single()
    alreadyJoined.value = !!joined
  }
  // 加载留言
  const { data: msgData } = await supabase.from('messages')
    .select('*').eq('activity_id', route.params.id).order('created_at', { ascending: true })
  messages.value = msgData || []

  // 实时订阅：人数变化自动刷新（技术亮点）
  channel = supabase.channel('activity-' + route.params.id)
    .on('postgres_changes', {
      event: 'UPDATE', schema: 'public', table: 'activities',
      filter: 'id=eq.' + route.params.id
    }, (payload) => {
      activity.value = { ...activity.value, ...payload.new }
    })
    .subscribe()

  // 实时订阅：新留言自动出现
  msgChannel = supabase.channel('messages-' + route.params.id)
    .on('postgres_changes', {
      event: 'INSERT', schema: 'public', table: 'messages',
      filter: 'activity_id=eq.' + route.params.id
    }, (payload) => {
      messages.value.push(payload.new)
    })
    .subscribe()
})

onUnmounted(() => {
  if (channel) supabase.removeChannel(channel)
  if (msgChannel) supabase.removeChannel(msgChannel)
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

const sendMessage = async () => {
  const content = newMessage.value.trim()
  if (!content) { message.value = '请输入留言内容'; return }
  const { error } = await supabase.from('messages').insert({
    activity_id: route.params.id,
    user_id: user.id,
    nickname: user.user_metadata?.nickname || user.email.split('@')[0],
    content
  })
  if (error) { message.value = error.message; return }
  newMessage.value = ''
}

const formatTime = (t) => t ? new Date(t).toLocaleString('zh-CN') : ''
</script>
