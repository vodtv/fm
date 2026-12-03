#!/bin/bash
set -euo pipefail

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

echo '[]' > all-radio.json

# 下载+校验
for item in "${list[@]}"; do
  name="${item%%:*}"
  fm="${item##*:}"
  file="radio-${name}-${fm}.json"
  echo "==== Fetch ${name} fm=${fm} ===="
  curl -s -k -A "Mozilla/5.0" "https://cfss.cc/fm/qt.php?fm=${fm}" > "$file"
  RET=$?
  if [ "$RET" -eq 0 ] && jq . "$file" > /dev/null; then
    echo "✅ $file ok"
  else
    echo "❌ $file 失败！curl 返回=$RET，移除"
    rm -f "$file"
  fi
done

# 生成 README
> README.md
echo "# cfss.cc 初心电台自动抓取" >> README.md
echo "数据源：\`https://cfss.cc/fm/qt.php?fm=ID\`" >> README.md
echo "- 定时：每 12 小时自动抓取，支持手动触发" >> README.md
echo "- JSON 校验：非法 JSON / SSL 失败自动删除" >> README.md
echo "- 仅展示本次抓取成功的条目，点击链接查看 JSON" >> README.md
echo "- 汇总文件：[all-radio.json](all-radio.json)" >> README.md
echo "- 播放列表：[radio.m3u](radio.m3u)" >> README.md
echo "" >> README.md
echo "| 名称 | fm ID | 数据链接 |" >> README.md
echo "| ---- | ---- | ---- |" >> README.md

# 初始化 m3u
echo '#EXTM3U' > radio.m3u

# 处理有效文件
for item in "${list[@]}"; do
  name="${item%%:*}"
  fm="${item##*:}"
  filename="radio-${name}-${fm}.json"
  if [ -f "$filename" ]; then
    name_safe=$(echo "$name" | sed 's/|/\&#124;/g')
    echo "| ${name_safe} | ${fm} | [${filename}](${filename}) |" >> README.md
    jq -s 'add' all-radio.json "$filename" > tmp.json && mv tmp.json all-radio.json

    # 分组 m3u
    jq -r --arg g "$name" '.[] | "#EXTINF:-1,group-title=\"\($g)\",\(.title)\n\(.url)"' "$filename" >> radio.m3u
  fi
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
