<template>
  <div class="page">
    <div class="bar">
      <text class="title">图标管家</text>
      <text class="pageinfo">{{ page + 1 }}/{{ pages }}</text>
      <div class="nav" @click="prev"><text class="navtxt">‹</text></div>
      <div class="nav" @click="next"><text class="navtxt">›</text></div>
    </div>

    <div class="list">
      <div
        v-for="it in pageItems"
        :key="it.appid"
        class="row"
        @click="toggle(it)"
      >
        <text class="nm" :style="{ color: it.hidden ? '#6f7f96' : '#eaf1fb' }">{{ it.name }}</text>
        <text class="mark" v-if="dirty[it.appid]">●</text>
        <text class="st" :style="{ color: it.hidden ? '#8a93a3' : '#58d68d' }">{{ it.hidden ? '已隐藏' : '显示中' }}</text>
      </div>
    </div>

    <div class="foot">
      <text class="tiptxt">{{ tip }}</text>
      <div class="apply" :style="{ backgroundColor: dirtyCount ? '#1f6f5c' : '#1a2230' }" @click="apply">
        <text class="applytxt" :style="{ color: dirtyCount ? '#8ff0d0' : '#4b5b73' }">{{ applyLabel }}</text>
      </div>
    </div>
  </div>
</template>

<script>
const PER = 6
const REG = '/userdisk/miniapp/data/mini_app/pkg/packages.json'
const ICON = '/userdisk/bin/penicon'
const AWK = '/userdisk/bin/penicon.awk'
// 桌面自己和管理器自己都不允许被隐藏，免得点一下把自己弄丢
const BLOCK = { '8080222437664451': 1, '8001796000000001': 1 }

export default {
  name: 'index',
  data() {
    return {
      apps: [],
      dirty: {},
      page: 0,
      tip: '点应用名标记改动，最后按右下角统一生效',
      busy: false,
    }
  },
  computed: {
    pages() {
      const n = Math.ceil(this.apps.length / PER)
      return n > 0 ? n : 1
    },
    pageItems() {
      const s = this.page * PER
      return this.apps.slice(s, s + PER)
    },
    dirtyCount() {
      return Object.keys(this.dirty).length
    },
    applyLabel() {
      const n = this.dirtyCount
      if (!n) return '生效并重启'
      return '生效并重启 ' + n + ' 项'
    },
  },
  mounted() {
    this.reload()
  },
  methods: {
    async sh(cmd) {
      const b = await import('bridge')
      const r = await b.Shell.exec(cmd)
      return (r && r.output) ? String(r.output) : ''
    },
    async reload() {
      try {
        const out = await this.sh('awk -v mode=list -f ' + AWK + ' ' + REG)
        const lines = out.split('\n')
        const arr = []
        for (let i = 0; i < lines.length; i++) {
          const m = lines[i].match(/^(shown|hidden)\s+(.*?)\s+(\d+)\s*$/)
          if (m) {
            if (BLOCK[m[3]]) continue
            arr.push({ hidden: m[1] === 'hidden', name: m[2], appid: m[3] })
          }
        }
        arr.sort(function (a, b) { return a.name.localeCompare(b.name) })
        this.apps = arr
      } catch (e) {
        this.tip = '读取失败: ' + (e && e.message ? e.message : e)
      }
    },
    prev() {
      if (this.page > 0) this.page--
    },
    next() {
      if (this.page < this.pages - 1) this.page++
    },
    toggle(it) {
      if (this.busy) return
      it.hidden = !it.hidden
      this.$set ? this.$set(it, 'hidden', it.hidden) : null
      this.dirty[it.appid] = it.hidden ? 'hide' : 'show'
      // 触发响应式更新
      this.dirty = Object.assign({}, this.dirty)
      this.apps = this.apps.slice(0)
      this.tip = (it.hidden ? '将隐藏 ' : '将恢复 ') + it.name + '，共 ' + this.dirtyCount + ' 项待生效'
    },
    async apply() {
      if (this.busy || !this.dirtyCount) return
      this.busy = true
      this.tip = '正在写入…'
      try {
        const ids = Object.keys(this.dirty)
        for (let i = 0; i < ids.length; i++) {
          const id = ids[i]
          await this.sh('PENICON_KEEP=1 ' + ICON + ' ' + this.dirty[id] + ' ' + id)
          this.tip = '已写入 ' + (i + 1) + '/' + ids.length
        }
        this.tip = '重启中，稍等 10 秒…'
        await this.sh(ICON + ' restart')
      } catch (e) {
        this.tip = '失败: ' + (e && e.message ? e.message : e)
        this.busy = false
      }
    },
  },
}
</script>

<style>
.page {
  width: 100%;
  height: 100%;
  background-color: #0e1420;
  display: flex;
  flex-direction: column;
  padding: 6px 12px;
  box-sizing: border-box;
}
.bar {
  height: 32px;
  display: flex;
  flex-direction: row;
  align-items: center;
}
.title {
  font-size: 24px;
  color: #7ce0c6;
  width: 160px;
}
.pageinfo {
  font-size: 20px;
  color: #8ba0bd;
  flex: 1;
}
.nav {
  width: 46px;
  height: 28px;
  border-radius: 8px;
  background-color: #1d2a3f;
  margin-left: 10px;
  display: flex;
  align-items: center;
  justify-content: center;
}
.navtxt {
  font-size: 24px;
  color: #cfe0f5;
}
.list {
  flex: 1;
  margin-top: 2px;
}
.row {
  height: 30px;
  display: flex;
  flex-direction: row;
  align-items: center;
  border-bottom-width: 1px;
  border-bottom-color: #1b2434;
  border-bottom-style: solid;
}
.nm {
  flex: 1;
  font-size: 21px;
}
.mark {
  width: 18px;
  font-size: 14px;
  color: #f0c419;
  text-align: center;
}
.st {
  width: 90px;
  font-size: 17px;
  text-align: right;
}
.foot {
  height: 30px;
  display: flex;
  flex-direction: row;
  align-items: center;
}
.tiptxt {
  flex: 1;
  font-size: 16px;
  color: #6b7f9b;
}
.apply {
  width: 210px;
  height: 26px;
  border-radius: 8px;
  display: flex;
  align-items: center;
  justify-content: center;
}
.applytxt {
  font-size: 17px;
}
</style>
