<template>
  <div class="container" style="max-width:440px">
    <h2 class="page-title">{{ isLogin ? '登录' : '注册' }}</h2>
    <div class="card">
      <div class="form-group">
        <label>邮箱</label>
        <input v-model="email" type="email" placeholder="请输入邮箱" />
      </div>
      <div class="form-group">
        <label>密码</label>
        <input v-model="password" type="password" placeholder="8-25位，含字母数字" />
      </div>
      <div v-if="!isLogin" class="form-group">
        <label>确认密码</label>
        <input v-model="confirmPassword" type="password" placeholder="再次输入密码" />
      </div>
      <div v-if="!isLogin" class="form-group">
        <label>昵称</label>
        <input v-model="nickname" placeholder="2-16个字符" />
      </div>
      <p v-if="error" class="error">{{ error }}</p>
      <button @click="submit" class="btn-primary" style="width:100%;margin-top:8px">{{ isLogin ? '登录' : '注册' }}</button>
      <p style="text-align:center;margin-top:16px;font-size:14px">
        {{ isLogin ? '还没有账号？' : '已有账号？' }}
        <a href="#" @click.prevent="isLogin = !isLogin; error = ''" style="color:#e8590c">{{ isLogin ? '去注册' : '去登录' }}</a>
      </p>
      <div v-if="isLogin" style="text-align:center;margin-top:10px">
        <a href="#" @click.prevent="forgotPassword" style="color:#888;font-size:13px">忘记密码？</a>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { supabase } from '../supabase'

const router = useRouter()
const isLogin = ref(true)
const email = ref('')
const password = ref('')
const confirmPassword = ref('')
const nickname = ref('')
const error = ref('')

const submit = async () => {
  error.value = ''
  if (!email.value || !password.value) { error.value = '请填写邮箱和密码'; return }
  if (isLogin.value) {
    const { data, error: err } = await supabase.auth.signInWithPassword({
      email: email.value, password: password.value
    })
    if (err) { error.value = '邮箱或密码错误'; return }
    localStorage.setItem('juju_user', JSON.stringify(data.user))
    router.push('/')
  } else {
    if (!nickname.value) { error.value = '请填写昵称'; return }
    if (password.value !== confirmPassword.value) { error.value = '两次密码不一致'; return }
    const { error: err } = await supabase.auth.signUp({
      email: email.value, password: password.value,
      options: { data: { nickname: nickname.value } }
    })
    if (err) { error.value = err.message; return }
    error.value = '注册成功，请登录'
    isLogin.value = true
  }
}

const forgotPassword = async () => {
  if (!email.value) { error.value = '请先填写邮箱'; return }
  const { error: err } = await supabase.auth.resetPasswordForEmail(email.value)
  error.value = err ? err.message : '重置密码邮件已发送，请查收'
}
</script>
