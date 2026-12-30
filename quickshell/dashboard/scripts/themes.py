"""Apply the desktop theme to Quickshell, Hyprland, Kitty, Rofi and Dunst."""
import fcntl, json, re, subprocess, sys
from pathlib import Path

HOME=Path.home()
ROOT=HOME/".config/cyber-themes"
PROFILES=ROOT/"profiles"
KITTY_THEME = HOME/".config/kitty/cyberbox/theme.conf"
KITTY=re.compile(r'^(background|foreground|cursor|cursor_text_color|selection_background|selection_foreground|active_border_color|inactive_border_color|bell_border_color|url_color|color(?:[0-9]|1[0-5]))\s+(#[0-9a-fA-F]{6})\s*$',re.M)
HEX=re.compile(r'^#[0-9a-fA-F]{6}(?:[0-9a-fA-F]{2})?$')

# Dunst memakai #RRGGBBAA, sedangkan Qt memakai #AARRGGBB.
DUNST_COLORS = {
    "#050B16": "#1B2940BA",
    "#00D0FF": "#E5F4FF77",
    "#003B5C": "#A7BED844",
    "#9DB0C4": "#C6D3E8",
    "#F0F4F8": "#F4F7FF",
    "#00E5FF": "#D7CFFF",
    "#FF3366": "#FF8CA7",
    "#FFAA00": "#FFCF88",
}

def recolor(source, existing, night, glass, anime):
    # Resolve each color once, including direct switches from Anime Night to CyberBox.
    lookup = {}
    for cyber, frost in existing.items():
        target = night[cyber] if anime else frost if glass else cyber
        for variant in (cyber, frost, night[cyber]):
            lookup[variant] = target
    return re.sub(r"#[0-9a-fA-F]{6}(?:[0-9a-fA-F]{2})?", lambda m: lookup.get(m[0], m[0]), source)

def dunst_style(source, glass, anime, palette):
    night = {
        "#050B16": palette["bgPanel"] + "F2", "#00D0FF": palette["cyan"],
        "#003B5C": palette["borderDark"], "#9DB0C4": palette["textSecondary"],
        "#F0F4F8": palette["textMain"], "#00E5FF": palette["accent"],
        "#FF3366": palette["statusCrit"], "#FFAA00": palette["statusWarn"],
    }
    source = recolor(source, DUNST_COLORS, night, glass, anime)
    # Normal notifications share the pink accent with the bar's audio spectrum.
    def normal_color(match):
        key = "#00D0FF" if match[1] == "frame_color" else "#00E5FF"
        color = palette["statusCrit"] if anime else DUNST_COLORS[key] if glass else key
        return f'    {match[1]} = "{color}"'
    source = re.sub(
        r"(?ms)^\[urgency_normal\]\n.*?(?=^\[|\Z)",
        lambda block: re.sub(r'^    (foreground|highlight|frame_color) = "#[0-9a-fA-F]+"$',
                             normal_color, block[0], flags=re.M), source)
    radius = 12 if anime else 20 if glass else 14
    source = re.sub(r"^    corner_radius = \d+$", f"    corner_radius = {radius}", source, flags=re.M)
    font = "Noto Sans 11" if anime else "JetBrainsMono Nerd Font 10"
    source = re.sub(r'^    font = "[^"]+"$', f'    font = "{font}"', source, flags=re.M)
    source = re.sub(r"^    (icon_)?corners = (?:all|top-left, bottom-right)$",
                    lambda m: "    " + (m.group(1) or "") + "corners = " + ("all" if glass else "top-left, bottom-right"),
                    source, flags=re.M)
    def icon(match):
        name = match.group(1)
        directory = ".config/dunst/icons/glass" if glass else (
            ".local/share/icons/battery-hud" if name.startswith("battery-") else ".config/dunst/icons")
        path = HOME / directory / name
        if not path.is_file():
            raise ValueError("Ikon Dunst tidak ditemukan: " + name)
        return str(path)
    return re.sub(r"/[^\n]+/(?:dunst/icons(?:/glass)?|icons/battery-hud)/([\w-]+\.png)", icon, source)

STARSHIP_COLORS = {
    "#1a7394": "#91a6c6", "#00d0ff": "#b7c9ff", "#050a10": "#111b2d",
    "#12344a": "#364769", "#e0f7ff": "#eef3ff", "#00e5ff": "#d7caff",
    "#ffb445": "#ffcf88", "#88a6bd": "#a3b3ca", "#00ff99": "#8ce8cb",
    "#ff527c": "#ff8ca7",
}

