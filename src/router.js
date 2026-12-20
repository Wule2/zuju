import { createRouter, createWebHistory } from 'vue-router'
import Home from './views/Home.vue'
import Auth from './views/Auth.vue'
import ActivityDetail from './views/ActivityDetail.vue'
import CreateActivity from './views/CreateActivity.vue'
import MyActivities from './views/MyActivities.vue'
import Profile from './views/Profile.vue'
import UserProfile from './views/UserProfile.vue'

const router = createRouter({
  history: createWebHistory(),
  routes: [
    { path: '/', name: 'Home', component: Home },
    { path: '/auth', name: 'Auth', component: Auth },
    { path: '/activity/:id', name: 'ActivityDetail', component: ActivityDetail },
    { path: '/create', name: 'CreateActivity', component: CreateActivity },
    { path: '/my', name: 'MyActivities', component: MyActivities },
    { path: '/profile', name: 'Profile', component: Profile },
    { path: '/user/:userId', name: 'UserProfile', component: UserProfile },
  ],
})

router.beforeEach((to, from, next) => {
  const user = JSON.parse(localStorage.getItem('juju_user') || 'null')
  const needAuth = ['CreateActivity', 'MyActivities', 'Profile']
  if (needAuth.includes(to.name) && !user) {
    next('/auth')
  } else {
    next()
  }
})

export default router
