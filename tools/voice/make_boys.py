# Voices the lines of the four classmates into assets/voice/<lang>/boy<n>/<KEY>.ogg.
#   GEMINI_ENV=<file with GEMINI_API_KEY> python tools/voice/make_boys.py [ru|en] [0..3]
# The voices are invented young adults (nineteen to twenty-one), as is usual for dubbing schoolboys: see voices.json, boy0..boy3.
# Raw recordings stay in .godot/voice/raw. Needs ffmpeg and faster-whisper.
import json, os, re, sys, time
HERE = os.path.dirname(os.path.abspath(__file__))
source = open(os.path.join(HERE, 'make_lines.py'), encoding='utf-8').read()
exec(source[:source.index('\ndef main()')])

CALM = 'casual, low voice, talking to friends in a dark cellar, not acted'
MOOD = {
    'BOY_CALL': 'firm, calling out to friends nearby, half joking', 'BOY_WHO': 'wary, tense, quiet', 'BOY_ME': 'annoyed, squinting',
    'BOY_GONE': 'stunned, almost whispering', 'BOY_OOPS': 'guilty, scared, quiet', 'BOY_HEAVY': 'straining, out of breath',
    'BOY_LIGHT': 'pleased, relieved', 'BOY_HEARD': 'whispering, alarmed', 'BOY_FIND': 'pleased, quiet', 'BOY_COLD': 'disgusted, quiet',
    'BOY_NUM_5': 'very quiet, flat, distant, no emotion at all',
}


def texts(lang):
    source = open(os.path.join(ROOT, 'localization', 'session.%s.po' % lang), encoding='utf-8').read()
    found = dict(re.findall(r'msgid "([^"]+)"\nmsgstr "((?:[^"\\]|\\.)*)"', source))
    return {key: text for key, text in found.items() if (key.startswith('BOY_') and not key.startswith('BOY_NAME')) or (key.startswith('ASK_') and key != 'ASK_WHO')}


def lines(lang):
    return list(texts(lang).items())


class Takes(list):
    # cut() names a recording by its file: '_boy2_0' is the first batch.
    def __getitem__(self, number):
        return list.__getitem__(self, int(str(number)[-1]))


def batches(lang):
    # Short words are cut out badly when they stand together: the numbers go between longer lines.
    # One recording holds everything a boy says: the free key allows ten recordings a day.
    short = [row for row in lines(lang) if row[0].startswith('BOY_NUM')]
    mixed = []
    for row in lines(lang):
        if not row[0].startswith('BOY_NUM'):
            mixed.append(row)
            if short and len(mixed) % 4 == 2:
                mixed.append(short.pop(0))
    return Takes([mixed])


def save(lang, key, raw, start, end, effect):
    boy = re.search(r'boy(\d)', raw)[1]
    out = os.path.join(ROOT, 'assets', 'voice', lang, 'boy' + boy)
    os.makedirs(out, exist_ok=True)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-ss', str(start), '-to', str(end), '-i', raw, '-af', effect, '-ac', '1', '-c:a', 'libvorbis', '-q:a', '4', os.path.join(out, key + '.ogg')], check=True)


def record_boy(lang, boy, number):
    raw = os.path.join(RAW, '%s_boy%d_%d.wav' % (lang, boy, number))
    if os.path.exists(raw):
        return
    voice = json.load(open(os.path.join(HERE, 'voices.json')))['boy%d' % boy]
    sound = g.speak(voice, [(text, MOOD.get(key, CALM)) for key, text in batches(lang)[number]], g.MODEL)
    open(raw, 'wb').write(sound)
    print('recorded', lang, boy, number, flush=True)


if __name__ == '__main__':
    os.makedirs(RAW, exist_ok=True)
    langs = [a for a in sys.argv[1:] if a in ('ru', 'en')] or ['ru', 'en']
    boys = [int(a) for a in sys.argv[1:] if a.isdigit()] or [0, 1, 2, 3]
    jobs = [(lang, boy, number) for lang in langs for boy in boys for number in (0,)]
    # The free key allows three recordings a minute: one after another, without hurry.
    for lang, boy, number in jobs:
        if not os.path.exists(os.path.join(RAW, '%s_boy%d_%d.wav' % (lang, boy, number))):
            record_boy(lang, boy, number)
            time.sleep(21)
    if '--record' in sys.argv:
        sys.exit()
    from faster_whisper import WhisperModel
    model = WhisperModel('small', device='cpu', compute_type='int8', cpu_threads=6)
    for lang, boy, number in jobs:
        try:
            cut(lang, '_boy%d_%d' % (boy, number), model)
        except Exception as error:
            print('FAILED', lang, boy, number, repr(error)[:200])
