# 组局平台（Vue 3 + Supabase）

一个面向大众的活动组局 Web 应用，支持注册登录、发起活动、浏览报名、活动管理与邮件提醒。

## 一、环境要求

- Node.js（已安装，v24+）
- 一个 Supabase 免费账号
- 一个 Vercel 账号（部署时用）

## 二、首次配置（只需做一次）

### 1. 创建 Supabase 项目

1. 打开 https://supabase.com ，注册并登录
2. 点击 **New project**，填写项目名、数据库密码，区域选 `Southeast Asia (Singapore)`
3. 等待 1-2 分钟初始化完成

### 2. 执行数据库脚本

1. 左侧菜单进入 **SQL Editor**
2. 点击 **New query**
3. 把项目根目录 `database.sql` 的全部内容复制粘贴进去
4. 点击 **Run**，确认无报错

### 3. 获取 API 密钥并配置环境变量

1. 左侧菜单 **Project Settings → API**
2. 复制 `Project URL` 和 `anon public` 密钥
3. 在项目根目录把 `.env.example` 复制为 `.env`，填入：

```
VITE_SUPABASE_URL=https://你的项目.supabase.co
VITE_SUPABASE_ANON_KEY=你的anon密钥
```

### 4. 配置邮箱认证

1. 左侧菜单 **Authentication → Providers**
2. 确认 Email 已开启（默认开启）
3. 如需找回密码邮件，在 **Authentication → URL Configuration** 里把 Site URL 设为 `http://localhost:5173`

## 三、本地运行

```bash
cd d:/Work/Software/juju-platform
npm run dev
```

浏览器打开 `http://localhost:5173`。

## 四、功能清单

| 功能 | 状态 |
|---|---|
| 邮箱注册 / 登录 / 找回密码 | 已完成 |
| 活动列表（按时排序 + 关键词搜索入口） | 已完成 |
| 发起活动 | 已完成 |
| 活动详情 + 报名 / 取消 | 已完成（含并发防超卖 + 实时人数更新） |
| 我的活动（我发起的 / 我报名的） | 已完成 |
| 个人资料管理 | 已完成 |
| 活动开始前 12h / 1h 邮件提醒 | 待接入 Edge Function |

## 五、项目结构

```
juju-platform/
├── database.sql          # 数据库建表 + 触发器 + 安全策略
├── .env.example          # 环境变量模板
├── src/
│   ├── supabase.js       # Supabase 客户端
│   ├── router.js         # 路由 + 登录守卫
│   ├── App.vue           # 顶部导航
│   ├── style.css         # 全局样式
│   └── views/            # 7 个页面组件
└── package.json
```

## 六、部署到 Vercel

1. 把项目代码上传到 GitHub 仓库
2. 打开 https://vercel.com ，用 GitHub 登录
3. **Add New → Project**，导入仓库
4. 在 **Environment Variables** 中添加 `VITE_SUPABASE_URL` 和 `VITE_SUPABASE_ANON_KEY`
5. 点击 **Deploy**，等待完成后得到公网链接

部署后记得在 Supabase 的 **Authentication → URL Configuration** 把 Site URL 改成 Vercel 的链接。
