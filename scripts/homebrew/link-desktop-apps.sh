#!/usr/bin/env bash
# 把 brew 装在 prefix/share 下的 Linux 桌面入口与图标软链到用户 XDG 目录，
# 让 GNOME 应用菜单能发现（Ubuntu 的 XDG_DATA_DIRS 不含 brew prefix 的 share）。
# 全部为用户级操作，无需 sudo；只管理本脚本创建的软链，不覆盖用户已有文件。
set -euo pipefail

SELF="$(readlink -f "$0")"
SCRIPT_DIR="$(dirname "$SELF")"

DRY_RUN=0
QUIET=0
CMD=""

die() { printf '错误: %s\n' "$*" >&2; exit 1; }
log() { [[ $QUIET -eq 1 ]] || printf '%s\n' "$*"; }

usage() {
  cat <<'EOS'
用法: link-desktop-apps.sh [选项] [子命令]

子命令（默认 link）:
  link           扫描 brew 桌面入口并软链到 ~/.local/share，安装时记录清单
  unlink         只删除清单内由本脚本创建的软链
  status         列出各入口状态与 systemd unit 状态（纯报告）
  install-unit   先 link，再安装用户级 systemd path+timer 自动重链
  remove-unit    停用并删除 systemd unit，不影响已有桌面软链

选项:
  --dry-run      只打印将要执行的操作
  --quiet        systemd service 调用时抑制普通输出
  -h, --help     显示本帮助
EOS
}

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --quiet|-q) QUIET=1 ;;
    -h|--help) usage; exit 0 ;;
    -*) die "未知选项: $arg" ;;
    *)
      [[ -z $CMD ]] || die "多余参数: $arg（子命令只能有一个）"
      CMD="$arg"
      ;;
  esac
done
[[ -z $CMD ]] && CMD=link

# 跨平台：tap 在 macOS 也会被 clone，那里不需要 XDG 集成，静默跳过。
case "$(uname -s)" in
  Linux) ;;
  *) exit 0 ;;
esac

# systemd service 的 PATH 很精简，不能依赖 PATH 里的 brew。
BREW=""
if command -v brew >/dev/null 2>&1; then
  BREW="$(command -v brew)"
else
  for candidate in /home/linuxbrew/.linuxbrew/bin/brew /usr/local/bin/brew /opt/homebrew/bin/brew; do
    if [[ -x $candidate ]]; then BREW="$candidate"; break; fi
  done
fi
PREFIX=""
[[ -n $BREW ]] && PREFIX="$("$BREW" --prefix 2>/dev/null || true)"

SRC="$PREFIX/share/applications"
DST="$HOME/.local/share/applications"
ICON_DST="$HOME/.local/share/icons/hicolor"
MANIFEST="$DST/.brew-desktop-link.manifest"
SHIM="$HOME/.local/bin/brew-desktop-link"
UNIT_DIR="$HOME/.config/systemd/user"
UNIT_BASE="brew-desktop-link"

if [[ -z $PREFIX || ! -d $SRC ]]; then
  log "未发现带桌面入口的 Homebrew Linux 安装，跳过"
  exit 0
fi

act() {
  if [[ $DRY_RUN -eq 1 ]]; then
    printf '[dry-run] %q ' "$@"; printf '\n'
  else
    "$@"
  fi
}

refresh_caches() {
  [[ $DRY_RUN -eq 1 ]] && return 0
  if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$DST" >/dev/null 2>&1 || true
  fi
  if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f -t "$ICON_DST" >/dev/null 2>&1 || true
  fi
}

# 官方 cask 只装 CLI、不带 .desktop 的 AI IDE：补一个原生 Wayland 入口。
# 写到 prefix/share，走下面常规软链流程；不覆盖已有入口，兼容将来官方自带。
ensure_cask_desktop_entries() {
  local bin="$PREFIX/bin/trae-cn"
  local desktop="$SRC/trae-cn.desktop"
  local icon_dst="$PREFIX/share/icons/hicolor/512x512/apps/trae-cn.png"
  local icon_src

  [[ -x $bin ]] || return 0
  desktop_source trae-cn.desktop >/dev/null 2>&1 && return 0

  if [[ $DRY_RUN -eq 1 ]]; then
    printf '[dry-run] 生成 %s\n' "$desktop"
  else
    mkdir -p "$SRC"
    cat > "$desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Trae CN
GenericName=AI IDE
Comment=AI IDE and work platform by ByteDance (Chinese version)
Exec=$bin --ozone-platform=wayland %F
Icon=trae-cn
Terminal=false
StartupNotify=true
Categories=Development;IDE;
EOF
  fi

  # 图标取自 cask 解压目录；brew 升级换版本目录后，这里保持一份稳定副本。
  if [[ ! -e $icon_dst ]]; then
    icon_src="$(find "$PREFIX/Caskroom/trae-cn" -path '*/resources/app/resources/linux/code.png' -print -quit 2>/dev/null || true)"
    if [[ -n $icon_src ]]; then
      if [[ $DRY_RUN -eq 1 ]]; then
        printf '[dry-run] 复制图标 %s\n' "$icon_dst"
      else
        mkdir -p "${icon_dst%/*}"
        cp -f -- "$icon_src" "$icon_dst"
      fi
    fi
  fi
}

