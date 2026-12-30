<template>
  <div class="search-box" role="search">
    <input
      ref="input"
      aria-label="Search"
      :value="query"
      :class="{ focused: focused }"
      :placeholder="placeholder"
      autocomplete="off"
      spellcheck="false"
      @input="query = $event.target.value"
      @focus="onFocus"
      @blur="onBlur"
      @keyup.enter="go(focusIndex)"
      @keyup.up="onUp"
      @keyup.down="onDown"
    />
    <ul
      v-if="showSuggestions"
      class="suggestions"
      :class="{ 'align-right': alignRight }"
      @mouseleave="unfocus"
    >
      <li
        v-for="(s, i) in suggestions"
        :key="s.url + i"
        class="suggestion"
        :class="{ focused: i === focusIndex }"
        @mousedown.prevent="go(i)"
        @mouseenter="focus(i)"
      >
        <a :href="s.url" @click.prevent>
          <div class="suggestion-row">
            <div class="page-title">{{ s.title || s.url }}</div>
            <div class="suggestion-content" v-html="s.excerpt" />
          </div>
        </a>
      </li>
    </ul>
  </div>
</template>

<script>
// 运行时动态 import：避免 webpack 把 /pagefind/pagefind.js 当成模块打包
const importPagefind = (url) => new Function("url", "return import(url)")(url);

export default {
  name: "PagefindSearchBox",
  data() {
    return {
      query: "",
      focused: false,
      focusIndex: 0,
      placeholder: "",
      suggestions: null,
    };
  },
  computed: {
    showSuggestions() {
      return this.focused && this.suggestions && this.suggestions.length;
    },
    alignRight() {
      const navCount = (this.$site.themeConfig.nav || []).length;
      const repo = this.$site.repo ? 1 : 0;
      return navCount + repo <= 2;
    },
  },
  watch: {
    query() {
      this.scheduleSearch();
    },
    $lang() {
      this.resetForLang();
    },
  },
  mounted() {
    this.pagefind = null;
    this.pagefindLoading = null;
    this.timer = null;
    this.searchSeq = 0;
    const isEn = String(this.$lang || "").toLowerCase().startsWith("en");
    this.placeholder =
      this.$site.themeConfig.searchPlaceholder || (isEn ? "Search" : "搜索");
  },
  beforeDestroy() {
    clearTimeout(this.timer);
    clearTimeout(this.blurTimer);
  },
  methods: {
    findPageTitle(url) {
      const clean = (url || "").split("#")[0].replace(/index\.html$/, "").replace(/\/+$/, "") || "/";
      const pages = this.$site.pages || [];
      for (let i = 0; i < pages.length; i++) {
        const p = pages[i];
        const pp = (p.path || "").replace(/\/+$/, "") || "/";
        if (pp === clean) return p.title || "";
      }
      return "";
    },
    loadPagefind() {
      if (this.pagefind) return Promise.resolve(this.pagefind);
      if (!this.pagefindLoading) {
        const base = (this.$site.base || "/").replace(/\/+$/, "");
        this.pagefindLoading = importPagefind(base + "/pagefind/pagefind.js")
          .then((pf) => {
            this.pagefind = pf;
            return pf;
          })
          .catch((err) => {
            this.pagefindLoading = null;
            console.warn(
              "[pagefind-search] 未能加载搜索索引，请确认已执行 pagefind 构建步骤",
              err
            );
            return null;
          });
      }
      return this.pagefindLoading;
    },
    async resetForLang() {
      clearTimeout(this.timer);
      this.suggestions = null;
      this.query = "";
      this.focusIndex = 0;
      if (!this.pagefind) return;
      try {
        // 等待 VuePress 更新 <html lang> 后再按新语言重建索引
        await this.$nextTick();
        await this.pagefind.destroy();
        await this.pagefind.init();
      } catch (e) {
        this.pagefind = null;
        this.pagefindLoading = null;
      }
    },
    scheduleSearch() {
      clearTimeout(this.timer);
      if (!this.query || !this.query.trim()) {
        this.suggestions = [];
        this.focusIndex = 0;
        return;
      }
      this.timer = setTimeout(() => this.getSuggestions(this.query), 120);
    },
    async getSuggestions(q) {
      const pf = await this.loadPagefind();
      if (!pf) return;
      const seq = ++this.searchSeq;
      try {
        const search = await pf.search(q);
        const limit = this.$site.themeConfig.searchMaxSuggestions || 10;
        const picked = search.results.slice(0, limit);
        const results = await Promise.all(picked.map((r) => r.data()));
        if (seq !== this.searchSeq) return;
        this.suggestions = results.map((r) => ({
          url: r.url,
          title: (r.meta && r.meta.title) || this.findPageTitle(r.url) || r.url,
          excerpt: r.excerpt || "",
        }));
        this.focusIndex = 0;
      } catch (e) {
        console.warn("[pagefind-search] 搜索失败", e);
      }
    },
    onUp() {
      if (!this.showSuggestions) return;
      if (this.focusIndex > 0) this.focusIndex--;
      else this.focusIndex = this.suggestions.length - 1;
    },
    onDown() {
      if (!this.showSuggestions) return;
      if (this.focusIndex < this.suggestions.length - 1) this.focusIndex++;
      else this.focusIndex = 0;
    },
    focus(i) {
      this.focusIndex = i;
    },
    onFocus() {
      clearTimeout(this.blurTimer);
      this.focused = true;
    },
    onBlur() {
      clearTimeout(this.blurTimer);
      this.blurTimer = setTimeout(() => {
        this.focused = false;
      }, 120);
    },
    unfocus() {
      this.focusIndex = -1;
    },
    go(i) {
      if (!this.showSuggestions) return;
      const s = this.suggestions[i];
      if (!s) return;
      this.$router.push(s.url).catch(() => {});
      this.query = "";
      this.suggestions = null;
      this.focused = false;
      this.focusIndex = 0;
    },
  },
};
</script>

