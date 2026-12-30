#!/usr/bin/python3
import os, sys, sqlite3, time, subprocess, signal, fcntl
from datetime import datetime, date, timedelta
from pathlib import Path

ROOT = Path(os.environ.get("ALARM_KU_HOME", Path.home()/".local/share/alarm-ku"))
ROOT.mkdir(mode=0o700, parents=True, exist_ok=True)
DB = ROOT/"alarms.sqlite"
SOUND = "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"

def connect():
    db = sqlite3.connect(DB, timeout=10)
    db.execute("""CREATE TABLE IF NOT EXISTS alarms (
        id INTEGER PRIMARY KEY, label TEXT NOT NULL, hour INTEGER NOT NULL,
        minute INTEGER NOT NULL, day TEXT NOT NULL, weekdays TEXT NOT NULL DEFAULT '',
        enabled INTEGER NOT NULL DEFAULT 1, last_day TEXT NOT NULL DEFAULT '',
        snooze_until REAL NOT NULL DEFAULT 0)""")
    if "sound" not in {row[1] for row in db.execute("PRAGMA table_info(alarms)")}:
        db.execute("ALTER TABLE alarms ADD COLUMN sound TEXT NOT NULL DEFAULT ''")
    db.commit()
    return db

def due(row, now):
    _, label, hour, minute, day, weekdays, enabled, last_day, snooze = row[:9]
    if not enabled:
        return False
    if snooze:
        return now.timestamp() >= snooze
    today = now.date().isoformat()
    if last_day == today:
        return False
    if weekdays and str(now.weekday()) not in weekdays.split(","):
        return False
    if not weekdays and day > today:
        return False
    return now.hour * 60 + now.minute >= hour * 60 + minute if (weekdays or day == today) else True

