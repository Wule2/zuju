<template>
  <div class="container">
    <div class="hero">
      <h1>找到合拍的人，一起组个局</h1>
      <p>运动、饭局、桌游、观影——发现身边有趣的活动</p>
      <router-link to="/create" class="btn-primary" style="display:inline-block;margin-top:16px">发起活动</router-link>
    </div>
    <h2 class="page-title">近期活动</h2>
    <div v-if="loading" class="card">加载中...</div>
    <div v-else-if="activities.length === 0" class="card">暂无活动，来发起第一个吧！</div>
    <div v-else class="activity-grid">
      <router-link v-for="a in activities" :key="a.id" :to="'/activity/' + a.id" class="card activity-card">
        <span class="tag">{{ a.type || '活动' }}</span>
        <h3>{{ a.title }}</h3>
        <p>🕐 {{ formatTime(a.event_time) }}</p>
        <p>📍 {{ a.location }}</p>
        <p class="people">{{ a.current_people || 0 }} / {{ a.max_people }} 人已报名</p>
      </router-link>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { supabase } from '../supabase'

const activities = ref([])
const loading = ref(true)

onMounted(async () => {
  const { data, error } = await supabase
    .from('activities')
    .select('*')
    .gte('event_time', new Date().toISOString())
    .order('event_time', { ascending: true })
    .limit(10)
  if (!error) activities.value = data
  loading.value = false
})

const formatTime = (t) => t ? new Date(t).toLocaleString('zh-CN', { month:'numeric', day:'numeric', hour:'2-digit', minute:'2-digit' }) : ''
</script>

<style scoped>
.hero { background: linear-gradient(135deg, #e8590c, #f08c00); color: #fff;
  border-radius: 18px; padding: 48px 40px; margin-bottom: 30px; }
.hero h1 { font-size: 36px; margin-bottom: 10px; }
.hero p { font-size: 16px; opacity: 0.9; }
.activity-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(300px, 1fr)); gap: 16px; }
.activity-card { transition: transform 0.2s; display: block; }
.activity-card:hover { transform: translateY(-3px); }
.activity-card h3 { margin: 10px 0 8px; font-size: 18px; }
.activity-card p { font-size: 13px; color: #666; margin: 4px 0; }
.people { color: #e8590c !important; font-weight: 600; margin-top: 10px !important; }
</style>