# 目标必须是 prefix 下的稳定路径，不能是 Cellar 版本目录。
desktop_target_ok() {
  case "$1" in
    "$PREFIX/share/applications/"*) return 0 ;;
    "$PREFIX/opt/"*/share/applications/*) return 0 ;;
    *) return 1 ;;
  esac
}
icon_target_ok() {
  case "$1" in
    "$PREFIX/share/icons/hicolor/"*|"$PREFIX/share/pixmaps/"*) return 0 ;;
    "$PREFIX/opt/"*/share/icons/hicolor/*|"$PREFIX/opt/"*/share/pixmaps/*) return 0 ;;
    *) return 1 ;;
  esac
}

desktop_source() {
  if [[ -e $SRC/$1 ]]; then printf '%s' "$SRC/$1"; return 0; fi
  local f
  for f in "$PREFIX"/opt/*/share/applications/"$1"; do
    if [[ -e $f ]]; then printf '%s' "$f"; return 0; fi
  done
  return 1
}

read_manifest() {
  managed=()
  if [[ -f $MANIFEST ]]; then
    local line
    while IFS= read -r line || [[ -n $line ]]; do
      [[ -n $line ]] && managed["$line"]=1
    done < "$MANIFEST"
  fi
}

write_manifest() {
  [[ $DRY_RUN -eq 1 ]] && return 0
  local tmp="${MANIFEST}.tmp.$$"
  if ((${#managed[@]})); then
    printf '%s\n' "${!managed[@]}" | LC_ALL=C sort > "$tmp"
  else
    : > "$tmp"
  fi
  mv -f "$tmp" "$MANIFEST"
}

# 清单条目若已被换成非软链、目标被改、或源消失（brew uninstall），清掉。
prune_manifest() {
  local key kind rel local_path target source
  for key in "${!managed[@]}"; do
    kind="${key%%:*}"
    rel="${key#*:}"
    if [[ $kind == desktop ]]; then
      local_path="$DST/$rel"
      [[ -L $local_path ]] || { log "PRUNE 非软链: $rel"; unset "managed[$key]"; continue; }
      target="$(readlink "$local_path")"
      desktop_target_ok "$target" || { log "PRUNE 目标异常: $rel"; unset "managed[$key]"; continue; }
      source="$(desktop_source "$rel" || true)"
      [[ -n $source ]] || { act rm -f -- "$local_path"; log "PRUNE 源已消失: $rel"; unset "managed[$key]"; continue; }
    else
      local_path="$ICON_DST/$rel"
      [[ -L $local_path ]] || { log "PRUNE 非软链: $rel"; unset "managed[$key]"; continue; }
      target="$(readlink "$local_path")"
      icon_target_ok "$target" || { log "PRUNE 目标异常: $rel"; unset "managed[$key]"; continue; }
      source=""
      case "$rel" in
        */apps/*)
          if [[ -e $PREFIX/share/icons/hicolor/$rel ]]; then
            source="$PREFIX/share/icons/hicolor/$rel"
          elif [[ -e $PREFIX/share/pixmaps/$(basename "$rel") ]]; then
            source="$PREFIX/share/pixmaps/$(basename "$rel")"
          fi
          ;;
      esac
      [[ -n $source ]] || { act rm -f -- "$local_path"; log "PRUNE 源已消失: $rel"; unset "managed[$key]"; continue; }
    fi
  done
}

link_entry() {
  # $1=源 $2=目标 $3=清单key $4=目标校验函数名
  local src="$1" dst="$2" key="$3" checker="$4" target
  if [[ ! -e $dst && ! -L $dst ]]; then
    act ln -s -- "$src" "$dst"
    managed["$key"]=1
    linked=$((linked+1))
    log "+ $key"
    return
  fi
  if [[ -L $dst ]]; then
    target="$(readlink "$dst")"
    if [[ $target == "$src" ]] || "$checker" "$target"; then
      if [[ -n ${managed[$key]+x} ]]; then
        return  # 本脚本管理、且仍正确
      fi
      log "EXTERNAL-LINK $key（用户已有软链，保留）"
      external=$((external+1))
    else
      log "CONFLICT-SYMLINK $key -> $target（跳过）"
      conflict=$((conflict+1))
    fi
    return
  fi
  log "CONFLICT-FILE $key（真实文件/目录，未覆盖）"
  conflict=$((conflict+1))
}

# desktop 里 Icon= 是纯主题名时，按名字精确软链对应图标；绝对路径则不处理。
link_icons() {
  local desktop="$1" icon src size rel dst key
  icon="$(grep -m1 '^Icon=' "$desktop" 2>/dev/null | cut -d= -f2- | tr -d '\r' || true)"
  [[ -n $icon && $icon != */* ]] || return 0

  local -A seen=()
  for src in \
    "$PREFIX"/share/icons/hicolor/*/apps/"$icon".* \
    "$PREFIX"/share/pixmaps/"$icon".* \
    "$PREFIX"/opt/*/share/icons/hicolor/*/apps/"$icon".* \
    "$PREFIX"/opt/*/share/pixmaps/"$icon".*; do
    [[ -e $src ]] || continue
    case "$src" in
      */share/icons/hicolor/*/apps/*)
        size="$(basename "$(dirname "$(dirname "$src")")")"
        rel="$size/apps/$(basename "$src")"
        ;;
      */share/pixmaps/*)
        size="48x48"
        rel="48x48/apps/$(basename "$src")"
        ;;
      *) continue ;;
    esac
    [[ -z ${seen[$rel]+x} ]] || continue
    seen["$rel"]=1
    key="icon:$rel"
    dst="$ICON_DST/$rel"
    act mkdir -p "${dst%/*}"
    link_entry "$src" "$dst" "$key" icon_target_ok
  done
}

cmd_link() {
  ensure_cask_desktop_entries
  local linked=0 external=0 conflict=0
  declare -A managed=()
  read_manifest
  prune_manifest

  act mkdir -p "$DST" "$ICON_DST"
  shopt -s nullglob
  local f n source
  for f in "$SRC"/*.desktop "$PREFIX"/opt/*/share/applications/*.desktop; do
    n="${f##*/}"
    # 同名时 prefix/share 优先，避免 opt 回退重复处理
    if [[ $f != "$SRC/$n" && -e $SRC/$n ]]; then continue; fi
    source="$(desktop_source "$n" || true)"
    [[ -n $source ]] || continue
    link_entry "$source" "$DST/$n" "desktop:$n" desktop_target_ok
    link_icons "$source"
  done
  shopt -u nullglob

  write_manifest
  refresh_caches
  log "完成: linked=$linked external=$external conflict=$conflict managed=${#managed[@]}"
}