def daemon():
    lock = open(ROOT/"daemon.lock", "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        return
    db=connect()
    active={}
    while True:
        for ident, proc in list(active.items()):
            if proc.poll() is not None:
                del active[ident]
        now=datetime.now()
        for row in db.execute("SELECT * FROM alarms WHERE enabled=1").fetchall():
            ident,label,*_=row
            if ident in active or not due(row,now):
                continue
            db.execute("UPDATE alarms SET last_day=?, snooze_until=0 WHERE id=?", (now.date().isoformat(),ident))
            db.commit()
            subprocess.Popen(["notify-send","-u","critical","Alarm",label], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            active[ident]=subprocess.Popen([sys.executable,__file__,"ring",str(ident)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        time.sleep(2)

def gtk():
    import gi
    gi.require_version("Gtk", "4.0")
    from gi.repository import Gtk, GLib, Gio
    return Gtk,GLib,Gio

def ring(ident):
    Gtk,GLib,Gio=gtk()
    db=connect()
    row=db.execute("SELECT label,weekdays,sound FROM alarms WHERE id=?",(ident,)).fetchone()
    if not row: return
    label,weekdays,custom_sound=row
    app=Gtk.Application(application_id=None, flags=Gio.ApplicationFlags.NON_UNIQUE)
    sound=[None]
    custom_failed=[False]
    done=[False]
    def activate(app):
        win=Gtk.ApplicationWindow(application=app, title="Alarm")
        win.set_default_size(390,200)
        win.set_resizable(False)
        win.set_deletable(False)
        box=Gtk.Box(orientation=Gtk.Orientation.VERTICAL,spacing=16)
        for method in (box.set_margin_top,box.set_margin_bottom,box.set_margin_start,box.set_margin_end): method(24)
        title=Gtk.Label(label="⏰  "+label)
        title.set_wrap(True)
        title.add_css_class("title-1")
        box.append(title)
        box.append(Gtk.Label(label="Waktunya alarm berbunyi."))
        buttons=Gtk.Box(spacing=10,homogeneous=True)
        snooze=Gtk.Button(label="Tunda 10 menit")
        stop=Gtk.Button(label="Matikan")
        stop.add_css_class("suggested-action")
        buttons.append(snooze); buttons.append(stop); box.append(buttons)
        win.set_child(box)
        def finish(delay):
            if done[0]: return
            done[0]=True
            if sound[0] and sound[0].poll() is None: sound[0].terminate()
            if delay:
                db.execute("UPDATE alarms SET snooze_until=?,enabled=1 WHERE id=?",(time.time()+600,ident))
            elif not weekdays:
                db.execute("UPDATE alarms SET enabled=0,snooze_until=0 WHERE id=?",(ident,))
            else:
                db.execute("UPDATE alarms SET snooze_until=0 WHERE id=?",(ident,))
            db.commit()
            win.destroy()
        snooze.connect("clicked",lambda *_:finish(True))
        stop.connect("clicked",lambda *_:finish(False))
        def play():
            if done[0]: return False
            if sound[0] is None or sound[0].poll() is not None:
                if sound[0] is not None and sound[0].returncode != 0:
                    custom_failed[0] = True
                audio_file = custom_sound if custom_sound and not custom_failed[0] and Path(custom_sound).is_file() else SOUND
                command = ["ffplay", "-nodisp", "-autoexit", "-loglevel", "error", audio_file] if audio_file != SOUND else ["pw-play", SOUND]
                sound[0]=subprocess.Popen(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            return True
        play();GLib.timeout_add_seconds(4,play)
        win.present()
    app.connect("activate",activate)
    app.run([])

def ui():
    Gtk,GLib,Gio=gtk()
    db=connect()
    app=Gtk.Application(application_id="local.alarm.ku",flags=Gio.ApplicationFlags.DEFAULT_FLAGS)
    def activate(app):
        win=Gtk.ApplicationWindow(application=app,title="Alarm")
        win.set_default_size(620,620)
        outer=Gtk.Box(orientation=Gtk.Orientation.VERTICAL,spacing=12)
        for method in (outer.set_margin_top,outer.set_margin_bottom,outer.set_margin_start,outer.set_margin_end):method(18)
        head=Gtk.Box(spacing=10)
        heading=Gtk.Label(label="Alarm",xalign=0,hexpand=True)
        heading.add_css_class("title-1")
        add=Gtk.Button(label="+ Tambah alarm")
        add.add_css_class("suggested-action")
        head.append(heading);head.append(add);outer.append(head)
        sub=Gtk.Label(label="Atur alarm sekali atau pilih hari pengulangan.",xalign=0)
        sub.add_css_class("dim-label");outer.append(sub)
        scroll=Gtk.ScrolledWindow(vexpand=True)
        listing=Gtk.ListBox(selection_mode=Gtk.SelectionMode.NONE)
        listing.add_css_class("boxed-list")
        scroll.set_child(listing);outer.append(scroll)
        info=Gtk.Label(label="Alarm berbunyi saat laptop menyala dan sesi desktop aktif.",xalign=0,wrap=True)
        info.add_css_class("dim-label");outer.append(info)
        win.set_child(outer)
        names=["Sen","Sel","Rab","Kam","Jum","Sab","Min"]
        def refresh():
            while (child:=listing.get_first_child()) is not None:listing.remove(child)
            rows=db.execute("SELECT * FROM alarms ORDER BY hour, minute, id").fetchall()
            if not rows:
                listing.append(Gtk.Label(label="Belum ada alarm. Tekan Tambah alarm.",margin_top=24,margin_bottom=24))
            for row in rows:
                ident,label,hour,minute,day,weekdays,enabled,last,snooze=row[:9]
                item=Gtk.Box(spacing=12,margin_top=12,margin_bottom=12,margin_start=12,margin_end=12)
                text=Gtk.Box(orientation=Gtk.Orientation.VERTICAL,spacing=4,hexpand=True)
                title=Gtk.Label(label=f"{hour:02d}:{minute:02d}  {label}",xalign=0)
                title.add_css_class("heading")
                description=", ".join(names[int(x)] for x in weekdays.split(",")) if weekdays else "Sekali • "+day
                if snooze: description+=" • Ditunda"
                detail=Gtk.Label(label=description,xalign=0)
                detail.add_css_class("dim-label")
                text.append(title);text.append(detail);item.append(text)
                switch=Gtk.Switch(active=bool(enabled),valign=Gtk.Align.CENTER)
                def toggle(sw,pspec,ident=ident):
                    db.execute("UPDATE alarms SET enabled=?,snooze_until=0 WHERE id=?",(int(sw.get_active()),ident));db.commit()
                switch.connect("notify::active",toggle);item.append(switch)
                edit=Gtk.Button(label="Ubah",valign=Gtk.Align.CENTER)
                edit.connect("clicked",lambda _,row=row:editor(row));item.append(edit)
                listing.append(item)
        def editor(row=None):
            dialog=Gtk.Window(title="Ubah alarm" if row else "Tambah alarm",transient_for=win,modal=True)
            dialog.set_default_size(460,480)
            b=Gtk.Box(orientation=Gtk.Orientation.VERTICAL,spacing=10)
            for method in (b.set_margin_top,b.set_margin_bottom,b.set_margin_start,b.set_margin_end):method(20)
            label=Gtk.Entry(placeholder_text="Nama alarm",text=row[1] if row else "")
            b.append(Gtk.Label(label="Nama",xalign=0));b.append(label)
            times=Gtk.Box(spacing=6)
            hour=Gtk.SpinButton.new_with_range(0,23,1);hour.set_numeric(True);hour.set_value(row[2] if row else datetime.now().hour)
            minute=Gtk.SpinButton.new_with_range(0,59,1);minute.set_numeric(True);minute.set_value(row[3] if row else 0)
            times.append(hour);times.append(Gtk.Label(label=":"));times.append(minute)
            b.append(Gtk.Label(label="Waktu (24 jam)",xalign=0));b.append(times)
            day=Gtk.Entry(text=row[4] if row else date.today().isoformat(),placeholder_text="YYYY-MM-DD")
            b.append(Gtk.Label(label="Tanggal untuk alarm sekali (YYYY-MM-DD)",xalign=0));b.append(day)
            b.append(Gtk.Label(label="Ulangi pada hari (kosongkan untuk sekali)",xalign=0))
            weekdays=Gtk.Box(spacing=6,homogeneous=True)
            checks=[]
            for i,name in enumerate(names):
                c=Gtk.ToggleButton(label=name)
                c.set_active(bool(row and str(i) in row[5].split(",")))
                weekdays.append(c);checks.append(c)
            b.append(weekdays)
            b.append(Gtk.Label(label="Nada alarm",xalign=0))
            sound_path=[row[9] if row and len(row)>9 else ""]
            sound_line=Gtk.Box(spacing=8)
            sound_label=Gtk.Label(label=Path(sound_path[0]).name if sound_path[0] else "Nada bawaan",xalign=0,hexpand=True,ellipsize=3)
            choose=Gtk.Button(label="Pilih file")
            default_sound=Gtk.Button(label="Bawaan")
            sound_line.append(sound_label);sound_line.append(choose);sound_line.append(default_sound)
            b.append(sound_line)
            def choose_sound(*_):
                chooser=Gtk.FileChooserNative.new("Pilih nada alarm",dialog,Gtk.FileChooserAction.OPEN,"Pilih","Batal")
                audio_filter=Gtk.FileFilter()
                audio_filter.set_name("Audio (MP3, WAV, OGG, FLAC, M4A)")
                for pattern in ("*.mp3","*.wav","*.ogg","*.oga","*.flac","*.m4a"):
                    audio_filter.add_pattern(pattern)
                chooser.add_filter(audio_filter)
                def picked(widget,response):
                    if response == Gtk.ResponseType.ACCEPT:
                        file=widget.get_file()
                        path=file.get_path() if file else None
                        if path:
                            sound_path[0]=path
                            sound_label.set_text(Path(path).name)
                    widget.destroy()
                chooser.connect("response",picked)
                chooser.show()
            choose.connect("clicked",choose_sound)
            def reset_sound(*_):
                sound_path[0]=""
                sound_label.set_text("Nada bawaan")
            default_sound.connect("clicked",reset_sound)
            message=Gtk.Label(label="",xalign=0,wrap=True)
            message.add_css_class("error");b.append(message)
            buttons=Gtk.Box(spacing=8)
            if row:
                delete=Gtk.Button(label="Hapus")
                def remove(*_):
                    db.execute("DELETE FROM alarms WHERE id=?",(row[0],));db.commit();dialog.destroy();refresh()
                delete.connect("clicked",remove);buttons.append(delete)
            cancel=Gtk.Button(label="Batal");cancel.connect("clicked",lambda *_:dialog.destroy())
            save=Gtk.Button(label="Simpan");save.add_css_class("suggested-action")
            buttons.append(cancel);buttons.append(save);b.append(buttons)
            def commit(*_):
                selected=",".join(str(i) for i,c in enumerate(checks) if c.get_active())
                try:
                    daytext=day.get_text().strip()
                    parsed=date.fromisoformat(daytext)
                    if not selected and datetime.combine(parsed,datetime.min.time()).replace(hour=hour.get_value_as_int(),minute=minute.get_value_as_int()) <= datetime.now():
                        raise ValueError("Waktu alarm harus di masa mendatang.")
                except ValueError as e:
                    message.set_text(str(e) if str(e).startswith("Waktu") else "Tanggal harus valid, contoh 2026-12-31.")
                    return
                if sound_path[0]:
                    try:
                        probe=subprocess.run(["ffprobe","-v","error","-select_streams","a:0","-show_entries","stream=codec_type","-of","csv=p=0",sound_path[0]],capture_output=True,text=True,timeout=10)
                        if probe.returncode or "audio" not in probe.stdout:
                            raise ValueError("File tidak memiliki audio yang bisa diputar.")
                    except (OSError,subprocess.SubprocessError,ValueError) as exc:
                        message.set_text("Tidak bisa membaca file audio: " + str(exc))
                        return
                values=(label.get_text().strip() or "Alarm",hour.get_value_as_int(),minute.get_value_as_int(),daytext,selected,sound_path[0])
                if row:db.execute("UPDATE alarms SET label=?,hour=?,minute=?,day=?,weekdays=?,sound=?,enabled=1,last_day='',snooze_until=0 WHERE id=?",(*values,row[0]))
                else:db.execute("INSERT INTO alarms(label,hour,minute,day,weekdays,sound) VALUES(?,?,?,?,?,?)",values)
                db.commit();dialog.destroy();refresh()
            save.connect("clicked",commit)
            dialog.set_child(b);dialog.present()
        add.connect("clicked",lambda *_:editor())
        refresh();win.present()
    app.connect("activate",activate)
    app.run([])

if __name__=="__main__":
    if len(sys.argv)>1 and sys.argv[1]=="daemon":daemon()
    elif len(sys.argv)>2 and sys.argv[1]=="ring":ring(int(sys.argv[2]))
    else:ui()
