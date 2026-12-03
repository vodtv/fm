#!/bin/bash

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

# 清理旧文件
rm -f radio-*.json all-radio.json radio.m3u README.md

ALL_DATA="[]"
SUCCESS_LIST=()

for item in "${list[@]}"; do
  name="${item%%:*}"
  fm="${item##*:}"
  outfile="radio-${name}.json"

  echo "===== 抓取【${name}】 fm=${fm} ====="
  raw=$(curl -s -k -A "Mozilla/5.0" "https://cfss.cc/fm/qt.php?fm=${fm}")

  if echo "$raw" | jq -e '.Data' >/dev/null 2>&1; then
    echo "$raw" | jq '.' > "$outfile"
    echo "✅ ${name} 成功！"
    ALL_DATA=$(echo "$ALL_DATA" | jq --argjson d "$(echo "$raw" | jq '.Data')" '. + $d')
    echo "$raw" | jq -r '.Data[] | "#EXTINF:-1,\(.title)\n\(.url)"' >> radio.m3u
    SUCCESS_LIST+=("$name")
  else
    echo "❌ ${name} 解析失败，跳过"
  fi
done

# 输出总 json
echo "$ALL_DATA" | jq '.' > all-radio.json

# ========== 自动生成 README.md ==========
TOTAL_RAW=${#list[@]}
TOTAL_OK=${#SUCCESS_LIST[@]}
CHANNEL_COUNT=$(echo "$ALL_DATA" | jq '. | length')

cat > README.md <<MARKDOWN
# 📻 广播电台自动抓取列表

> 本文件由脚本自动生成，请勿手动修改！

## 统计信息
- **配置电台分组数**：\`${TOTAL_RAW}\`
- **成功拉取分组**：\`${TOTAL_OK}\`
- **全部频道数量**：\`${CHANNEL_COUNT}\`

## 输出文件
- \`all-radio.json\`：全部电台合并 JSON
- \`radio.m3u\`：可直接播放的 m3u 播放列表
- \`radio-*.json\`：每个电台分组单独的源文件

## 成功的电台分组
$(for s in "${SUCCESS_LIST[@]}"; do echo "- $s"; done)

## 更新机制
- GitHub Actions 自动定时抓取，也可以手动触发。
MARKDOWN

echo -e "\n===== 抓取 & 生成文档完成 ====="
ls -la radio-*.json all-radio.json radio.m3u README.md