def power_menu(glass, anime):
    if anime:
        return """@import url("file:///etc/wlogout/style.css");
* { font-family: "Noto Sans"; font-size: 14px; }
window { background-color: #0B1020E6; }
button {
    margin: 10px;
    border-radius: 12px;
    background-color: #151C30;
    border: 1px solid #303B57;
    background-size: 18%;
    color: #E4E9F5;
}
button:focus, button:active, button:hover {
    background-color: #1E2740;
    border-color: #B3A1E8;
}
"""
    return f"""@import url("file:///etc/wlogout/style.css");

* {{
    font-family: "JetBrainsMono Nerd Font";
    font-size: 14px;
}}
window {{ background-color: {"rgba(16,24,39,0.55)" if glass else "rgba(4,8,15,0.9)"}; }}
button {{
    margin: 10px;
    border-radius: {22 if glass else 3}px;
    background-color: {"rgba(48,65,95,0.55)" if glass else "#050b16"};
    border: 1px solid {"rgba(229,244,255,0.4)" if glass else "#003b5c"};
    background-size: 18%;
    color: #f4f7ff;
}}
button:focus, button:active, button:hover {{
    background-color: {"rgba(199,186,255,0.32)" if glass else "#103447"};
    border-color: {"#d8ceff" if glass else "#00d0ff"};
}}
"""

def desktop_styles(glass, anime, accent, originals, output):
    if not re.fullmatch(r"[a-z]+", accent):
        raise ValueError("Warna GTK tidak valid")
    gtk = f"catppuccin-mocha-{accent}-standard+default"
    cursor = f"catppuccin-mocha-{accent}-cursors"
    theme_dir = Path("/usr/share/themes") / gtk / "gtk-4.0"
    if not theme_dir.is_dir() or not (Path("/usr/share/icons") / cursor).is_dir():
        raise ValueError("Tema GTK atau kursor tidak tersedia")

    for name in ("gtk-3.0/settings.ini", "gtk-4.0/settings.ini", "hypr/modules/env.lua"):
        path = HOME / ".config" / name
        source = originals[path] = path.read_text()
        source = re.sub(r"catppuccin-mocha-[a-z]+-standard\+default", gtk, source)
        output[path] = re.sub(r"catppuccin-mocha-[a-z]+-cursors", cursor, source)

    prompt = HOME / ".config/kitty/cyberbox/starship.toml"
    source = originals[prompt] = prompt.read_text()
    night = {
        "#1a7394": "#6577a3", "#00d0ff": "#8baaff", "#050a10": "#0b1020",
        "#12344a": "#1e2740", "#e0f7ff": "#e4e9f5", "#00e5ff": "#b3a1e8",
        "#ffb445": "#ebc58a", "#88a6bd": "#9ca8c4", "#00ff99": "#87c9b0",
        "#ff527c": "#e8a0bf",
    }
    output[prompt] = recolor(source, STARSHIP_COLORS, night, glass, anime)

    logout = HOME / ".config/wlogout/style.css"
    logout.parent.mkdir(exist_ok=True)
    originals[logout] = logout.read_text() if logout.exists() else None
    output[logout] = power_menu(glass, anime)
    links = {}
    for name in ("assets", "gtk.css", "gtk-dark.css"):
        path = HOME / ".config/gtk-4.0" / name
        if not path.is_symlink() or not str(path.readlink()).startswith("/usr/share/themes/catppuccin-mocha-"):
            raise ValueError("Tautan GTK 4 perlu diperiksa: " + str(path))
        links[path] = theme_dir / name
    return gtk, cursor, links

def replace_link(path, target):
    tmp = path.with_name(path.name + ".theme-tmp")
    tmp.symlink_to(target)
    tmp.replace(path)

def theme_wallpaper(anime, profile, originals, output):
    cache = HOME/".cache/current_wallpaper"
    previous = ROOT/"previous-wallpaper"
    wallpaper = HOME/"Pictures/Wallpapers"/Path(profile["wallpaper"]).name
    if anime:
        if not wallpaper.is_file():
            raise ValueError("Wallpaper Anime Night tidak ditemukan")
        if cache.is_file() and cache.resolve() != wallpaper:
            originals[previous] = previous.read_text() if previous.exists() else None
            output[previous] = str(cache.resolve()) + "\n"
        return wallpaper
    if previous.is_file() and cache.resolve() == wallpaper:
        restore = Path(previous.read_text().strip())
        if restore.is_absolute() and restore.is_file():
            return restore
    return None

