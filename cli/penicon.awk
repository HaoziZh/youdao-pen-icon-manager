# penicon.awk — 由 penicon 调用
# mode=list  : 列出应用与桌面显示状态
# mode=count : 统计 want 匹配到的应用数(用于判定歧义)
# mode=set   : 把 want 对应应用的 props.addDesktop 写成 want 值(val=true/false)

function platlist(  n, keys) {
  n = split("almond_platform apollo_platform cherry_platform coco_platform d2_platform d3_platform exam_platform hermes_platform hermes_plus_platform kiwi_platform mango_platform melon_platform olive_platform orange_platform p6_platform peach_platform pear_platform pineapple_platform plum_platform popcorn_platform x3s_platform y02_1_platform y02_platform y03_platform y05_platform y06_platform y07_platform y08_platform y09_platform y09p_platform y11_platform y24_platform", keys, " ")
  return n
}

function pairstr(v,   n,keys,i,s) {
  n = platlist(keys)
  s = ""
  for (i = 1; i <= n; i++) s = s (i > 1 ? ", " : "") "\"" keys[i] "\": " v
  return s
}

# 定位一个包记录的 [start,end]
function findrec(id,   loc,p,q,rstart,rend,tail) {
  loc = index(buf, "\"appid\": \"" id "\"")
  if (loc == 0) return ""
  rstart = 0; p = 1
  while (1) {
    q = index(substr(buf, p, loc - p + 1), "{\"appid\": \"")
    if (q == 0) break
    rstart = p + q - 1
    p = rstart + 1
  }
  if (rstart == 0) return ""
  FR_START = rstart
  q = index(substr(buf, loc), "},{\"appid\": \"")
  if (q > 0) {
    rend = loc + q - 1
  } else {
    t = substr(buf, loc)
    q = index(t, "}]}")
    if (q == 0) return ""
    rend = loc + q - 1
  }
  return substr(buf, rstart, rend - rstart + 1)
}

function getfield(rec, key,   m, s, e) {
  m = "\"" key "\": \""
  s = index(rec, m)
  if (s == 0) return ""
  s += length(m)
  e = index(substr(rec, s), "\"")
  if (e == 0) return ""
  return substr(rec, s, e - 1)
}

# 判断记录里图标状态: hidden / shown
function iconstate(rec,   m, chunk, n, i, p, k, v) {
  m = "\"addDesktop\": "
  s = index(rec, m)
  if (s == 0) return "shown"
  chunk = substr(rec, s + length(m))
  if (substr(chunk, 1, 1) != "{") {
    if (substr(chunk, 1, 4) == "true") return "shown"
    return "hidden"
  }
  n = split("almond_platform apollo_platform cherry_platform coco_platform d2_platform d3_platform exam_platform hermes_platform hermes_plus_platform kiwi_platform mango_platform melon_platform olive_platform orange_platform p6_platform peach_platform pear_platform pineapple_platform plum_platform popcorn_platform x3s_platform y02_1_platform y02_platform y03_platform y05_platform y06_platform y07_platform y08_platform y09_platform y09p_platform y11_platform y24_platform", keys, " ")
  for (i = 1; i <= n; i++) {
    p = index(chunk, "\"" keys[i] "\": ")
    if (p > 0) {
      v = substr(chunk, p + length("\"" keys[i] "\": "), 5)
      if (index(v, "false") == 1) return "hidden"
    }
  }
  return "shown"
}

{
  buf = buf $0
}

END {
  if (mode == "list") {
    n = split(buf, parts, "\\},\\{")
    for (i = 1; i <= n; i++) {
      id = getfield(parts[i], "appid")
      nm = getfield(parts[i], "name")
      if (id == "") continue
      printf "%-6s %-22s %s\n", iconstate(parts[i]), nm, id
    }
    exit
  }

  if (mode == "count") {
    n = split(buf, parts, "\\},\\{")
    c = 0
    for (i = 1; i <= n; i++) {
      id = getfield(parts[i], "appid")
      nm = getfield(parts[i], "name")
      if (id == "") continue
      if (id == want || nm == want) c++
    }
    print c
    exit
  }

  if (mode == "set") {
    n = split(buf, parts, "\\},\\{")
    target = ""
    for (i = 1; i <= n; i++) {
      id = getfield(parts[i], "appid")
      nm = getfield(parts[i], "name")
      if (id == want || nm == want) { target = id; break }
    }
    if (target == "") { print buf; exit }
    orig = findrec(target)
    if (orig == "") { print buf; exit }
    rec = orig
    ps = pairstr(val)

    if (match(rec, /"addDesktop": *\{[^}]*\}/)) {
      rec = substr(rec, 1, RSTART - 1) "\"addDesktop\": {" ps "}" substr(rec, RSTART + RLENGTH)
    } else if (match(rec, /"addDesktop": *(true|false)/)) {
      rec = substr(rec, 1, RSTART - 1) "\"addDesktop\": {" ps "}" substr(rec, RSTART + RLENGTH)
    } else if (match(rec, /"props": *null/)) {
      rec = substr(rec, 1, RSTART - 1) "\"props\": {\"addDesktop\": {" ps "}}" substr(rec, RSTART + RLENGTH)
    } else if (match(rec, /"props": *\{\}/)) {
      rec = substr(rec, 1, RSTART - 1) "\"props\": {\"addDesktop\": {" ps "}}" substr(rec, RSTART + RLENGTH)
    } else if (match(rec, /"props": *\{/)) {
      rec = substr(rec, 1, RSTART + RLENGTH - 1) " \"addDesktop\": {" ps "}," substr(rec, RSTART + RLENGTH)
    } else {
      rec = substr(rec, 1, length(rec) - 1) ", \"props\": {\"addDesktop\": {" ps "}}" "}"
    }

    out = substr(buf, 1, FR_START - 1) rec substr(buf, FR_START + length(orig))
    print out
    exit
  }
}
