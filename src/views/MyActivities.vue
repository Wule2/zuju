<template>
  <div class="container">
    <h2 class="page-title">我的活动</h2>
    <div class="tabs">
      <button :class="['tab', { active: activeTab === 'joined' }]" @click="switchTab('joined')">我参加的（{{ joined.length }}）</button>
      <button :class="['tab', { active: activeTab === 'created' }]" @click="switchTab('created')">我创建的（{{ created.length }}）</button>
    </div>

    <div v-if="activeTab === 'joined'">
      <div v-if="joined.length === 0" class="card">暂无报名的活动</div>
      <div v-for="a in joined" :key="a.id" class="card">
        <router-link :to="'/activity/' + a.activities.id" style="font-weight:600">{{ a.activities.title }}</router-link>
        <p style="font-size:13px;color:#666">{{ formatTime(a.activities.event_time) }} · {{ a.activities.location }}</p>
      </div>
    </div>

    <div v-else>
      <div v-if="created.length === 0" class="card">暂无发起的活动</div>
      <div v-for="a in created" :key="a.id" class="card">
        <div style="display:flex;justify-content:space-between;align-items:flex-start;gap:10px">
          <div>
            <router-link :to="'/activity/' + a.id" style="font-weight:600">{{ a.title }}</router-link>
            <p style="font-size:13px;color:#666">{{ a.current_people }} / {{ a.max_people }} 人 · {{ formatTime(a.event_time) }}</p>
          </div>
          <div style="display:flex;gap:8px;flex-shrink:0">
            <button v-if="!isStarted(a.event_time)" @click="openEdit(a)" class="btn-outline" style="font-size:12px;padding:5px 12px">编辑</button>
            <button v-if="!isStarted(a.event_time)" @click="cancelActivity(a)" class="btn-outline" style="font-size:12px;padding:5px 12px">取消活动</button>
            <span v-else style="color:#999;font-size:12px">已开始，不可操作</span>
          </div>
        </div>

        <div style="margin-top:12px;padding-top:12px;border-top:1px solid #eee">
          <div style="font-size:13px;font-weight:600;margin-bottom:8px">报名成员：</div>
          <div v-if="memberMap[a.id]?.length" style="display:flex;flex-wrap:wrap;gap:8px">
            <span v-for="m in memberMap[a.id]" :key="m.id" class="tag"
                  style="background:#f1f3f5;color:#495057;display:inline-flex;align-items:center;gap:6px">
              {{ m.profiles?.nickname || m.user_id?.slice(0,8) }}
              <button @click="removeMember(a, m)" style="border:none;background:none;color:#e03131;cursor:pointer;font-size:12px;padding:0">×</button>
            </span>
          </div>
          <div v-else style="font-size:12px;color:#999">暂无报名成员</div>
        </div>
      </div>
    </div>

    <p v-if="message" class="error" style="margin-top:12px">{{ message }}</p>

    <!-- 编辑活动弹窗 -->
    <div v-if="editing" class="card" style="margin-top:24px">
      <h3 style="margin-bottom:16px">编辑活动：{{ editing.title }}</h3>
      <div class="form-group"><label>活动标题</label><input v-model="editForm.title" /></div>
      <div class="form-group"><label>详细描述</label><textarea v-model="editForm.description"></textarea></div>
      <div class="form-group"><label>活动地点</label><input v-model="editForm.location" /></div>
      <div class="form-group"><label>活动时间</label><input v-model="editForm.event_time" type="datetime-local" /></div>
      <div class="form-group"><label>报名截止时间</label><input v-model="editForm.signup_deadline" type="datetime-local" /></div>
      <div class="form-group"><label>人数上限</label><input v-model.number="editForm.max_people" type="number" min="2" max="50" /></div>
      <div style="display:flex;gap:10px">
        <button @click="saveEdit" class="btn-primary">保存修改</button>
        <button @click="editing = null" class="btn-outline">取消</button>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { supabase } from '../supabase'
const user = JSON.parse(localStorage.getItem('juju_user') || 'null')
const joined = ref([])
const created = ref([])
const memberMap = ref({})
const message = ref('')
const editing = ref(null)
const editForm = ref({})
const activeTab = ref('joined')

const switchTab = (tab) => {
  activeTab.value = tab
  message.value = ''
}

onMounted(async () => {
  const { data: j } = await supabase.from('participants')
    .select('id, activities(*)').eq('user_id', user.id)
  joined.value = j || []
  const { data: c } = await supabase.from('activities')
    .select('*').eq('creator_id', user.id).order('created_at', { ascending: false })
  created.value = c || []
  // 批量加载每个活动的报名成员
  for (const a of created.value) {
    const { data: m } = await supabase.from('participants')
      .select('id, user_id, profiles(nickname)').eq('activity_id', a.id)
    memberMap.value[a.id] = m || []
  }
})
const formatTime = (t) => t ? new Date(t).toLocaleString('zh-CN') : ''
const isStarted = (t) => new Date(t) <= new Date()

const toLocalInput = (iso) => {
  if (!iso) return ''
  const d = new Date(iso)
  const pad = n => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${pad(d.getMonth()+1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`
}

const openEdit = (a) => {
  editing.value = a
  editForm.value = {
    title: a.title, description: a.description || '', location: a.location,
    event_time: toLocalInput(a.event_time),
    signup_deadline: toLocalInput(a.signup_deadline),
    max_people: a.max_people
  }
  message.value = ''
}

const saveEdit = async () => {
  const f = editForm.value
  if (f.title.length < 4 || f.title.length > 30) { message.value = '标题需 4-30 个字符'; return }
  if (new Date(f.event_time) <= new Date()) { message.value = '活动时间须晚于当前时间'; return }
  if (new Date(f.signup_deadline) >= new Date(f.event_time)) { message.value = '截止时间须早于活动时间'; return }
  const { error } = await supabase.from('activities').update({
    title: f.title, description: f.description, location: f.location,
    event_time: new Date(f.event_time).toISOString(),
    signup_deadline: new Date(f.signup_deadline).toISOString(),
    max_people: f.max_people
  }).eq('id', editing.value.id)
  if (error) { message.value = error.message; return }
  const idx = created.value.findIndex(x => x.id === editing.value.id)
  if (idx >= 0) created.value[idx] = { ...created.value[idx], ...editForm.value,
    event_time: new Date(f.event_time).toISOString(), signup_deadline: new Date(f.signup_deadline).toISOString() }
  editing.value = null
  message.value = '活动信息已更新'
}

const removeMember = async (a, m) => {
  if (!confirm(`确定移除成员“${m.profiles?.nickname || m.user_id?.slice(0,8)}”吗？`)) return
  const { error } = await supabase.from('participants').delete().eq('id', m.id)
  if (error) { message.value = error.message; return }
  memberMap.value[a.id] = memberMap.value[a.id].filter(x => x.id !== m.id)
  a.current_people = Math.max(0, (a.current_people || 1) - 1)
  message.value = '成员已移除'
}

const cancelActivity = async (a) => {
  if (isStarted(a.event_time)) { message.value = '活动已开始，不可取消'; return }
  if (!confirm(`确定要取消活动“${a.title}”吗？所有报名记录将同时删除。`)) return
  const { error } = await supabase.from('activities').delete().eq('id', a.id)
  if (error) { message.value = error.message; return }
  created.value = created.value.filter(x => x.id !== a.id)
  joined.value = joined.value.filter(j => j.activities?.id !== a.id)
  message.value = '活动已取消'
}
</script>
