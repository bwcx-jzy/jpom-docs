#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
gen-menus-en.py — 从服务端菜单定义生成「菜单中英对照表」

来源：jpom-parent/modules/server/src/main/resources/menus/{en-US,zh-CN}/*.json
输出：i18n/menus-en.md

用途：英文文档写「菜单路径」时必须与英文界面完全一致，否则读者按图找不到入口。
改菜单后重跑本脚本即可。
"""
import json, os

BASE = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../jpom-parent/modules/server/src/main/resources/menus"))
OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../i18n/menus-en.md"))


def load(lang, name):
    return json.load(open(os.path.join(BASE, lang, name), encoding="utf-8"))


def main():
    L = []
    L.append("# 菜单中英对照（界面权威来源）")
    L.append("")
    L.append("来源：jpom-parent/modules/server/src/main/resources/menus/ 下的 en-US 与 zh-CN 定义。")
    L.append("英文文档里写菜单路径必须用这里的英文，否则读者按图找不到入口。")
    L.append("生成脚本：python3 script/gen-menus-en.py")
    L.append("")

    pairs = []
    for fname, label in [("index.json", "业务界面（项目运维）"), ("system.json", "系统管理界面")]:
        en = load("en-US", fname)
        zh = load("zh-CN", fname)
        zmap = {x.get("id"): x.get("title") for x in zh}
        L.append("## " + label)
        L.append("")
        L.append("| 一级菜单（中 / 英） | 二级菜单（中 -> 英） |")
        L.append("| --- | --- |")
        for x in en:
            i = x.get("id")
            top = (zmap.get(i) or "?") + " / " + (x.get("title") or "?")
            childs = x.get("childs") or []
            if not childs:
                L.append("| " + top + " | - |")
                pairs.append((zmap.get(i), x.get("title")))
                continue
            zitem = next((z for z in zh if z.get("id") == i), {})
            zc = {c.get("id"): c.get("title") for c in (zitem.get("childs") or [])}
            cells = []
            for c in childs:
                zt = zc.get(c.get("id"), "?")
                cells.append(zt + " -> " + (c.get("title") or "?"))
                pairs.append((zt, c.get("title")))
            L.append("| " + top + " | " + "<br>".join(cells) + " |")
        L.append("")

    L.append("## 译法一致性问题（建议产品侧统一）")
    L.append("")
    L.append("| 现状 | 建议 | 原因 |")
    L.append("| --- | --- | --- |")
    rows = [
        ("Warehouse information", "Repository", "指 Git 仓库，warehouse 是直译"),
        ("List of projects / List of scripts / List of Docker / List of files", "Projects / Scripts / Docker / Files", "同层级风格不统一"),
        ("environement variable", "Environment variables", "拼写错误（少一个 n），且与页面字段不一致"),
        ("My working space", "My Workspace", "与 Workspace 术语不一致"),
        ("Online Construction", "Online Build", "与页面内 Build List / Build History 不一致"),
        ("Monitoring and management", "Monitoring", "冗长，且与 Monitor log 混用"),
        ("Document Management", "File Management", "对应中文是「文件管理」，不是「文档管理」"),
        ("List of node scripts", "Node scripts", "与 Node & Project 的 Node 保持一致"),
    ]
    for a, b, c in rows:
        L.append("| " + a + " | " + b + " | " + c + " |")

    L.append("")
    L.append("## 统计")
    L.append("")
    L.append("- 菜单条目（含二级）：" + str(len(pairs)))
    L.append("- 业务界面一级：" + str(len(load("en-US", "index.json"))))
    L.append("- 系统管理一级：" + str(len(load("en-US", "system.json"))))
    open(OUT, "w", encoding="utf-8").write("\n".join(L) + "\n")
    print("wrote " + OUT + " entries=" + str(len(pairs)))


if __name__ == "__main__":
    main()