def listing():
    selected=(ROOT/"selected").read_text().strip() if (ROOT/"selected").exists() else "cyberbox"
    items=[]
    for path in sorted(PROFILES.glob("*.json")):
        try:
            data=json.loads(path.read_text())
            if not isinstance(data.get("name"),str) or not isinstance(data.get("colors"),dict): continue
            items.append(dict(id=path.stem,name=data["name"],detail="Aktif" if path.stem==selected else "Pilih"))
        except (ValueError,OSError):
            continue
    return items

def apply(ident):
    if not re.fullmatch(r'[a-zA-Z0-9_-]+',ident):
        raise ValueError("Nama tema tidak valid")
    profile=json.loads((PROFILES/(ident+".json")).read_text())
    colors=profile["colors"]
    anime = ident == "anime-night"
    glass = profile.get("glass", False)
    if not isinstance(glass, bool):
        raise ValueError("Tipe tema tidak valid")
    flag = "true" if glass else "false"
    originals={}
    output={}
    rules_path=HOME/".config/hypr/modules/rules.lua"
    border=profile.get("border", "")
    if not re.fullmatch(r'rgba\([0-9a-fA-F]{8}\)(?: rgba\([0-9a-fA-F]{8}\))* [0-9]{1,3}deg rgba\([0-9a-fA-F]{8}\)',border):
        raise ValueError("Format border tema tidak valid")
    rules=rules_path.read_text()
    pattern=r'(name = "app-cyberbox",[\s\S]*?border_color = ")[^"]+(")'
    new_rules,n=re.subn(pattern,lambda m:m.group(1)+border+m.group(2),rules,count=1)
    if n!=1: raise ValueError("Aturan border tidak ditemukan")
    new_rules,n = re.subn(r"^local glass_theme = (?:true|false)$", "local glass_theme = "+flag, new_rules, flags=re.M)
    if n != 1: raise ValueError("Pengaturan blur bar tidak ditemukan")
    new_rules,n = re.subn(r"^local anime_night = (?:true|false)$", "local anime_night = "+str(anime).lower(), new_rules, flags=re.M)
    if n != 1: raise ValueError("Pengaturan Anime Night tidak ditemukan")
    originals[rules_path]=rules
    output[rules_path]=new_rules
    # Quickshell membaca profil yang dipilih langsung melalui ActiveTheme.qml.
    # Periksa semua palet sebelum mengubah konfigurasi aplikasi lain.
    required = json.loads((PROFILES/"cyberbox.json").read_text())["colors"]
    for key in ("bar", "dashboard", "lockscreen", "kitty"):
        mapping = colors.get(key)
        if not isinstance(mapping, dict) or not required[key].keys() <= mapping.keys():
            raise ValueError("Palet tema belum lengkap: " + key)
        if any(not isinstance(v, str) or not HEX.fullmatch(v) for v in mapping.values()):
            raise ValueError("Warna tema tidak valid: " + key)

    old = originals[KITTY_THEME] = KITTY_THEME.read_text()
    kitty = colors["kitty"]
    if not kitty.keys() <= {match.group(1) for match in KITTY.finditer(old)}:
        raise ValueError("Properti warna Kitty tidak ditemukan")
    output[KITTY_THEME] = KITTY.sub(
        lambda match: match.group(1) + " " + kitty[match.group(1)]
        if match.group(1) in kitty else match.group(0), old)
    # Kitty work.conf mengatur ulang warna tab setelah memuat kitty.conf.
    tab_colors = {
        "active_tab_foreground": colors["kitty"]["selection_foreground"],
        "active_tab_background": colors["kitty"]["selection_background"],
        "inactive_tab_foreground": colors["bar"]["textSecondary"] if anime else "#c6d3e8" if glass else "#9fcae2",
        "inactive_tab_background": colors["bar"]["bgCard"] if anime else "#24364f" if glass else "#0a1926",
        "tab_bar_background": colors["kitty"]["background"],
    }
    for filename in ("kitty.conf", "work.conf"):
        path = HOME/".config/kitty"/filename
        old = path.read_text()
        originals[path] = old
        output[path] = re.sub(r"^(\w+_tab_(?:foreground|background)|tab_bar_background)\s+#[0-9a-fA-F]{6}$",
                              lambda m: m.group(1)+" "+tab_colors[m.group(1)], old, flags=re.M)
        if filename == "kitty.conf":
            opacity = "0.92" if anime else "0.45"
            output[path] = re.sub(r"^background_opacity [0-9.]+$", "background_opacity " + opacity, output[path], flags=re.M)
    rofi = HOME/".config/rofi/themes/active.rasi"
    dunst = HOME/".config/dunst/dunstrc"
    originals[rofi] = rofi.read_text()
    originals[dunst] = dunst.read_text()
    output[rofi] = '@import "anime-night.rasi"\n' if anime else '@import "glass.rasi"\n' if glass else "/* CyberBox */\n"
    night_profile = profile if anime else json.loads((PROFILES/"anime-night.json").read_text())
    output[dunst] = dunst_style(originals[dunst], glass, anime, night_profile["colors"]["bar"])
    gtk, cursor, links = desktop_styles(glass, anime, profile.get("gtk_accent", "green"), originals, output)
    wallpaper = theme_wallpaper(anime, night_profile, originals, output)
    old_links = {path: path.readlink() for path in links}
    changed = []
    try:
        for path,data in output.items():
            if data != originals[path]:
                tmp=path.with_suffix(path.suffix+".theme-tmp")
                tmp.write_text(data)
                tmp.replace(path)
                changed.append(path)
        for path, target in links.items():
            if target != old_links[path]:
                replace_link(path, target)
                changed.append(path)
        # Publish the selection only after the other changes have succeeded.
        selection = ROOT/"selected"
        pending = ROOT/"selected.theme-tmp"
        pending.write_text(ident+"\n")
        pending.replace(selection)
    except Exception:
        for path in reversed(changed):
            if path in old_links:
                replace_link(path, old_links[path])
            elif originals[path] is None:
                path.unlink()
            else:
                path.write_text(originals[path])
        raise
    return {"name":profile["name"], "gtk":gtk, "cursor":cursor, "wallpaper":wallpaper}

