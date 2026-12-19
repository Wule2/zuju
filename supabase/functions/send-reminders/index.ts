import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const supabase = createClient(
  Deno.env.get('SUPABASE_URL')!,
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
)
const RESEND_API_KEY = Deno.env.get('RESEND_API_KEY')!
const FROM_EMAIL = '组局平台 <onboarding@resend.dev>'

const HOUR = 60 * 60 * 1000

function esc(s: string): string {
  return String(s ?? '').replace(/[&<>"']/g, (c) =>
    ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]!)
  )
}

function fmt(iso: string): string {
  const d = new Date(iso)
  return d.toLocaleString('zh-CN', {
    timeZone: 'Asia/Shanghai', year: 'numeric', month: '2-digit',
    day: '2-digit', hour: '2-digit', minute: '2-digit', hour12: false
  })
}

function buildHtml(title: string, hours: number, act: any): string {
  return `
  <div style="font-family:Arial,'Microsoft YaHei',sans-serif;max-width:560px;margin:auto;padding:24px">
    <h2 style="color:#e8590c">组局平台 · 活动提醒</h2>
    <p>你好，你报名的活动将在 <b>${hours} 小时</b>后开始：</p>
    <div style="background:#fff7ed;border-radius:10px;padding:18px;margin:18px 0">
      <h3 style="margin:0 0 10px">${esc(act.title)}</h3>
      <p style="margin:6px 0">🕐 开始时间：<b>${fmt(act.event_time)}</b></p>
      <p style="margin:6px 0">📍 活动地点：${esc(act.location)}</p>
      <p style="margin:6px 0">👤 发起人：${esc(act.creator_nickname || '未知')}</p>
    </div>
    <p style="color:#666;font-size:13px">请准时到场。如无法参加，请尽早取消报名，把名额留给其他用户。</p>
  </div>`
}

async function sendEmail(to: string, subject: string, html: string): Promise<void> {
  const res = await fetch('https://api.resend.com/emails', {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${RESEND_API_KEY}`,
      'Content-Type': 'application/json'
    },
    body: JSON.stringify({ from: FROM_EMAIL, to, subject, html })
  })
  if (!res.ok) throw new Error(`Resend ${res.status}: ${await res.text()}`)
}

Deno.serve(async () => {
  const now = Date.now()
  let sent12h = 0, sent1h = 0, failed = 0

  // 查询所有活动（不用数据库时间过滤，避免时区问题）
  const { data: activities, error: actErr } = await supabase
    .from('activities')
    .select('id,title,location,event_time,creator_nickname')
  console.log('activities count', activities?.length, 'error', actErr?.message)

  const target12: any[] = []
  const target1: any[] = []
  for (const a of activities || []) {
    const diff = new Date(a.event_time).getTime() - now
    const hours = diff / HOUR
    console.log('activity', a.title, 'hours until', hours.toFixed(2))
    if (hours >= 11 && hours <= 13) target12.push(a)
    if (hours >= 0 && hours <= 2) target1.push(a)
  }

  const map12 = new Map(target12.map((a) => [a.id, a]))
  const map1 = new Map(target1.map((a) => [a.id, a]))
  const ids12 = [...map12.keys()]
  const ids1 = [...map1.keys()]
  console.log('target12', ids12.length, 'target1', ids1.length)

  const p12 = ids12.length
    ? (await supabase.from('participants').select('id,user_id,activity_id')
        .in('activity_id', ids12).eq('reminded_12h', false)).data || []
    : []
  const p1 = ids1.length
    ? (await supabase.from('participants').select('id,user_id,activity_id')
        .in('activity_id', ids1).eq('reminded_1h', false)).data || []
    : []
  console.log('p12', p12.length, 'p1', p1.length)

  const allUserIds = [...new Set([...p12, ...p1].map((p: any) => p.user_id))] as string[]
  const profiles = allUserIds.length
    ? (await supabase.from('profiles').select('id,email').in('id', allUserIds)).data || []
    : []
  console.log('profiles', profiles.length, JSON.stringify(profiles))
  const emailMap = new Map(profiles.map((p: any) => [p.id, p.email]))

  for (const p of p12 as any[]) {
    const act = map12.get(p.activity_id)
    const email = emailMap.get(p.user_id)
    if (!act || !email) { console.log('skip 12h', act?.title, email); continue }
    try {
      await sendEmail(email, `【活动提醒】${act.title} 将在12小时后开始`, buildHtml(act.title, 12, act))
      await supabase.from('participants').update({ reminded_12h: true }).eq('id', p.id)
      sent12h++
      console.log('sent 12h to', email)
    } catch (e) { failed++; console.error('12h failed', e) }
  }

  for (const p of p1 as any[]) {
    const act = map1.get(p.activity_id)
    const email = emailMap.get(p.user_id)
    if (!act || !email) { console.log('skip 1h', act?.title, email); continue }
    try {
      await sendEmail(email, `【活动提醒】${act.title} 将在1小时后开始`, buildHtml(act.title, 1, act))
      await supabase.from('participants').update({ reminded_1h: true }).eq('id', p.id)
      sent1h++
      console.log('sent 1h to', email)
    } catch (e) { failed++; console.error('1h failed', e) }
  }

  return new Response(
    JSON.stringify({ ok: true, sent12h, sent1h, failed, checkedAt: new Date().toISOString() }),
    { headers: { 'Content-Type': 'application/json' } }
  )
})
