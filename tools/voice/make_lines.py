# Voices the texts of localization/session.<lang>.po into assets/voice/<lang>/<KEY>.ogg.
#   GEMINI_ENV=<file with GEMINI_API_KEY> python tools/voice/make_lines.py [ru|en]
# Raw recordings stay in .godot/voice/raw: delete one there to record it again. Needs ffmpeg and faster-whisper.
import json, os, re, subprocess, sys, wave
from difflib import SequenceMatcher
from concurrent.futures import ThreadPoolExecutor
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gemini_voice as g
import numpy as np

ROOT = os.path.normpath(os.path.join(HERE, '..', '..'))
RAW = os.path.join(ROOT, '.godot', 'voice', 'raw')
MODEL = 'gemini-3.8-flash-lite-tts'
BATCH = 9
CHOSEN = 'c'
PHONE = 'ru-ru-concierge-1'
CALM = 'tired, quiet, matter-of-fact, talking to neighbourhood kids'
STYLES = {
    'TALK_WOKEN': 'sleepy mumble, just woken up, understated, no extra sighs or hums',
    'TALK_WOKEN_AGAIN': 'just woken up, sleepy, mildly annoyed',
    'TALK_HELLO': 'sleepy, friendly, understated, no extra sighs or hums',
    'TALK_OFFER': 'quietly pleased, plain',
    'TALK_TRADED': 'touched, grateful, quiet',
    'TALK_BYE': 'quiet, kind, dry, no extra hums',
    'TALK_UPSET': 'tired and short, flat, understated',
    'TALK_NIGHT': 'lowered voice, uneasy, serious',
    'TALK_ALONE': 'thoughtful, quiet, a little uneasy at the end',
    'TALK_STEPPED': 'grumbling, plain, not acted',
    'TALK_HIT': 'grumbling, plain, not acted',
    'TALK_LOUD': 'grumpy, half asleep',
    'TALK_SIREN': 'startled awake, grumbling, half joking, not shouting',
    'EVENT_LINE': 'flat, distant, tired duty officer reporting by phone',
}
LEVEL = 'silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.05,areverse,silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.12,areverse'
VOICE = LEVEL + ',highpass=f=70,loudnorm=I=-19:TP=-2:LRA=9,aresample=44100'
LINE = LEVEL + ',highpass=f=350:p=2,lowpass=f=2900:p=2,acrusher=bits=9:mix=0.25,loudnorm=I=-24:TP=-3,aresample=44100'


def texts(lang):
    source = open(os.path.join(ROOT, 'localization', 'session.%s.po' % lang), encoding='utf-8').read()
    found = dict(re.findall(r'msgid "([^"]+)"\nmsgstr "((?:[^"\\]|\\.)*)"', source))
    skip = ('TALK_START', 'TALK_WAKE', 'TALK_TEAM')
    return {key: text.strip('«»“”') for key, text in found.items() if key == 'EVENT_LINE' or (key.startswith('TALK_') and key not in skip)}


def lines(lang):
    return [(key, text) for key, text in texts(lang).items() if key != 'EVENT_LINE']


def batches(lang):
    # The first 26 lines were recorded as 9 + 9 + 8; later ones follow by nine, so old recordings stay valid.
    all_lines = lines(lang)
    return [all_lines[:9], all_lines[9:18], all_lines[18:26]] + [all_lines[i:i + BATCH] for i in range(26, len(all_lines), BATCH)]


def record(lang, number):
    raw = os.path.join(RAW, '%s%s.wav' % (lang, number))
    if os.path.exists(raw):
        return
    if number == 'phone':
        takes, voice = [('EVENT_LINE', texts(lang)['EVENT_LINE'])], PHONE
    else:
        takes, voice = batches(lang)[number], json.load(open(os.path.join(HERE, 'voices.json')))[CHOSEN]
    sound = g.speak(voice, [(text, STYLES.get(key, CALM)) for key, text in takes], MODEL)
    open(raw, 'wb').write(sound)
    print('recorded', lang, number, flush=True)


def save(lang, key, raw, start, end, effect):
    out = os.path.join(ROOT, 'assets', 'voice', lang)
    os.makedirs(out, exist_ok=True)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-ss', str(start), '-to', str(end), '-i', raw, '-af', effect, '-ac', '1', '-c:a', 'libvorbis', '-q:a', '5', os.path.join(out, key + '.ogg')], check=True)


def quiet(raw):
    with wave.open(raw, 'rb') as w:
        rate, sound = w.getframerate(), np.frombuffer(w.readframes(w.getnframes()), np.int16) / 32768.0
    step = rate // 50
    still = [np.sqrt((sound[i:i + step] ** 2).mean()) < 0.006 for i in range(0, len(sound) - step, step)] + [False]
    gaps, begin = [], None
    for i, silent in enumerate(still):
        if silent and begin is None:
            begin = i
        elif not silent and begin is not None:
            gaps.append((begin / 50, i / 50)); begin = None
    return gaps, len(sound) / rate


def cut(lang, number, model):
    """Finds where each line ends by its words, then cuts in the longest silence nearby."""
    raw = os.path.join(RAW, '%s%s.wav' % (lang, number))
    takes = batches(lang)[number]
    plain = lambda text: re.sub(r'[^\w]', '', text.lower().replace('ё', 'е'))
    heard, times = '', []
    for part in model.transcribe(raw, language=lang, word_timestamps=True, beam_size=3)[0]:
        for word in part.words:
            text = plain(word.word)
            heard += text
            times += [word.start + (word.end - word.start) * (i + 1) / max(len(text), 1) for i in range(len(text))]
    wanted, ends = '', []
    for _, text in takes:
        wanted += plain(text); ends.append(len(wanted))
    match = {}
    for block in SequenceMatcher(None, wanted, heard, False).get_matching_blocks():
        for i in range(block.size):
            match[block.a + i] = times[block.b + i]
    gaps, length = quiet(raw)
    edges = [0.0]
    for end in ends[:-1]:
        last, first = max(i for i in match if i < end), min(i for i in match if i >= end)
        before, after = match[last], match[first]
        near = [gap for gap in gaps if gap[1] > before - 0.1 and gap[0] < after + 0.1 and gap[0] >= edges[-1]]
        longest = max(gap[1] - gap[0] for gap in near)
        long = [gap for gap in near if gap[1] - gap[0] > longest * 0.6]
        # A short word may stay unrecognised: it belongs to the line whose edge has no match.
        best = long[-1] if last < end - 1 else long[0] if first > end else max(near, key=lambda gap: gap[1] - gap[0])
        edges.append((best[0] + best[1]) / 2)
    edges.append(length)
    for i, (key, _) in enumerate(takes):
        save(lang, key, raw, edges[i], edges[i + 1], VOICE)


def main():
    os.makedirs(RAW, exist_ok=True)
    jobs = [(lang, number) for lang in (sys.argv[1:] or ('ru', 'en')) for number in list(range(len(batches(lang)))) + ['phone']]
    with ThreadPoolExecutor(3) as pool:
        list(pool.map(lambda job: record(*job), jobs))
    from faster_whisper import WhisperModel
    model = WhisperModel('small', device='cpu', compute_type='int8', cpu_threads=8)
    for lang, number in jobs:
        if number == 'phone':
            save(lang, 'EVENT_LINE', os.path.join(RAW, lang + 'phone.wav'), 0, 60, LINE)
        else:
            cut(lang, number, model)


main()
