#!/usr/bin/env bash
# build.sh — 按 manifest.json 拼装 Switch 整合包
#
#   ./build.sh check            只解析 tag / 资产名,不下载(验证清单是否有效)
#   ./build.sh build            下载 → 解压 → 叠加 overlay/ → 清理 → 打 zip 到 dist/
#   ./build.sh build --update-lock   接受资产 sha256 的变化并更新 manifest.lock.json
#
# 依赖:bash 3.2+、curl、jq、unzip、zip、shasum(macOS 自带,jq 需自行安装)
# 网络:走环境里的 HTTP(S)_PROXY。不使用 GitHub API(匿名限额 60 次/小时),
#       改为解析 github.com 的重定向和 release 资产页。
set -euo pipefail
cd "$(dirname "$0")"

MANIFEST=manifest.json
LOCK=manifest.lock.json
CACHE=cache
DIST=dist
# 并发下载数(环境变量 JOBS 可改)。GitHub 对短时间大量请求会限流,别设太大。
JOBS=${JOBS:-4}

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*" >&2; }
warn() { printf '\033[1;33mWARN\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31mERR\033[0m  %b\n' "$*" >&2; exit 1; }

for t in curl jq unzip zip shasum; do
  command -v "$t" >/dev/null || die "缺少依赖:$t"
done

urldecode() { printf '%b' "${1//%/\\x}"; }
urlencode() { jq -rn --arg s "$1" '$s|@uri'; }

# 解析 tag。输出 URL 编码后的 tag。第 3 个参数是服务器域名,默认 github.com(Forgejo/Gitea 等也用同样的路径)。
# - 仓库被转移/改名(重定向到另一个 owner/repo,或另一台服务器)时直接报错,防止悄悄换成别人的二进制。
resolve_tag() {
  local repo=$1 tag=$2 host=${3:-github.com} url code redirect got
  if [[ $host == gitlab.com ]]; then
    local api_tag
    if [[ $tag == latest ]]; then api_tag=permalink/latest; else api_tag=$(urlencode "$tag"); fi
    local data
    data=$(curl -fsS --retry 3 --connect-timeout 15 "https://$host/api/v4/projects/$(urlencode "$repo")/releases/$api_tag") || die "$repo: GitLab release 查询失败"
    [[ $(jq -r '._links.self' <<<"$data") == "https://$host/$repo/-/releases/"* ]] || die "$repo: GitLab release 仓库不匹配"
    jq -er '.tag_name | @uri' <<<"$data" || die "$repo: GitLab release 缺少 tag"
    return
  fi
  if [[ $tag == latest ]]; then
    url="https://$host/$repo/releases/latest"
  else
    url="https://$host/$repo/releases/tag/$(urlencode "$tag")"
  fi
  # 429/5xx/000(连接失败)多半是限流或瞬时故障,退避重试几次
  local i
  for i in 1 2 3 4; do
    read -r code redirect < <(curl -sS --retry 3 --retry-delay 2 --connect-timeout 15 \
      -o /dev/null -w '%{http_code} %{redirect_url}\n' "$url") || die "$repo: 请求失败(网络/代理?)"
    case $code in 429|5??|000) sleep $((i * 3)) ;; *) break ;; esac
  done

  if [[ -n $redirect ]]; then
    got=$(sed -E 's#^https://([^/]+/[^/]+/[^/]+)/.*#\1#' <<<"$redirect")
    if [[ $(tr 'A-Z' 'a-z' <<<"$got") != $(tr 'A-Z' 'a-z' <<<"$host/$repo") ]]; then
      die "$host/$repo 已被重定向到 $got ——仓库可能被转移。请人工确认新仓库可信后再改 manifest。"
    fi
    [[ $tag == latest ]] && { echo "${redirect##*/tag/}"; return; }
  fi
  case $code in
    200|301|302|303) [[ $tag == latest ]] && die "$repo: 解析 latest 失败(HTTP $code)"; urlencode "$tag" ;;
    404) die "$repo: 找不到 tag '$tag'" ;;
    *)   die "$repo: HTTP $code" ;;
  esac
}

