#!/usr/bin/env bash
# Превращает форк Zalith Launcher 2 в "Prefix Mobile": название, иконка, плашка "неофициальная версия".
# Запускается в GitHub Actions перед сборкой. Если что-то не нашлось, пишет WARN и идёт дальше.
set -u
cd "$(dirname "$0")"

MOD="ZalithLauncher"
RES="$MOD/src/main/res"
PROPS="$MOD/gradle.properties"

echo "== Название =="
if [ -f "$PROPS" ]; then
  sed -i -E 's#^launcher_name=.*#launcher_name=PrefixMobile#' "$PROPS"
  sed -i -E 's#^launcher_app_name=.*#launcher_app_name=Prefix Mobile#' "$PROPS"
  sed -i -E 's#^launcher_short_name=.*#launcher_short_name=PM#' "$PROPS"
  sed -i -E 's#^url_home=.*#url_home=https://github.com/sasapolt-glitch/prefix-mobile#' "$PROPS"
  grep -E '^(launcher_name|launcher_app_name|launcher_short_name|url_home)=' "$PROPS"
else
  echo "WARN: $PROPS не найден, название не изменено"
fi

echo "== Иконка =="
if [ -d "$RES" ] && [ -f icon_fg.png ]; then
  rm -f "$RES"/drawable/ic_launcher_foreground.xml
  mkdir -p "$RES/drawable-nodpi"
  cp icon_fg.png "$RES/drawable-nodpi/ic_launcher_foreground.png"
  cat > "$RES/drawable/prefix_icon_bg.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
    <gradient android:angle="315" android:startColor="#7C3AED" android:endColor="#EC4899" />
</shape>
XML
  for n in ic_launcher ic_launcher_round; do
    f="$RES/mipmap-anydpi-v26/$n.xml"
    cat > "$f" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/prefix_icon_bg"/>
    <foreground android:drawable="@drawable/ic_launcher_foreground"/>
    <monochrome android:drawable="@drawable/ic_launcher_monochrome"/>
</adaptive-icon>
XML
  done
  echo "Иконка заменена"
else
  echo "WARN: не найдены ресурсы или icon_fg.png, иконка не изменена"
fi

echo "== Плашка 'неофициальная версия' =="
python3 - <<'PY'
import pathlib, sys
p = pathlib.Path("ZalithLauncher/src/main/java/com/movtery/zalithlauncher/ui/screens/content/home/HomeCards.kt")
if not p.exists():
    print("WARN: HomeCards.kt не найден, плашка не добавлена"); sys.exit(0)
s = p.read_text(encoding="utf-8")
if "system_unofficial_notice" in s:
    print("Плашка уже есть"); sys.exit(0)

call_anchor = "        if (BuildConfig.DEBUG) {\n            add(debugWarningCard())"
fun_anchor = '    private fun debugWarningCard() = SystemCard(id = "system_debug_warning") {'
if call_anchor not in s or fun_anchor not in s:
    print("WARN: не нашёл место для вставки плашки в HomeCards.kt"); sys.exit(0)

s = s.replace(call_anchor, "        add(unofficialNoticeCard())\n" + call_anchor, 1)
new_fun = '''    /** Требование лицензии Zalith Launcher 2: изменённая версия должна быть помечена как неофициальная */
    private fun unofficialNoticeCard() = SystemCard(id = "system_unofficial_notice") {
        BackgroundCard(
            modifier = Modifier.fillMaxWidth(),
            shape = MaterialTheme.shapes.extraLarge
        ) {
            Column(
                modifier = Modifier.padding(horizontal = 16.dp, vertical = 12.dp),
                verticalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                Text(
                    text = "Prefix Mobile - неофициальная модифицированная версия",
                    style = MaterialTheme.typography.titleMedium
                )
                Text(
                    text = "Основано на Zalith Launcher 2 (GPL-3.0). Не связано с официальной командой Zalith Launcher.",
                    style = MaterialTheme.typography.bodyMedium
                )
            }
        }
    }

'''
s = s.replace(fun_anchor, new_fun + fun_anchor, 1)
p.write_text(s, encoding="utf-8")
print("Плашка добавлена")
PY
echo "== Тема оформления как в ПК-лаунчере =="
python3 - <<'PY'
import pathlib
p = pathlib.Path("ZalithLauncher/src/main/java/com/movtery/zalithlauncher/setting/LauncherSettings.kt")
if not p.exists():
    print("WARN: LauncherSettings.kt не найден, тема не изменена")
else:
    s = p.read_text(encoding="utf-8")
    n = 0
    old = """        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) ColorThemeType.DYNAMIC
        else ColorThemeType.EMBERMIRE"""
    if old in s: s = s.replace(old, "        ColorThemeType.CUSTOM", 1); n += 1
    old = 'intSetting("launcherCustomColor", Color.Blue.toArgb())'
    if old in s: s = s.replace(old, 'intSetting("launcherCustomColor", Color(0xFF7C3AED).toArgb())', 1); n += 1
    old = 'enumSetting("launcherCustomPaletteStyle", PaletteStyle.TonalSpot)'
    if old in s: s = s.replace(old, 'enumSetting("launcherCustomPaletteStyle", PaletteStyle.Vibrant)', 1); n += 1
    old = 'enumSetting("launcherDarkMode", DarkMode.FollowSystem)'
    if old in s: s = s.replace(old, 'enumSetting("launcherDarkMode", DarkMode.Enable)', 1); n += 1
    p.write_text(s, encoding="utf-8")
    print(f"Тема: применено правок {n} из 4")
PY

echo "== Встроенный мод Prefix Visuals =="
python3 - <<'PY'
import pathlib, shutil
base = pathlib.Path("ZalithLauncher/src/main/java/com/movtery/zalithlauncher/game/launch")
tpl = pathlib.Path("PrefixBuiltinMods.kt.txt")
gl = base / "GameLauncher.kt"
if not (base.exists() and tpl.exists() and gl.exists()):
    print("WARN: не найден GameLauncher.kt или PrefixBuiltinMods.kt.txt, мод встроен не будет")
else:
    shutil.copyfile(tpl, base / "PrefixBuiltinMods.kt")
    s = gl.read_text(encoding="utf-8")
    anchor = "    override suspend fun launch(screenSize: IntSize): Int {\n"
    if "PrefixBuiltinMods.install" in s:
        print("Хук запуска уже есть")
    elif anchor in s:
        s = s.replace(anchor, anchor + "        PrefixBuiltinMods.install(activity, version)\n", 1)
        gl.write_text(s, encoding="utf-8")
        print("Хук запуска добавлен")
    else:
        print("WARN: не нашёл место для хука в GameLauncher.kt")
PY
echo "Готово"
