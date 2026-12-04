#!/usr/bin/env bash
# Перекрашивает форк Zalith Launcher 2 в "Prefix Mobile": название и иконка.
# Ничего не ломает: если чего-то не нашлось, пишет предупреждение и идёт дальше.
set -u
NAME="Prefix Mobile"
ICON=".prefix/icon.png"
BG="#7C3AED"

if command -v magick >/dev/null 2>&1; then IM="magick"; ID="magick identify"; else IM="convert"; ID="identify"; fi
if ! command -v "$IM" >/dev/null 2>&1; then echo "WARN: ImageMagick не найден, иконка не будет заменена"; IM=""; fi

echo "== Название приложения =="
count=0
while IFS= read -r f; do
  sed -i -E 's#(name="app_name"[^>]*>)[^<]*(<)#\1'"$NAME"'\2#' "$f" && count=$((count+1))
done < <(grep -rl 'name="app_name"' --include=strings.xml . 2>/dev/null | grep -v '/build/')
echo "Обновлено файлов strings.xml: $count"
[ "$count" -eq 0 ] && echo "WARN: app_name не найден, название осталось прежним"

# По README Zalith 2 имя приложения хранится в ZalithLauncher/gradle.properties
for gp in ZalithLauncher/gradle.properties gradle.properties; do
  if [ -f "$gp" ]; then
    echo "-- $gp (для отладки) --"; cat "$gp"; echo "-- конец --"
    sed -i -E 's#^([A-Za-z0-9_.]*[Aa]pp[._]?[Nn]ame[A-Za-z0-9_.]*[[:space:]]*=[[:space:]]*).*#\1'"$NAME"'#' "$gp"
  fi
done

echo "== Иконка =="
if [ -n "$IM" ]; then
  replaced=0
  while IFS= read -r f; do
    size=$($ID -format "%w" "$f" 2>/dev/null | head -n1)
    [ -z "$size" ] && continue
    case "$f" in
      *foreground*)
        inner=$((size*60/100))
        "$IM" -size "${size}x${size}" xc:none \( "$ICON" -resize "${inner}x${inner}" \) -gravity center -composite "$f" ;;
      *background*)
        "$IM" -size "${size}x${size}" "xc:$BG" "$f" ;;
      *monochrome*)
        continue ;;
      *)
        "$IM" "$ICON" -resize "${size}x${size}" "$f" ;;
    esac && replaced=$((replaced+1))
  done < <(find . -path '*/res/*' \( -name 'ic_launcher*.png' -o -name 'ic_launcher*.webp' \) -not -path '*/build/*')
  echo "Заменено изображений иконки: $replaced"
  [ "$replaced" -eq 0 ] && echo "WARN: файлы ic_launcher не найдены (возможно иконка в xml), иконка осталась прежней"
fi
echo "Готово"