cmd_unlink() {
  local removed=0
  declare -A managed=()
  read_manifest
  local key kind rel local_path target
  for key in "${!managed[@]}"; do
    kind="${key%%:*}"
    rel="${key#*:}"
    if [[ $kind == desktop ]]; then
      local_path="$DST/$rel"
      checker=desktop_target_ok
    else
      local_path="$ICON_DST/$rel"
      checker=icon_target_ok
    fi
    if [[ ! -L $local_path ]]; then
      log "跳过（已非软链）: $rel"
      continue
    fi
    target="$(readlink "$local_path")"
    if ! "$checker" "$target"; then
      log "跳过（目标已变更）: $rel"
      continue
    fi
    act rm -f -- "$local_path"
    removed=$((removed+1))
    log "- $key"
  done
  if [[ $DRY_RUN -eq 0 ]]; then rm -f "$MANIFEST"; fi
  refresh_caches
  log "完成: removed=$removed"
}

cmd_status() {
  declare -A managed=()
  read_manifest
  local f n dst target state
  shopt -s nullglob
  for f in "$SRC"/*.desktop "$PREFIX"/opt/*/share/applications/*.desktop; do
    n="${f##*/}"
    [[ $f == "$SRC/$n" || ! -e $SRC/$n ]] || continue
    dst="$DST/$n"
    if [[ ! -e $dst && ! -L $dst ]]; then state="MISSING"
    elif [[ -L $dst ]]; then
      target="$(readlink "$dst")"
      if desktop_target_ok "$target"; then
        if [[ -n ${managed["desktop:$n"]+x} ]]; then state="LINKED"; else state="EXTERNAL-LINK"; fi
      else
        state="CONFLICT-SYMLINK"
      fi
    else
      state="CONFLICT-FILE"
    fi
    printf '%-18s %s\n' "$state" "$n"
  done
  shopt -u nullglob
  printf '清单条目: %d\n' "${#managed[@]}"

  if command -v systemctl >/dev/null 2>&1; then
    for unit in "$UNIT_BASE.path" "$UNIT_BASE.timer"; do
      local enabled active
      enabled="$(systemctl --user is-enabled "$unit" 2>/dev/null || true)"
      case "$enabled" in enabled|disabled|static|masked) ;; *) enabled=unavailable ;; esac
      active="$(systemctl --user is-active "$unit" 2>/dev/null || true)"
      case "$active" in active|inactive|failed) ;; *) active=unavailable ;; esac
      printf '%-18s %s / %s\n' "$unit" "$enabled" "$active"
    done
  else
    printf 'systemd: unavailable\n'
  fi
  return 0
}