<style lang="stylus">
.search-box
  display inline-block
  position relative
  margin-right 1rem
  input
    cursor text
    width 10rem
    height 2rem
    color lighten($textColor, 25%)
    display inline-block
    border 1px solid darken($borderColor, 10%)
    border-radius 2rem
    font-size 0.9rem
    line-height 2rem
    padding 0 0.5rem 0 2rem
    outline none
    transition all .2s ease
    background #fff url(./assets/search.svg) 0.6rem 0.5rem no-repeat
    background-size 1rem
    &:focus
      cursor auto
      border-color $accentColor
  .suggestions
    background #fff
    min-width 500px
    max-width 700px
    max-height 70vh
    overflow-y auto
    position absolute
    top 2rem
    border 1px solid darken($borderColor, 10%)
    border-radius 6px
    padding 0.4rem
    list-style-type none
    z-index 100
    &.align-right
      right 0
  .suggestion
    line-height 1.4
    border-radius 4px
    cursor pointer
    width 100%
    a
      display block
      white-space normal
      color lighten($textColor, 15%)
      width 100%
      .suggestion-row
        border-collapse collapse
        width 100%
        display table
        .page-title
          width 30%
          border 1px solid $borderColor
          background #f5f5f5
          border-left none
          display table-cell
          text-align right
          padding 5px
          font-weight 600
        .suggestion-content
          border 1px solid $borderColor
          border-right none
          width 70%
          display table-cell
          padding 5px
          font-weight 400
          mark
            background transparent
            color $accentColor
            font-weight 600
    &.focused
      background-color #f3f4f5
@media (max-width: $MQNarrow)
  .search-box
    input
      cursor pointer
      width 0
      border-color transparent
      position relative
      &:focus
        cursor text
        left 0
        width 10rem
@media all and (-ms-high-contrast: none)
  .search-box input
    height 2rem
@media (max-width: $MQNarrow) and (min-width: $MQMobile)
  .search-box
    .suggestions
      left 0
@media (max-width: $MQMobile)
  .search-box
    margin-right 0
    input
      left 1rem
    .suggestions
      right 0
@media (max-width: $MQMobileNarrow)
  .search-box
    .suggestions
      width calc(100vw - 4rem)
    input:focus
      width 8rem
</style>
