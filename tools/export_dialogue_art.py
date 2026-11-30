"""Export authored UI layers without flattening the PSD's hidden background."""
import argparse
import hashlib
import json
from pathlib import Path

from psd_tools import PSDImage

parser = argparse.ArgumentParser()
parser.add_argument('source', type=Path)
parser.add_argument('--output', type=Path, default=Path(__file__).resolve().parents[1] / 'assets/UI/folio')
args = parser.parse_args()
psd = PSDImage.open(args.source)
assert psd.size == (1920, 1080), 'The export regions belong to the supplied 1920×1080 design.'
groups = {layer.name: layer for layer in psd if layer.is_group()}
regions = {
    'dialogue_paper.png': ('文本栏', (0, 700, 1920, 1080)),
    # Only the exposed top of the ticket is visible above the dialogue paper.
    'name_ticket.png': ('姓名栏', (75, 639, 557, 716)),
    'button_ticket.png': ('姓名栏', (205, 639, 557, 716)),
    'bookmarks.png': ('标签', (1705, 703, 1850, 1001)),
}
args.output.mkdir(parents=True, exist_ok=True)
for filename, (group, region) in regions.items():
    image = groups[group].composite(force=True, alpha=0)
    image.crop(region).save(args.output / filename)
(args.output / 'source.json').write_text(json.dumps({
    'source': args.source.name,
    'sha256': hashlib.sha256(args.source.read_bytes()).hexdigest(),
    'canvas': list(psd.size),
    'exports': {name: {'layer': layer, 'region': region} for name, (layer, region) in regions.items()},
}, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
print(f'Exported {len(regions)} authored graphics to {args.output}')
