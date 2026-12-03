#!/bin/bash

# 电台列表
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

# 清空旧文件
rm -f radio-*.json all-radio.json radio.m3u

ALL_DATA="[]"

for item in "${list[@]}"; do
  name="${item%%:*}"
  fm="${item##*:}"
  outfile="radio-${name}.json"

  echo "===== 抓取【${name}】 fm=${fm} ====="
  raw=$(curl -s -k -A "Mozilla/5.0" "https://cfss.cc/fm/qt.php?fm=${fm}")

  # 校验是不是合法json，并且 .Data 存在
  if echo "$raw" | jq -e '.Data' >/dev/null 2>&1; then
    echo "$raw" | jq '.' > "$outfile"
    echo "✅ ${name} 成功！"

    # 追加到总集合
    ALL_DATA=$(echo "$ALL_DATA" | jq --argjson d "$(echo "$raw" | jq '.Data')" '. + $d')

    # 写入 m3u
    echo "$raw" | jq -r '.Data[] | "#EXTINF:-1,\(.title)\n\(.url)"' >> radio.m3u
  else
    echo "❌ ${name} 解析失败，跳过"
  fi
done

# 输出合并后的全部电台
echo "$ALL_DATA" | jq '.' > all-radio.json

echo -e "\n===== 抓取完成 ====="
ls -la radio-*.json all-radio.json radio.m3u
