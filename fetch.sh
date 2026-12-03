#!/bin/bash

> all-radio.json
# 初始化，放一个空数组
echo "[]" > all-radio.json

declare -a list=(
  "网络台:407"
  "资讯台:433"
  "音乐台:442"
  "交通台:429"
  "经济台:439"
  "文艺台:432"
  "都市台:441"
  "综合台:440"
  "生活台:438"
  "旅游台:435"
  "曲艺台:436"
  "方言台:434"
  "北京:3"
  "重庆:257"
  "四川:259"
  "山东:151"
  "湖南:202"
  "天津:5"
  "河北:7"
  "上海:83"
  "山西:19"
  "辽宁:44"
  "吉林:59"
  "江苏:85"
  "浙江:99"
  "安徽:111"
  "福建:129"
  "江西:139"
  "河南:169"
  "湖北:187"
  "广东:217"
  "广西:239"
  "海南:254"
  "贵州:281"
  "云南:291"
  "陕西:316"
  "甘肃:327"
  "宁夏:351"
  "新疆:357"
  "西藏:308"
  "青海:342"
  "内蒙古:31"
  "黑龙江:69"
)

# 第一步：抓取 + 多重校验
for item in "${list[@]}"; do
  name="${item%%:*}"
  fm="${item##*:}"
  file="radio-${name}-${fm}.json"
  echo "==== Fetch ${name} fm=${fm} ===="

  curl -s -k -A "Mozilla/5.0" "https://cfss.cc/fm/qt.php?fm=${fm}" > "$file"
  RET=$?

  # 1.curl成功 并且 是合法json
  if [ "$RET" -ne 0 ] || ! jq . "$file" > /dev/null 2>&1; then
    echo "❌ ${name}: curl失败或者不是合法json，删除"
    rm -f "$file"
    continue
  fi

  # 2.必须是数组类型
  if ! jq -e 'type == "array"' "$file" > /dev/null 2>&1; then
    echo "❌ ${name}: json不是数组！删除"
    rm -f "$file"
    continue
  fi

  # 3.不能是空数组 []
  if ! jq -e 'length > 0' "$file" > /dev/null 2>&1; then
    echo "❌ ${name}: 数组为空，没有电台！删除"
    rm -f "$file"
    continue
  fi

  echo "✅ $file ok"
done

# 生成 README
> README.md
echo "# cfss.cc 初心电台自动抓取" >> README.md
echo "数据源：\`https://cfss.cc/fm/qt.php?fm=ID\`" >> README.md
echo "- 定时：每 12 小时自动抓取，支持手动触发" >> README.md
echo "- 多层校验：SSL/JSON/数组/非空，坏源自动剔除" >> README.md
echo "- 仅展示本次抓取成功的条目，点击链接查看 JSON" >> README.md
echo "- 汇总文件：[all-radio.json](all-radio.json)" >> README.md
echo "- 播放列表：[radio.m3u](radio.m3u)" >> README.md
echo "" >> README.md
echo "| 名称 | fm ID | 数据链接 |" >> README.md
echo "| ---- | ---- | ---- |" >> README.md

# 初始化 m3u
echo '#EXTM3U' > radio.m3u

# 第二步：遍历有效文件，合并电台 + 生成 m3u
for item in "${list[@]}"; do
  name="${item%%:*}"
  fm="${item##*:}"
  filename="radio-${name}-${fm}.json"

  if [ ! -f "$filename" ]; then
    continue
  fi

  name_safe=$(echo "$name" | sed 's/|/\&#124;/g')
  echo "| ${name_safe} | ${fm} | [${filename}](${filename}) |" >> README.md

  # 【重点！】追加到总数组，并且过滤掉没有 .url 的记录！
  # 取出有 url 的电台数组
  jq '.[] | select(.url != null)' "$filename" > tmp_items.json

  # 合并进 all-radio.json
  jq -s '.[0] + .[1]' all-radio.json tmp_items.json > newall.json
  mv newall.json all-radio.json

  # 生成 m3u：只导出存在 url 的
  jq -r --arg g "$name" '.[] | select(.url != null) | "#EXTINF:-1,group-title=\"\($g)\",\(.title)\n\(.url)"' "$filename" >> radio.m3u
done

# README 尾部
echo "" >> README.md
echo "## 本地测试" >> README.md
echo "\`\`\`bash" >> README.md
echo "curl -s -k -A \"Mozilla/5.0\" \"https://cfss.cc/fm/qt.php?fm=432\" | jq ." >> README.md
echo "\`\`\`" >> README.md
echo "" >> README.md
echo "## 风险提醒" >> README.md
echo "1. 第三方非公开接口，随时可能改版、封禁；" >> README.md
echo "2. 直播 url 带临时 token，会过期；" >> README.md
echo "3. SSL 校验已关闭，仅个人学习使用，请勿高频请求。" >> README.md