# 列出某 tag 的资产路径(每行一个:/owner/repo/releases/download/<tag>/<name>)
list_assets() {
  local repo=$1 tag_enc=$2 host=${3:-github.com} out="" i
  # GitHub 在短时间内大量请求时偶尔返回空页/错误,所以重试几次(间隔递增)
  for i in 1 2 3 4; do
    if [[ $host == github.com ]]; then
      out=$(curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 15 \
        "https://github.com/$repo/releases/expanded_assets/$tag_enc" \
        | grep -oE 'href="/[^"]+/releases/download/[^"]+"' | sed -E 's/^href="//; s/"$//') || true
    elif [[ $host == gitlab.com ]]; then
      out=$(curl -fsS --retry 3 --connect-timeout 15 "https://$host/api/v4/projects/$(urlencode "$repo")/releases/$tag_enc" |
        jq -r --arg prefix "https://$host/$repo/-/releases/$tag_enc/downloads/" '.assets.links[]?.direct_asset_url | select(startswith($prefix)) | ltrimstr("https://gitlab.com")') || true
    else
      # Forgejo/Gitea 没有 expanded_assets 页面,用它的 API 取该 tag 的资产下载地址
      out=$(curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 15 \
        "https://$host/api/v1/repos/$repo/releases/tags/$tag_enc" \
        | jq -r --arg h "https://$host" '.assets[]?.browser_download_url | ltrimstr($h)') || true
    fi
    [[ -n $out ]] && break
    sleep $((i * 3))
  done
  [[ -n $out ]] || die "$repo@$tag_enc: 重试 4 次仍没有解析到任何资产(可能被限流,稍后再试)"
  echo "$out"
}

# 用正则匹配资产(按解码后的文件名)。必须恰好 1 个,否则报错。
match_asset() {
  local assets=$1 pattern=$2 line name hits="" n=0
  while IFS= read -r line; do
    name=$(urldecode "${line##*/}")
    if [[ $name =~ $pattern ]]; then hits+="$line"$'\n'; n=$((n+1)); fi
  done <<<"$assets"
  (( n == 1 )) || die "资产正则 '$pattern' 匹配到 $n 个(需要恰好 1 个)。候选:$(echo "$assets" | sed 's#.*/##' | tr '\n' ' ')"
  printf '%s' "${hits%$'\n'}"
}

resolve_component() { # repo tag pattern [host] → "tag_enc|path"
  local tag_enc assets path
  tag_enc=$(resolve_tag "$1" "$2" "${4:-github.com}") || exit 1
  assets=$(list_assets "$1" "$tag_enc" "${4:-github.com}") || exit 1
  path=$(match_asset "$assets" "$3") || exit 1
  echo "$tag_enc|$path"
}

sha256() { shasum -a 256 "$1" | awk '{print $1}'; }

lock_get() { [[ -f $LOCK ]] && jq -r --arg id "$1" --arg k "$2" '.[$id][$k] // empty' "$LOCK" || true; }
lock_set() { # id repo tag asset sha
  local tmp; tmp=$(mktemp)
  [[ -f $LOCK ]] || echo '{}' > "$LOCK"
  jq --arg id "$1" --arg repo "$2" --arg tag "$3" --arg asset "$4" --arg sha "$5" \
    '.[$id] = {repo:$repo, tag:$tag, asset:$asset, sha256:$sha}' "$LOCK" > "$tmp" && mv "$tmp" "$LOCK"
}

download() { # id tag_enc path [host] → echoes local file
  local id=$1 tag_enc=$2 path=$3 host=${4:-github.com} name dir file
  name=$(urldecode "${path##*/}")
  dir="$CACHE/$id/$tag_enc"; file="$dir/$name"
  if [[ ! -s $file ]]; then
    mkdir -p "$dir"
    log "下载 $id: $name"
    curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 15 -o "$file.part" "https://$host$path" \
      && mv "$file.part" "$file" || die "下载失败:$id"
  fi
  echo "$file"
}

apply_post() { # component-json
  local c=$1 op src dst
  while IFS= read -r op; do
    [[ -n $op ]] || continue
    if jq -e 'has("move") or has("copy")' >/dev/null <<<"$op"; then
      local glob verb to
      if jq -e 'has("move")' >/dev/null <<<"$op"; then verb=mv; glob=$(jq -r .move <<<"$op"); else verb=cp; glob=$(jq -r .copy <<<"$op"); fi
      to=$(jq -r .to <<<"$op")
      # shellcheck disable=SC2086
      src=$(cd "$STAGE" && ls -1 $glob 2>/dev/null | head -n1 || true)
      [[ -n $src ]] || die "post: 找不到 $glob"
      mkdir -p "$STAGE/$(dirname "$to")"
      "$verb" "$STAGE/$src" "$STAGE/$to"
    elif jq -e 'has("rm")' >/dev/null <<<"$op"; then
      # shellcheck disable=SC2046
      (cd "$STAGE" && rm -rf $(jq -r .rm <<<"$op"))
    fi
  done < <(jq -c '.post[]?' <<<"$c")
}

