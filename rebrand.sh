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
echo "== Меню как в ПК-версии =="
python3 - <<'PY'
import pathlib

UI = pathlib.Path("ZalithLauncher/src/main/java/com/movtery/zalithlauncher/ui/screens")

def add_imports(text, imports):
    missing = [i for i in imports if ("import " + i + "\n") not in text]
    if not missing:
        return text
    block = "".join("import " + i + "\n" for i in missing)
    idx = text.index("\nimport ") + 1
    return text[:idx] + block + text[idx:]

def patch(path, marker, edits, imports):
    if not path.exists():
        print("WARN:", path.name, "не найден"); return
    s = path.read_text(encoding="utf-8")
    if marker in s:
        print(path.name, "уже изменён"); return
    done = 0
    for old, new in edits:
        if old in s:
            s = s.replace(old, new, 1); done += 1
        else:
            print("WARN: в", path.name, "не найден фрагмент:", old.strip().splitlines()[0][:60])
    if done:
        s = add_imports(s, imports)
        path.write_text(s, encoding="utf-8")
    print(f"{path.name}: применено правок {done} из {len(edits)}")

# 1) MainScreen: тёмный фон со свечением и логотип PREFIX
main_edits = [
("""    Surface(
        modifier = Modifier.fillMaxSize(),
        color = backgroundColor,
        contentColor = onBackgroundColor()
    ) {
        Column(
            modifier = Modifier
                .fillMaxSize()
        ) {
            TopBar(""",
"""    // Prefix: фон и свечение как в ПК-версии (только для тёмной темы без своего фона)
    val prefixGlow = !isBackgroundValid && backgroundColor.luminance() < 0.5f
    Surface(
        modifier = Modifier.fillMaxSize(),
        color = if (prefixGlow) Color(0xFF0A0612) else backgroundColor,
        contentColor = onBackgroundColor()
    ) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .drawBehind {
                    if (prefixGlow) {
                        drawRect(
                            Brush.radialGradient(
                                listOf(Color(0x59A855F7), Color.Transparent),
                                center = Offset(size.width * 0.1f, size.height * 0.05f),
                                radius = size.minDimension * 0.95f
                            )
                        )
                        drawRect(
                            Brush.radialGradient(
                                listOf(Color(0x40EC4899), Color.Transparent),
                                center = Offset(size.width * 0.92f, size.height * 0.95f),
                                radius = size.minDimension * 0.85f
                            )
                        )
                    }
                }
        ) {
            TopBar("""),
("""                        Text(
                            text = BuildKeys.LAUNCHER_IDENTIFIER,
                            style = style,
                            softWrap = softWarp,
                            maxLines = maxLines
                        )""",
"""                        Text(
                            modifier = Modifier.clickable { toMainScreen() },
                            text = "PREFIX",
                            style = style.copy(
                                brush = Brush.verticalGradient(listOf(Color(0xFFC48DF9), Color(0xFFA855F7))),
                                fontWeight = FontWeight.Bold,
                                letterSpacing = 1.sp
                            ),
                            softWrap = softWarp,
                            maxLines = maxLines
                        )"""),
]
patch(UI / "main/MainScreen.kt", "prefixGlow", main_edits, [
    "androidx.compose.ui.graphics.Brush",
    "androidx.compose.ui.graphics.Color",
    "androidx.compose.ui.graphics.luminance",
    "androidx.compose.ui.geometry.Offset",
    "androidx.compose.ui.draw.drawBehind",
    "androidx.compose.ui.text.font.FontWeight",
    "androidx.compose.ui.unit.sp",
])

# 2) Главная: большая градиентная кнопка «Играть»
home_edits = [
("""            ScalingIconButton(
                modifier = Modifier.padding(end = 8.dp),
                onClick = {
                    onLaunchGame(null)
                }
            ) {
                Icon(
                    painter = painterResource(R.drawable.ic_play_arrow_filled),
                    contentDescription = stringResource(R.string.main_launch_game),
                )
            }""",
"""            // Prefix: большая градиентная кнопка «Играть», как в ПК-версии
            Row(
                modifier = Modifier
                    .padding(end = 8.dp)
                    .clip(RoundedCornerShape(50))
                    .background(Brush.horizontalGradient(listOf(Color(0xFFA855F7), Color(0xFFEC4899))))
                    .clickable { onLaunchGame(null) }
                    .padding(horizontal = 14.dp, vertical = 10.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                Icon(
                    modifier = Modifier.size(20.dp),
                    painter = painterResource(R.drawable.ic_play_arrow_filled),
                    contentDescription = stringResource(R.string.main_launch_game),
                    tint = Color.White
                )
                Text(
                    text = "Играть",
                    color = Color.White,
                    fontWeight = FontWeight.Bold,
                    style = MaterialTheme.typography.labelLarge
                )
            }"""),
]
patch(UI / "content/LauncherScreen.kt", "Prefix: большая градиентная кнопка", home_edits, [
    "androidx.compose.foundation.background",
    "androidx.compose.foundation.shape.RoundedCornerShape",
    "androidx.compose.ui.draw.clip",
    "androidx.compose.ui.graphics.Brush",
    "androidx.compose.ui.graphics.Color",
    "androidx.compose.ui.text.font.FontWeight",
])
PY
echo "== Главный экран как в ПК-версии =="
python3 - <<'PY'
import pathlib
path = pathlib.Path("ZalithLauncher/src/main/java/com/movtery/zalithlauncher/ui/screens/content/LauncherScreen.kt")
block = pathlib.Path("PrefixHome.kt.txt")
if not path.exists() or not block.exists():
    print("WARN: LauncherScreen.kt или PrefixHome.kt.txt не найден, главный экран не изменён")
else:
    s = path.read_text(encoding="utf-8")
    if "private fun PrefixHero(" in s:
        print("Главный экран уже изменён")
    else:
        start = s.find("@Composable\nfun LauncherScreen(")
        end = s.find("@Composable\nprivate fun ContentMenu(")
        if start < 0 or end < 0 or end <= start:
            print("WARN: не нашёл границы LauncherScreen, главный экран не изменён")
        else:
            s = s[:start] + block.read_text(encoding="utf-8") + s[end:]
            need = [
                "androidx.compose.foundation.background",
                "androidx.compose.foundation.border",
                "androidx.compose.foundation.rememberScrollState",
                "androidx.compose.foundation.verticalScroll",
                "androidx.compose.foundation.layout.widthIn",
                "androidx.compose.foundation.shape.RoundedCornerShape",
                "androidx.compose.ui.draw.clip",
                "androidx.compose.ui.graphics.Brush",
                "androidx.compose.ui.graphics.Color",
                "androidx.compose.ui.graphics.Shadow",
                "androidx.compose.ui.text.font.FontWeight",
            ]
            missing = [i for i in need if ("import " + i + "\n") not in s]
            if missing:
                idx = s.index("\nimport ") + 1
                s = s[:idx] + "".join("import " + i + "\n" for i in missing) + s[idx:]
            path.write_text(s, encoding="utf-8")
            print("Главный экран заменён (PrefixHero)")
PY
echo "Готово"
