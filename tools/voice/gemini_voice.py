# Gemini text-to-speech over REST. The key is read from the file named in GEMINI_ENV and never stored here.
import base64, json, os, re, time, urllib.error, urllib.request
BASE = 'https://generativelanguage.googleapis.com/v1beta/'
MODEL = 'gemini-3.8-flash-tts'


def _key():
    if os.environ.get('GEMINI_API_KEY'):
        return os.environ['GEMINI_API_KEY']
    return re.search(r'GEMINI_API_KEY=["\']?([^\s"\']+)', open(os.environ['GEMINI_ENV'], encoding='utf-8').read())[1]


def call(path, body):
    for attempt in range(4):
        request = urllib.request.Request(BASE + path, data=json.dumps(body).encode(), headers={'Content-Type': 'application/json', 'x-goog-api-key': _key()})
        try:
            return json.load(urllib.request.urlopen(request, timeout=90))
        except urllib.error.HTTPError as error:
            text = error.read().decode()[:500].replace(_key(), '<key>')
            if error.code not in (429, 500, 503) or attempt == 3:
                raise SystemExit('HTTP %s %s' % (error.code, text))
            time.sleep(8 * (attempt + 1))


def design(name, language, text):
    made = call('voices', {'store': True, 'voice': {'model': MODEL, 'type': 'prompted', 'display_name': name, 'gender': 'male', 'language_code': language, 'prompted': {'input': text}}})
    return made['id']


def _audio(node):
    if isinstance(node, dict):
        if node.get('type') == 'audio' and node.get('data'):
            return node['data']
        node = list(node.values())
    if isinstance(node, list):
        for part in node:
            found = _audio(part)
            if found:
                return found


def speak(voice, lines, model=MODEL):
    """One recording of several (text, style) lines, with a long pause after each: the free key allows ten requests a day."""
    parts = [{'type': 'text', 'text': text + (' <long pause>' if len(lines) > 1 else ''), 'annotations': [{'type': 'speech_metadata', 'style': style}]} for text, style in lines]
    answer = call('interactions', {'model': model, 'input': [{'type': 'user_input', 'content': parts}], 'response_format': {'type': 'audio'}, 'generation_config': {'speech_config': [{'voice': voice}]}})
    data = _audio(answer)
    if not data:
        raise SystemExit('no audio: ' + json.dumps(answer)[:400])
    return base64.b64decode(data)
