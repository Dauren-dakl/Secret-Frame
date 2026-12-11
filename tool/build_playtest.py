"""Bundle the offline playtest, its three languages and local character art."""
import base64
import json
from pathlib import Path

root = Path(__file__).resolve().parents[1]

def image_uri(path, subtype):
    encoded = base64.b64encode(path.read_bytes()).decode('ascii')
    return f'data:image/{subtype};base64,{encoded}'

game = json.loads((root / 'assets/game.json').read_text(encoding='utf8'))
for character in game['characters']:
    character['image'] = image_uri(root / character['image'], 'webp')
languages = (root / 'assets/languages.json').read_text(encoding='utf8')
template = (root / 'playtest/template.html').read_text(encoding='utf8')
html = (template.replace('__DECK__', json.dumps(game, ensure_ascii=False))
        .replace('__LANGUAGES__', languages)
        .replace('__PATTERN__', image_uri(root / 'assets/design/pattern.png', 'png')))
(root / 'playtest/Secret_Frame.html').write_text(html, encoding='utf8')
