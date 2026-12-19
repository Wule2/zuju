<template>
  <div id="app">
    <nav class="navbar">
      <router-link to="/" class="logo">组局平台</router-link>
      <div class="nav-links">
        <router-link to="/">发现活动</router-link>
        <template v-if="user">
          <router-link to="/create">发起活动</router-link>
          <router-link to="/my">我的活动</router-link>
          <router-link to="/profile" class="nav-avatar" :title="user.email">
            <img v-if="avatarUrl" :src="avatarUrl" alt="头像" />
            <span v-else>{{ avatarLetter }}</span>
          </router-link>
          <button @click="logout" class="btn-outline">退出</button>
        </template>
        <template v-else>
          <router-link to="/auth" class="btn-primary">登录 / 注册</router-link>
        </template>
      </div>
    </nav>
    <main>
      <router-view />
    </main>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { supabase } from './supabase'

const router = useRouter()
const user = ref(null)
const avatarUrl = ref('')
const avatarLetter = ref('?')

const loadProfile = async (u) => {
  if (!u) { avatarUrl.value = ''; avatarLetter.value = '?'; return }
  const { data } = await supabase.from('profiles')
    .select('avatar_url, nickname').eq('id', u.id).single()
  avatarUrl.value = data?.avatar_url || ''
  avatarLetter.value = ((data?.nickname || u.email || '?').charAt(0)).toUpperCase()
}

onMounted(() => {
  user.value = JSON.parse(localStorage.getItem('juju_user') || 'null')
  loadProfile(user.value)
  supabase.auth.onAuthStateChange((_event, session) => {
    user.value = session?.user || null
    if (user.value) {
      localStorage.setItem('juju_user', JSON.stringify(user.value))
      loadProfile(user.value)
    } else {
      localStorage.removeItem('juju_user')
      avatarUrl.value = ''
      avatarLetter.value = '?'
    }
  })
})

const logout = async () => {
  await supabase.auth.signOut()
  localStorage.removeItem('juju_user')
  user.value = null
  router.push('/')
}
</script>