install_component() { # component-json file
  local c=$1 file=$2 type dest rc=0
  type=$(jq -r '.type // "zip"' <<<"$c")
  case $type in
    zip)
      local excl=() e strip target tmp=""
      while IFS= read -r e; do [[ -n $e ]] && excl+=("$e"); done < <(jq -r '.exclude[]?' <<<"$c")
      # strip:zip 外层多套了一层目录(如 emuiibo 的 SdOut/)时,先解到临时目录,再把该目录的内容铺到 SD 根
      strip=$(jq -r '.strip // empty' <<<"$c"); target=$STAGE
      if [[ -n $strip ]]; then tmp=$(mktemp -d); target=$tmp; fi
      if (( ${#excl[@]} )); then
        unzip -q -o "$file" -d "$target" -x "${excl[@]}" || rc=$?
      else
        unzip -q -o "$file" -d "$target" || rc=$?
      fi
      (( rc == 0 || rc == 1 )) || die "解压失败($rc):$file"   # rc=1 仅为警告
      if [[ -n $strip ]]; then
        [[ -d $tmp/$strip ]] || die "zip 里没有外层目录 '$strip':$file"
        cp -R "$tmp/$strip/." "$STAGE/"; rm -rf "$tmp"
      fi ;;
    zipfile)  # 只取 zip 里的某一个文件,放到 dest(zip 的目录结构与 SD 布局对不上时用)
      local member
      member=$(jq -r '.member // empty' <<<"$c"); dest=$(jq -r '.dest // empty' <<<"$c")
      [[ -n $member && -n $dest ]] || die "type=zipfile 需要 member 和 dest"
      mkdir -p "$STAGE/$(dirname "$dest")"
      unzip -p "$file" "$member" > "$STAGE/$dest" || die "zip 里找不到 $member:$file"
      [[ -s $STAGE/$dest ]] || die "提取到的文件为空:$member" ;;
    file)
      dest=$(jq -r '.dest // empty' <<<"$c"); [[ -n $dest ]] || die "type=file 需要 dest"
      mkdir -p "$STAGE/$(dirname "$dest")"; cp "$file" "$STAGE/$dest" ;;
    *) die "未知 type: $type" ;;
  esac
  apply_post "$c"
}

