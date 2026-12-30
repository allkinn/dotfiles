#!/usr/bin/python3
import os, sqlite3, time, sys, random, subprocess, re
from pathlib import Path
from datetime import date,timedelta,datetime
from zoneinfo import ZoneInfo
os.umask(0o077)
folder=Path.home()/'.local/share/resolusi27'
db=sqlite3.connect(folder/'log.sqlite')
db.execute('create table if not exists log(day text,k text,v text,primary key(day,k))')
def get(k,d='*'):
    return (db.execute('select v from log where day=? and k=?',(str(d),k)).fetchone() or [''])[0]
def put(k,v,d='*'):
    with db:
        db.execute('insert or replace into log values(?,?,?)',(str(d),k,v))
def schedule():
    try: lines=(folder/'topik.txt').read_text().splitlines()
    except (OSError,UnicodeError): lines=[]
    if len(lines)!=12 or any('•' not in l or l.count('|')!=3 for l in lines):
        return ['Periksa format topik.txt • Fokus 1 | Fokus 2 | Fokus 3 | Fokus 4']*12
    return lines
def topic(d):
    if d.year<2027:return 'Persiapan','Siapkan VM Debian/Ubuntu dan repo linux-lab-notes'
    if d.year>2027:return 'Evaluasi','Pilih target berikutnya'
    line=schedule()[d.month-1]
    name,parts=line.split('•',1)
    items=parts.split('|')
    i=min(3,(d.day-1)//7)
    if d.weekday()==6:
        return name,'Uji ulang 30–60 menit • '+random.Random(str(d)).choice(items[:i+1]).strip()
    return name,items[i].strip()
import select,json
targets=['Filesystem L3','User dan permission L3','Proses L2','Service systemd L3','Jaringan L2','SSH L3','Log dan disk L2','Backup dan shell L2','Proyek mandiri tanpa solusi AI','Uji transfer di distro lain','Lab 1','Lab 2','Lab 3']
journal=['Gejala dan prediksi','Tiga hipotesis','Langkah dan hasil','Akar masalah','Hint (0–3) dan durasi','Pelajaran dalam bahasamu sendiri']
global_fields=['Lab 1url','Lab 2url','Lab 3url']
WITA = ZoneInfo("Asia/Makassar")
MODES = ('Normal','Minimum','Deadline','Libur')
LABELS = {'TA':'TA pagi','Lab':'Skill','follow':'TA lanjutan','Review':'Evaluasi malam'}
# Makassar, WITA. Mean of 365 daily times, AlAdhan method 20, 2026.
# Used only for reminder breaks. A date-specific override takes precedence.
PRAYER_AVERAGES = {'Subuh':'04:38','Zuhur':'12:02','Asar':'15:21','Maghrib':'18:06','Isya':'19:18'}
PRAYERS = tuple(PRAYER_AVERAGES)
MORNING = ('Stretching 5–10 menit','Riset ringan 15–20 menit')
TIME_PATTERN = r'(?:[01][0-9]|2[0-3]):[0-5][0-9]'
EVIDENCE = {'TA':'result','Lab':'proof','follow':'followResult'}

DEFAULTS = {'TA':'07:30','Lab':'10:00','Review':'20:30','follow':'14:00',
            'quietStart':'21:30','quietEnd':'07:00','days':'0,2,5'}
START = date(2026,12,28)
def clock():
    return datetime.now(WITA)

def setting(key):
    return get('setting:'+key) or DEFAULTS[key]

def ta_task(d):
    if d <= date(2026,12,31):
        return 'Siapkan dua ide masalah, satu jurnal pembanding dan pertanyaan untuk dosen.'
    if d == date(2027,1,1):
        return 'Catat satu langkah dari konsultasi. Kalau belum bertemu dosen, tulis satu calon masalah penelitian.'
    if d.year==2027 and d.month==1:
        return ('Tulis dua bidang yang menarik dan satu pertanyaan untuk masing-masing.',
                'Baca satu abstrak dan catat masalah yang diteliti.',
                'Bandingkan dua ide dari sisi data, alat dan waktu.',
                'Rangkum satu calon topik dan pertanyaan untuk dosen.',
                'Tinjau hasil bulan ini dan tentukan langkah berikutnya.')[min(4,(d.day-1)//7)]
    return 'Pilih satu langkah TA dan catat hasilnya.'

def skill_task(d):
    first = {2:'Siapkan VM dan catat hasil boot.',4:'Uji akses SSH ke VM dan catat hasilnya.',
             6:'Uji akses file dengan dua pengguna. Jelaskan pengaruh permission.'}
    if d.year==2027 and d.month==1 and d.day in first:
        return first[d.day]
    return topic(d)[1]

def snapshot(d):
    if get('plan',d):
        plan=json.loads(get('plan',d))
        if d>=clock().date() and not plan.get('customFocus') and not get('TAStarted',d) and not get('TA',d):
            plan['TA']=get('next',d-timedelta(days=1)).strip() or ta_task(d)
        return plan
    prev=d-timedelta(days=1)
    focus=get('next',prev).strip() or get('next').strip() or ta_task(d)
    if d==date(2027,1,1) and not get('next',prev):
        focus=ta_task(d)
    skill=str(d.weekday()) in setting('days').split(',')
    if db.execute("select 1 from log where k='skillResume' and day<? and v>? limit 1",(str(d),str(d))).fetchone():skill=False
    if d < START:
        skill=bool(get('Lab',d) or get('proof',d) or get('practiceLeft',d))
    plan={'TA':focus,'Lab':skill_task(d),'Review':'Catat hasil, hambatan dan satu langkah TA untuk besok.',
          'skill':skill,'hours':{k:setting(k) for k in LABELS},
          'mode':'Normal','order':['TA','Lab','Review']}
    return plan

def save_plan(d,plan):
    put('plan',json.dumps(plan,ensure_ascii=False),d)

def prayer_times(d):
    return {name:get('prayer:'+name,d) or PRAYER_AVERAGES[name] for name in PRAYERS}

def prayer_break(d,now):
    for name,hour in prayer_times(d).items():
        if not hour:continue
        start=datetime.fromisoformat(f'{d}T{hour}').replace(tzinfo=WITA)
        if start<=now<start+timedelta(minutes=30):return name
    return ''

def daily_order(d,plan):
    order=plan['order'].copy()
    if d>=START and 'follow' not in order:
        order.insert(order.index('Review'), 'follow')
    return order

def tasks(d,plan):
    mode=plan['mode']
    result=[]
    for key in daily_order(d,plan):
        if d<START and key=='Review':continue
        if mode=='Libur' or (mode=='Minimum' and key!='TA'):continue
        if key=='Lab' and (not plan['skill'] or mode=='Deadline'):continue
        phase=get('TAphase',d) or '1'
        minutes={'TA':15 if mode=='Minimum' else 5 if phase=='break' else 40,
                 'Lab':60,'follow':60,'Review':10}[key]
        desc=plan.get(key,'Lanjutkan pekerjaan pagi, baca satu jurnal atau rapikan catatan TA.')
        if key=='Lab':desc+=' · 50 menit praktik dan 10 menit jurnal.'
        if key=='TA' and mode!='Minimum' and phase=='break':desc='Istirahat sebentar sebelum sesi kedua.'
        if key=='TA' and mode!='Minimum' and phase=='2':desc='Sesi kedua. Lanjutkan fokus pagi dan simpan satu hasil.'
        if key=='TA' and mode=='Minimum':desc='Pilih satu langkah kecil. '+desc
        status=get(key+'Status',d) or ('done' if get(key,d)=='1' else 'planned')
        if get(key+'End',d):status='running'
        if status=='paused' and get(key+'Left',d)=='0':status='expired'
        if status in ('planned','paused','running','deferred','expired') and d<clock().date():status='missed'
        result.append(dict(key=key,title=LABELS[key],desc=desc,minutes=minutes,
                           status=status,hour=plan['hours'][key],until=get(key+'Until',d),
                           phase=phase if key=='TA' and mode!='Minimum' else '',
                           field=EVIDENCE.get(key,'review')))
    return result

def remaining(d,key,minutes):
    end=get(key+'End',d)
    if end:return max(0,int(float(end)-time.time()+0.999))
    return int(get(key+'Left',d) or minutes*60)

# Level 40 menahan notifikasi biasa (30) dan tetap mengizinkan yang kritis (60).
FOCUS_LEVEL = 40
focus_file = Path(os.environ.get('XDG_RUNTIME_DIR', folder)) / 'resolusi27-focus.json'

def dunst_level(level=None):
    args = ['dunstctl', 'get-pause-level'] if level is None else ['dunstctl', 'set-pause-level', str(level)]
    result = subprocess.run(args, capture_output=True, text=True, timeout=2, check=True)
    return int(result.stdout) if level is None else level

def sync_focus(today, current, check_level=False):
    # Baca timer hari ini meski pengguna sedang membuka riwayat atau agenda besok.
    ta_end = get('TAEnd', today)
    end = float(ta_end or get('followEnd', today) or 0)
    label = 'JEDA' if ta_end and get('TAphase', today) == 'break' else 'TA'
    same_session = end == current.get('end', 0) and label == current.get('label', 'TA')
    if same_session:
        if not check_level or not end or label == 'JEDA':
            return current
        level = dunst_level()
        if level == FOCUS_LEVEL and current.get('muted'):
            return current
        # Perubahan manual berlaku sampai sesi berikutnya.
        updated = dict(current, previous=None, muted=level >= FOCUS_LEVEL)
        if updated == current:
            return current

    else:
        previous = current.get('previous')
        if previous is not None and dunst_level() == FOCUS_LEVEL:
            dunst_level(previous)
        if not end:
            focus_file.unlink(missing_ok=True)
            return {}
        updated = dict(end=end, label=label, previous=None, muted=False)
        if label == 'TA':
            try:
                level = dunst_level()
                if level < FOCUS_LEVEL:
                    dunst_level(FOCUS_LEVEL)
                    updated['previous'] = level
                updated['muted'] = True
            except (OSError, ValueError, subprocess.SubprocessError) as exc:
                print(f'Dunst: {exc}', file=sys.stderr)
    temp = focus_file.with_suffix('.tmp')
    temp.write_text(json.dumps(updated))
    temp.replace(focus_file)
    return updated

def pause(d,key):
    if get(key+'End',d):
        put(key+'Left',str(remaining(d,key,0)),d)
        put(key+'End','',d)
        put(key+'Status','paused',d)

def advance_timer(d,key,plan):
    if key!='TA' or plan['mode']=='Minimum' or get('TAphase',d)=='2':
        pause(d,key)
        return
    phase='2' if get('TAphase',d)=='break' else 'break'
    put('TAphase',phase,d)
    put('TALeft','',d)
    put('TAEnd','',d)
    put('TAStatus','paused',d)

def handle(msg,d):
    op=msg['op']
    k=msg.get('key','')
    val=msg.get('value','')
    today=clock().date()
    if op=='note' and isinstance(val,str):
        if k in global_fields:put(k,val)
        elif k in journal+['proof','result','taQuestion','labPrediction','labExperiment','next','review','weekly','monthly','agenda','reason','followResult','followQuestion']:
            put(k,val,d)
        return
    if op=='toggle' and k in targets:
        put(k,'0' if get(k)=='1' else '1')
        return
    if d<today:return
    if op=='prayer' and k in PRAYERS and isinstance(val,str):
        if not val or re.fullmatch(TIME_PATTERN,val):put('prayer:'+k,val,d)
        return
    if op=='morning' and k in MORNING and d==today:
        put(k,'0' if get(k,d)=='1' else '1',d)
        return
    plan=snapshot(d)
    if op=='mode' and val in MODES:
        for key in LABELS:pause(d,key)
        plan['mode']=val
        if not get('TAStarted',d):put('TALeft','',d)
        if val=='Minimum' and get('TA',d)!='1':
            put('TALeft','900',d)
            put('TAphase','',d)
    elif op=='focus' and isinstance(val,str) and val.strip():
        plan['TA']=val.strip()
        plan['customFocus']=True
    elif op=='skill':
        plan['skill']=not plan['skill']
    elif op=='order' and k in LABELS:
        plan['priority']=k
        if k in plan['order']:
            plan['order'].remove(k)
            plan['order'].insert(0,k)
    elif op=='hour' and k in (*LABELS,'quietStart','quietEnd'):
        if not isinstance(val,str) or not re.fullmatch(r'(?:[01][0-9]|2[0-3]):[0-5][0-9]',val):return
        if k in ('quietStart','quietEnd'):put('setting:'+k,val)
        else:
            plan['hours'][k]=val
            if d==today:put('setting:'+k,val)
    elif op=='days' and isinstance(val,str) and val in '0123456' and len(val)==1:
        days=set(setting('days').split(','))-{''}
        days.symmetric_difference_update({val})
        put('setting:days',','.join(sorted(days)) or '-')
        plan['skill']=str(d.weekday()) in days
    elif op=='reminder' and k in LABELS:
        put('notify'+k,'0' if get('notify'+k)!='0' else '1')
    elif op=='deadline' and isinstance(val,str):
        target=date.fromisoformat(val)
        if target<=d:return
        plan['mode']='Deadline'
        pause(d,'Lab')
        dest=snapshot(target)
        dest['skill']=True
        for offset in range(1,(target-d).days):
            intermediate=d+timedelta(days=offset)
            if get('plan',intermediate):
                other=snapshot(intermediate)
                other['skill']=False
                save_plan(intermediate,other)
        save_plan(target,dest)
        put('skillResume',val,d)
    elif d==today and k in LABELS:
        task=next((t for t in tasks(d,plan) if t['key']==k),None)
        if not task:return
        if op=='advance' and k=='TA' and plan['mode']!='Minimum' and get('TAphase',d)!='2':
            advance_timer(d,k,plan)
        elif op=='timer':
            if get(k+'End',d):pause(d,k)
            else:
                for other in LABELS:pause(d,other)
                sec=remaining(d,k,task['minutes']) or 300
                put(k+'End',str(time.time()+sec),d)
                put(k+'Started',get(k+'Started',d) or clock().isoformat(),d)
                put(k+'Status','running',d)
                put(k+'Until','',d)
        elif op in ('done','skip','reset','later','resume'):
            pause(d,k)
            status={'done':'done','skip':'skipped','reset':'planned','later':'deferred','resume':'paused' if get(k+'Started',d) else 'planned'}[op]
            put(k+'Status',status,d)
            put(k,'1' if op=='done' else '0',d)
            put(k+'Until',str(time.time()+int(val)*60) if op=='later' else '',d)
            if op=='done':put(k+'Finished',clock().isoformat(),d)
            if op=='reset':
                put(k+'Left','',d)
                if k=='TA':put('TAphase','',d)
                put(k+'Finished','',d)
        else:return
    else:return
    save_plan(d,plan)

def evidence(d):
    return sum(get(k,d)=='1' and bool(get(field,d).strip()) for k,field in EVIDENCE.items())

def state(d):
    plan=snapshot(d)
    items=tasks(d,plan)
    active=next((t for t in items if t['status']=='running'),None)
    available=[t for t in items if t['status'] in ('planned','paused','expired')]
    if not active:active=next((t for t in available if t['key']==plan.get('priority')),None)
    if not active:active=next(iter(available),None)
    key=active['key'] if active else ''
    sec=remaining(d,key,active['minutes']) if key else 0
    rows=dict(db.execute("select k,v from log where day in ('*',?) order by day",(str(d),)))
    rows['next']=get('next',d)
    days=[d-timedelta(days=i) for i in range(6,-1,-1)]
    today=clock().date()
    return dict(day=str(d),today=d==today,future=d>today,mode=plan['mode'],focus=plan['TA'],
        prayer=prayer_times(d),prayerOverrides=[name for name in PRAYERS if get('prayer:'+name,d)],prayerBreak=prayer_break(d,clock()) if d==today else '',
        morning=MORNING,skill=plan['skill'],hours=plan['hours'],quietStart=setting('quietStart'),quietEnd=setting('quietEnd'),
        days=setting('days').split(','),enabled={k:get('notify'+k)!='0' for k in LABELS},
        resume=get('skillResume',d),items=items,key=key,seconds=sec,
        action='Jeda' if get(key+'End',d) else '+5 menit' if not sec else 'Lanjut' if get(key+'Left',d) else 'Mulai',
        stamp='Senin Selasa Rabu Kamis Jumat Sabtu Minggu'.split()[d.weekday()]+d.strftime('  ·  %d/%m/%Y'),
        upcomingAgenda=[dict(day=row[0],text=row[1]) for row in db.execute("select day,v from log where k='agenda' and day>=? and trim(v)<>'' order by day limit 3",(str(d),))],
        recovery=d==today and d>START and not get('TAStarted',d) and not get('TA',d) and plan['mode']=='Normal' and bool(get('plan',d-timedelta(days=1))) and not evidence(d-timedelta(days=1)) and snapshot(d-timedelta(days=1))['mode']!='Libur',
        trend=[dict(label="Sen Sel Rab Kam Jum Sab Min".split()[day.weekday()],n=evidence(day)) for day in days],
        count=evidence(d),week=sum(evidence(day) for day in days[-(d.weekday()+1):]),
        month=sum(evidence(d-timedelta(days=i)) for i in range(d.day)),
        values=rows,targets=targets,journal=journal,year=schedule(),name=topic(d)[0],task=topic(d)[1])
notifications={}
def notify(d,key,title,body):
    try:
        command=['notify-send','-a','Tracking','-t','30000','-h','string:x-dunst-stack-tag:tracking-'+key]
        if key!='summary':
            command+=['-A','15=Tunda 15 mnt','-A','30=Tunda 30 mnt','-A','60=Tunda 1 jam','-A','skip=Lewati']
        proc=subprocess.Popen(command+[title,body],stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,text=True)
        notifications[proc]=(d,key)
        return True
    except OSError as exc:
        print(exc,file=sys.stderr)
        return False

def reminders(now):
    d=now.date()
    plan=snapshot(d)
    items=tasks(d,plan)
    for proc,(day,key) in list(notifications.items()):
        if proc.poll() is None:continue
        del notifications[proc]
        action=proc.stdout.read().strip()
        if d!=day:continue
        if action in ('15','30','60','skip') and any(t['key']==key and t['status'] in ('planned','paused') for t in items):
            handle({'op':'skip' if action=='skip' else 'later','key':key,'value':action},d)
    hhmm=now.strftime('%H:%M')
    start,end=setting('quietStart'),setting('quietEnd')
    if (start<=hhmm<end if start<end else hhmm>=start or hhmm<end if start!=end else False):return
    if prayer_break(d,now) or any(t['status']=='running' for t in items):return
    pending=[]
    for task in items:
        key=task['key']
        if task['status'] not in ('planned','paused','deferred'):continue
        if task['status']=='deferred':
            if not task['until'] or float(task['until'])>now.timestamp():continue
            pending.append((key,task))
        elif get('notify'+key)!='0' and hhmm>=task['hour'] and not get('sent'+key,d):
            pending.append((key,task))

    if not pending:return
    if any(day==d and proc.poll() is None for proc,(day,_) in notifications.items()):return
    if now.timestamp()<float(get('nextAlert',d) or 0):return
    try:
        if subprocess.check_output(['dunstctl','is-paused'],text=True,timeout=2).strip()=='true':return
    except (OSError,subprocess.SubprocessError):return
    pending.sort(key=lambda pair: (pair[1]['status']!='deferred',pair[1]['hour']))
    stale=[task for _,task in pending if task['status']!='deferred' and
           now-datetime.fromisoformat(f"{d}T{task['hour']}").replace(tzinfo=WITA)>timedelta(minutes=60)]
    if len(stale)>1 and pending[0][1]['status']!='deferred':
        summary=' • '.join(task['hour']+' '+task['title'] for task in stale)
        if notify(d,'summary','Tracking · Jadwal yang terlewat',summary):
            for item in stale:put('sent'+item['key'],'1',d)
            put('nextAlert',str(now.timestamp()+120),d)
        return
    token,task=pending[0]
    key=task['key']
    body=task['desc']
    if key=='Review':
        tomorrow=d+timedelta(days=1)
        next_plan=snapshot(tomorrow)
        body='Besok • '+next_plan['TA']
        if next_plan['skill'] and next_plan['mode']=='Normal':body+='\nSkill • '+next_plan['Lab']
        if get('agenda',tomorrow):body+='\n'+get('agenda',tomorrow)
    if len(pending)>1:
        body='Juga menunggu • '+', '.join(t['title'] for _,t in pending[1:])+'\n'+body
    if notify(d,key,task['title']+' · '+str(task['minutes'])+' menit',body):
        if task['status']=='deferred':handle({'op':'resume','key':key},d)
        put('sent'+key,'1',d)
        put('nextAlert',str(now.timestamp()+120),d)

def run():
    today=view=clock().date()
    try:
        focus = json.loads(focus_file.read_text())
    except (OSError, ValueError):
        focus = {}
    next_level_check = 0
    last=None
    buf=b''
    while True:
        try:
            now=clock()
            if now.date()!=today:
                for key in LABELS:pause(today,key)
                today=view=now.date()
            if not get('plan',today):save_plan(today,snapshot(today))
            if get('lastDate')!=str(today):
                previous=get('lastDate')
                if previous and previous<str(today):
                    old=date.fromisoformat(previous)
                    for key in LABELS:pause(old,key)
                put('lastDate',str(today))
            for task in tasks(today,snapshot(today)):
                k=task['key']
                if task['status']=='running' and not remaining(today,k,task['minutes']):
                    advance_timer(today,k,snapshot(today))
            try:
                check_level = time.monotonic() >= next_level_check
                if check_level:
                    next_level_check = time.monotonic() + 10
                focus = sync_focus(today, focus, check_level)
            except (OSError, ValueError, subprocess.SubprocessError) as exc:
                print(f'Fokus: {exc}', file=sys.stderr)
            reminders(now)
            data=state(view)
            if data!=last:
                print(json.dumps(data),flush=True)
                last=data
        except (sqlite3.Error,ValueError,OSError) as exc:
            print(exc,file=sys.stderr)
        if not select.select([0],[],[],1)[0]:continue
        chunk=os.read(0,65536)
        if not chunk:return
        buf+=chunk
        while b'\n' in buf:
            line,buf=buf.split(b'\n',1)
            try:
                msg=json.loads(line)
                if msg['op']=='nav':
                    view=view+timedelta(days=int(msg['value'])) if msg['value'] else today
                else:handle(msg,date.fromisoformat(msg['day']))
            except (ValueError,KeyError,TypeError,OverflowError,sqlite3.Error) as exc:print(exc,file=sys.stderr)
if __name__=='__main__':run()