write_units() {
  mkdir -p "$UNIT_DIR"
  cat > "$UNIT_DIR/$UNIT_BASE.path" <<EOF
[Unit]
Description=Homebrew 桌面入口变化时同步到 GNOME 应用菜单

[Path]
PathChanged=$PREFIX/share/applications
Unit=$UNIT_BASE.service

[Install]
WantedBy=default.target
EOF
  cat > "$UNIT_DIR/$UNIT_BASE.service" <<EOF
[Unit]
Description=同步 Homebrew 桌面入口与图标到用户目录

[Service]
Type=oneshot
ExecStart=%h/.local/bin/$UNIT_BASE link --quiet
EOF
  cat > "$UNIT_DIR/$UNIT_BASE.timer" <<EOF
[Unit]
Description=每日兜底同步 Homebrew 桌面入口

[Timer]
OnCalendar=daily
Persistent=true
Unit=$UNIT_BASE.service

[Install]
WantedBy=timers.target
EOF
}

cmd_install_unit() {
  cmd_link
  if [[ $DRY_RUN -eq 1 ]]; then
    log "[dry-run] 安装 shim $SHIM 与 systemd 用户 unit"
    return 0
  fi

  mkdir -p "$HOME/.local/bin"
  if [[ -e $SHIM && ! -L $SHIM ]]; then
    die "shim 已是真实文件，拒绝覆盖: $SHIM"
  fi
  ln -sfn "$SELF" "$SHIM"
  write_units

  if command -v systemctl >/dev/null 2>&1 && systemctl --user daemon-reload 2>/dev/null &&
     systemctl --user enable --now "$UNIT_BASE.path" "$UNIT_BASE.timer" >/dev/null 2>&1; then
    log "已启用 systemd 用户 unit: $UNIT_BASE.path + $UNIT_BASE.timer"
  else
    log "警告: 用户级 systemd 不可用；桌面软链已生效，自动重链未启用"
    log "需要时手动执行: $(basename "$SELF") link"
  fi
}

cmd_remove_unit() {
  if command -v systemctl >/dev/null 2>&1; then
    systemctl --user disable --now "$UNIT_BASE.path" "$UNIT_BASE.timer" >/dev/null 2>&1 || true
  fi
  for unit in "$UNIT_BASE.path" "$UNIT_BASE.service" "$UNIT_BASE.timer"; do
    act rm -f -- "$UNIT_DIR/$unit"
  done
  [[ $DRY_RUN -eq 1 ]] || (command -v systemctl >/dev/null 2>&1 && systemctl --user daemon-reload >/dev/null 2>&1) || true
  if [[ -L $SHIM && $(readlink -f "$SHIM") == "$SELF" ]]; then
    act rm -f -- "$SHIM"
  fi
  log "已移除 systemd unit；桌面软链保留，如需清理请执行 unlink"
}

case "$CMD" in
  link) cmd_link ;;
  unlink) cmd_unlink ;;
  status) cmd_status ;;
  install-unit) cmd_install_unit ;;
  remove-unit) cmd_remove_unit ;;
  *) usage >&2; die "未知子命令: $CMD" ;;
esac