# 解析并下载一个组件。在子 shell 里并发执行,结果写进 $out:
#   OK|<tag_enc>|<资产路径>|<本地文件>   或   ERR
# check 模式只解析,不下载(本地文件留空)。
fetch_component() { # id repo tag pattern out mode host
  local id=$1 repo=$2 tag=$3 pattern=$4 out=$5 mode=$6 host=${7:-github.com} res tag_enc path file=""
  if ! res=$(resolve_component "$repo" "$tag" "$pattern" "$host"); then echo ERR > "$out"; return 1; fi
  tag_enc=${res%%|*}; path=${res#*|}
  if [[ $mode == build ]]; then
    file=$(download "$id" "$tag_enc" "$path" "$host") || { echo ERR > "$out"; return 1; }
  fi
  echo "OK|$tag_enc|$path|$file" > "$out"
}

# 并发槽位:pids 是正在跑的子进程(空格分隔)。bash 3.2 没有 wait -n,所以轮询 kill -0。
pids=""
reap()       { local p np=""; for p in $pids; do kill -0 "$p" 2>/dev/null && np="$np $p"; done; pids=$np; }
slots_free() { reap; set -- $pids; (( $# < JOBS )); }

# 打包前校验暂存区:
#   1. manifest.json 的 required_files 必须都存在且非空
#   2. hekate 的 ini 里引用的 icon/payload/fss0/logopath 文件必须存在
#   3. atmosphere/contents 下每个系统模块目录必须有 exefs.nsp
#   4. 开机自启模块集合必须等于 boot2_flags
#   5. 不能有超过 FAT32 上限(4GiB-1)的文件、不能有 FAT 不允许的文件名字符
# 全部问题一次性列出,有任何一条就中止,不出包。
verify_stage() {
  local errs=0 f p ini d bad
  log "校验暂存区"

  while IFS= read -r f; do
    [[ -n $f ]] || continue
    [[ -s $STAGE/$f ]] || { printf '  缺失或为空:%s\n' "$f" >&2; errs=$((errs + 1)); }
  done < <(jq -r '.required_files[]?' "$MANIFEST")

  for ini in "$STAGE/bootloader/hekate_ipl.ini" "$STAGE"/bootloader/ini/*.ini; do
    [[ -f $ini ]] || continue
    # ini 可能是 CRLF,先去掉 \r;以 ; 开头的注释行不会被匹配
    while IFS= read -r p; do
      [[ -n $p ]] || continue
      [[ -e $STAGE/$p ]] || { printf '  %s 引用了不存在的文件:%s\n' "${ini#$STAGE/}" "$p" >&2; errs=$((errs + 1)); }
    done < <(tr -d '\r' < "$ini" | sed -nE 's/^[[:space:]]*(icon|payload|fss0|logopath)=[[:space:]]*(.*[^[:space:]])[[:space:]]*$/\2/p')
  done

  for d in "$STAGE"/atmosphere/contents/*/; do
    [[ -d $d ]] || continue
    [[ -f $d/exefs.nsp ]] || { printf '  系统模块缺少 exefs.nsp:%s\n' "${d#$STAGE/}" >&2; errs=$((errs + 1)); }
  done

  # 开机自启(boot2.flag)的系统模块必须恰好等于 manifest.json 的 boot2_flags。
  # 防止组件升级后悄悄多出自启模块,也防止误删 nx-ovlloader 的标志(没有它浮窗菜单呼不出来)。
  if jq -e 'has("boot2_flags")' "$MANIFEST" >/dev/null; then
    local want have extra missing
    want=$(jq -r '.boot2_flags[]' "$MANIFEST" | tr 'A-Z' 'a-z' | sort)
    have=$(find "$STAGE/atmosphere/contents" -type f -name boot2.flag 2>/dev/null | sed -E 's#.*/contents/([^/]+)/flags/boot2\.flag#\1#' | tr 'A-Z' 'a-z' | sort)
    extra=$(comm -13 <(echo "$want") <(echo "$have"))
    missing=$(comm -23 <(echo "$want") <(echo "$have"))
    [[ -z $extra ]]   || { printf '  多出了开机自启的模块(boot2.flag):%s\n' "$(echo $extra)" >&2; errs=$((errs + 1)); }
    [[ -z $missing ]] || { printf '  缺少应有的开机自启标志:%s\n' "$(echo $missing)" >&2; errs=$((errs + 1)); }
  fi

  bad=$(find "$STAGE" -type f -size +4294967295c 2>/dev/null | head -3)
  [[ -z $bad ]] || { printf '  超过 FAT32 单文件上限(4GiB):\n%s\n' "$bad" >&2; errs=$((errs + 1)); }
  bad=$(find "$STAGE" -name '*[<>:"|?*\\]*' 2>/dev/null | head -3)
  [[ -z $bad ]] || { printf '  文件名含 FAT 不允许的字符:\n%s\n' "$bad" >&2; errs=$((errs + 1)); }

  (( errs == 0 )) || die "校验失败:$errs 处问题(见上),未生成 zip"
  log "校验通过"
}

# ---------------------------------------------------------------------------
cmd=${1:-build}; update_lock=0
[[ ${2:-} == --update-lock ]] && update_lock=1
[[ $cmd == check || $cmd == build || $cmd == sources ]] || die "用法: $0 [check|build [--update-lock]|sources]"

# sources:不联网,由 manifest + lock 生成 SOURCES.md,供人工核对每个下载来源
if [[ $cmd == sources ]]; then
  lockfile=$LOCK; [[ -f $lockfile ]] || { lockfile=$(mktemp); echo '{}' > "$lockfile"; }
  jq -r --slurpfile lock "$lockfile" '
    . as $m | ($lock[0]) as $l
    | ([$m.components[] | select(.enabled != false)] | length) as $on
    | ([$m.components[] | select(.enabled == false)] | length) as $off
    | "# 依赖来源清单",
      "",
      "> 由 `./build.sh sources` 根据 manifest.json 与 manifest.lock.json 生成,请勿手改。",
      "",
      "共 \($m.components|length) 个组件,来自 \([$m.components[]|((.host // "github.com") + "/" + .repo)|ascii_downcase]|unique|length) 个不同的仓库:启用 \($on) 个,禁用 \($off) 个。",
      "sha256 是首次下载时记录的值;GitHub 页面上若显示 digest,可与之对照。非 GitHub 来源会在仓库行里标出服务器。",
      "",
      ($m.components[] as $c
        | ($l[$c.id] // {}) as $k
        | ($k.tag // $c.tag) as $tag
        | ($c.host // "github.com") as $h
        | "## \($c.id)" + (if $c.enabled == false then "(已禁用)" else "" end),
          "",
          (if $c.variant then "- 整合包版本: \($c.variant)" else empty end),
          (if $c.purpose then "- 用途: \($c.purpose)" else empty end),
          "- 仓库: https://\($h)/\($c.repo)",
          (if $tag == "latest"
             then "- 版本: latest(尚未解析)"
             else "- 版本: \($tag) — https://\($h)/\($c.repo)/" + (if $h == "gitlab.com" then "-/releases/" else "releases/tag/" end) + ($tag|@uri) end),
          (if $k.asset
             then "- 文件: \($k.asset)\n- 下载: https://\($h)/\($c.repo)/" + (if $h == "gitlab.com" then "-/releases/\($tag|@uri)/downloads/" else "releases/download/\($tag|@uri)/" end) + "\($k.asset|@uri)\n- sha256: \($k.sha256)"
             else "- 文件匹配规则: \($c.asset)" end),
          (if ($c.type // "zip") == "file"
             then "- 安装: 单文件 → \($c.dest)"
             else "- 安装: 解压到 SD 卡根目录" + (if $c.exclude then "(排除 " + ($c.exclude|join(", ")) + ")" else "" end) end),
          (if $c.post then "- 解压后处理: " + ([$c.post[] | tojson] | join(" ; ")) else empty end),
          (if $c.note then "- 备注: \($c.note)" else empty end),
          "")
  ' "$MANIFEST" > SOURCES.md
  log "已生成 SOURCES.md($(grep -c '^## ' SOURCES.md) 个组件)"
  exit 0
fi

if [[ $cmd == build ]]; then
  rm -rf build; mkdir -p build/packages "$DIST" "$CACHE"
fi

[[ $JOBS =~ ^[1-9][0-9]*$ ]] || die "JOBS 必须是正整数:$JOBS"
WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT

# 不能写 '.enabled // true':jq 里 false // true 的结果是 true
is_disabled() { [[ $(jq -r 'if .enabled == false then "off" else "on" end' <<<"$1") == off ]]; }

# 阶段 1:并发解析 + 下载(最多 JOBS 个同时进行)。每个子任务的输出写进 $WORK/<id>.log,
# 阶段 2 按清单顺序回放,所以终端输出不会交错。
what=解析; [[ $cmd == build ]] && what=解析并下载
log "$what(并发 $JOBS)"
while IFS= read -r -u 3 c; do
  is_disabled "$c" && continue
  id=$(jq -r .id <<<"$c")
  while ! slots_free; do sleep 0.2; done
  ( fetch_component "$id" "$(jq -r .repo <<<"$c")" "$(jq -r '.tag // "latest"' <<<"$c")" \
      "$(jq -r .asset <<<"$c")" "$WORK/$id.res" "$cmd" "$(jq -r '.host // "github.com"' <<<"$c")" ) 2> "$WORK/$id.log" &
  pids="$pids $!"
done 3< <(jq -c '.components[]' "$MANIFEST")
wait

# 阶段 2:按清单顺序回放结果、校验下载并更新锁文件。
fail=0
while IFS= read -r -u 3 c; do
  id=$(jq -r .id <<<"$c"); repo=$(jq -r .repo <<<"$c")
  if is_disabled "$c"; then
    printf '  %-22s (disabled) %s\n' "$id" "$(jq -r '.note // ""' <<<"$c" | cut -c1-60)"; continue
  fi

  [[ -s $WORK/$id.log ]] && cat "$WORK/$id.log" >&2
  IFS='|' read -r st tag_enc path file < "$WORK/$id.res" || st=ERR
  if [[ $st != OK ]]; then
    fail=$((fail+1)); printf '  %-22s \033[1;31mFAILED\033[0m\n' "$id"; continue
  fi
  name=$(urldecode "${path##*/}"); tag_dec=$(urldecode "$tag_enc")

  if [[ $cmd == check ]]; then
    printf '  %-22s %-14s %s\n' "$id" "$tag_dec" "$name"; continue
  fi
  (( fail == 0 )) || continue   # 已有组件失败:只把剩下的结果报完

  sha=$(sha256 "$file")
  locked=$(lock_get "$id" sha256)
  if [[ -n $locked && $(lock_get "$id" tag) == "$tag_dec" && $(lock_get "$id" asset) == "$name" && $locked != "$sha" ]]; then
    (( update_lock )) || die "$id: 同 tag 同文件名的 sha256 变了(资产被替换?)\n  lock: $locked\n  now : $sha\n确认无误后加 --update-lock"
  fi
  lock_set "$id" "$repo" "$tag_dec" "$name" "$sha"
done 3< <(jq -c '.components[]' "$MANIFEST")

if [[ $cmd == check ]]; then
  (( fail == 0 )) && log "check 完成:全部可解析" || { warn "check 完成:$fail 项失败"; exit 1; }
  exit 0
fi
(( fail == 0 )) || die "$fail 个组件解析/下载失败(见上),未生成 zip"

# 两版共用已校验的下载，各自按清单顺序安装到独立目录。
while IFS= read -r variant; do
  STAGE="build/$variant"
  mkdir -p "$STAGE"
  while IFS= read -r c; do
    id=$(jq -r .id <<<"$c")
    IFS='|' read -r _ tag_enc _ file < "$WORK/$id.res"
    log "安装 $id ($(urldecode "$tag_enc")) → $variant"
    install_component "$c" "$file"
  done < <(jq -c --arg variant "$variant" '.components[] | select(.enabled != false and (.variant == null or .variant == $variant))' "$MANIFEST")

  log "叠加 overlay/ → $variant"
  cp -R overlay/. "$STAGE/"
  find "$STAGE" -name .DS_Store -delete

  # 联机模块目录是共用的，检查选中版的应用和 overlay，并排除另一版独有的文件。
  while IFS= read -r path; do
    [[ -s "$STAGE/$path" ]] || die "$variant: 缺少 $path"
  done < <(jq -r --arg variant "$variant" '.components[] | select(.variant == $variant) | .required_files[]?' "$MANIFEST")
  while IFS= read -r path; do
    [[ ! -e "$STAGE/$path" ]] || die "$variant: 混入另一版的文件 $path"
  done < <(jq -r --arg variant "$variant" '
    [.components[] | select(.variant == $variant) | .required_files[]?] as $required
    | [.components[] | select(.variant != null and .variant != $variant) | .required_files[]?]
    | . - $required | .[]
  ' "$MANIFEST")

  ams_ver=$(lock_get atmosphere tag); [[ -n $ams_ver ]] || die "manifest 里没有 id=atmosphere 的组件"
  fw=$(jq -r '.target_firmware // empty' "$MANIFEST")
  mkdir -p "$STAGE/config/mypack"
  jq --arg date "$(date -u +%FT%TZ)" --arg ams "$ams_ver" --arg fw "$fw" --arg variant "$variant" \
    '{pack:.name, ams:$ams, built_at:$date, variant:$variant} + (if $fw != "" then {firmware:$fw} else {} end)' "$MANIFEST" \
    > "$STAGE/config/mypack/build-info.json"

  verify_stage
  name="$(jq -r .name "$MANIFEST")-$ams_ver${fw:+-fw$fw}-$variant.zip"
  ( cd "$STAGE" && zip -qr -X "../../build/packages/$name" . )
done < <(jq -r '[.components[] | select(.enabled != false) | .variant // empty] | unique[]' "$MANIFEST")

# 两版全部校验通过后才把产物移入 dist。
for archive in build/packages/*.zip; do
  out="$DIST/${archive##*/}"
  mv "$archive" "$out"
  log "完成:$out ($(du -h "$out" | awk '{print $1}'),$(unzip -Z1 "$out" | grep -vc '/$') 个文件)"
done
