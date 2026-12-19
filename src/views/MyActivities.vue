<template>
  <div class="container">
    <h2 class="page-title">我的活动</h2>
    <h3 style="margin:20px 0 12px">我报名的</h3>
    <div v-if="joined.length === 0" class="card">暂无报名的活动</div>
    <div v-for="a in joined" :key="a.id" class="card">
      <router-link :to="'/activity/' + a.activities.id" style="font-weight:600">{{ a.activities.title }}</router-link>
      <p style="font-size:13px;color:#666">{{ formatTime(a.activities.event_time) }} · {{ a.activities.location }}</p>
    </div>
    <h3 style="margin:30px 0 12px">我发起的</h3>
    <div v-if="created.length === 0" class="card">暂无发起的活动</div>
    <div v-for="a in created" :key="a.id" class="card">
      <router-link :to="'/activity/' + a.id" style="font-weight:600">{{ a.title }}</router-link>
      <p style="font-size:13px;color:#666">{{ a.current_people }} / {{ a.max_people }} 人 · {{ formatTime(a.event_time) }}</p>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { supabase } from '../supabase'
const user = JSON.parse(localStorage.getItem('juju_user') || 'null')
const joined = ref([])
const created = ref([])

onMounted(async () => {
  const { data: j } = await supabase.from('participants')
    .select('id, activities(*)').eq('user_id', user.id)
  joined.value = j || []
  const { data: c } = await supabase.from('activities')
    .select('*').eq('creator_id', user.id)
  created.value = c || []
})
const formatTime = (t) => t ? new Date(t).toLocaleString('zh-CN') : ''
</script>