def reload_desktop(result):
    interface = "org.gnome.desktop.interface"
    commands = [
        ("Hyprland", ["hyprctl", "reload"]),
        ("Kursor", ["hyprctl", "setcursor", result["cursor"], "24"]),
        ("GTK", ["gsettings", "set", interface, "gtk-theme", result["gtk"]]),
        ("Kursor GTK", ["gsettings", "set", interface, "cursor-theme", result["cursor"]]),
        ("Dunst", ["dunstctl", "reload"]),
    ]
    failed = []
    if result["wallpaper"]:
        try:
            subprocess.run(["awww", "img", str(result["wallpaper"])], check=True, timeout=25)
            cache = HOME/".cache/current_wallpaper"
            if cache.is_symlink() or not cache.exists():
                replace_link(cache, result["wallpaper"])
        except (OSError, subprocess.SubprocessError) as exc:
            print(f"Wallpaper: {exc}", file=sys.stderr)
            failed.append("Wallpaper")
    for name, command in commands:
        try:
            proc = subprocess.run(command, check=True, timeout=5, stdout=subprocess.DEVNULL,
                                  stderr=subprocess.PIPE, text=True)
            if "failed to commit changes" in proc.stderr:
                raise OSError(proc.stderr.strip().splitlines()[-1])
        except (OSError, subprocess.SubprocessError) as exc:
            print(f"{name}: {exc}", file=sys.stderr)
            failed.append(name)
    return failed

if __name__=="__main__":
    PROFILES.mkdir(parents=True,exist_ok=True)
    if not (ROOT/"selected").exists():
        (ROOT/"selected").write_text("cyberbox\n")
    if len(sys.argv)>2 and sys.argv[1]=="apply":
        try:
            with (ROOT/"apply.lock").open("a") as lock:
                fcntl.flock(lock, fcntl.LOCK_EX)
                result = apply(sys.argv[2])
                failed = reload_desktop(result)
            message = result["name"] + " dipilih."
            if failed:
                message += " Gagal memuat ulang: " + ", ".join(failed)
            subprocess.run(["notify-send", "Tema", message], check=False)
            if failed:
                sys.exit(1)
        except Exception as exc:
            subprocess.run(["notify-send","-u","critical","Tema gagal diterapkan",str(exc)[:200]],check=False)
            sys.exit(1)
