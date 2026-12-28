"""Build an installable GuildCraft ZIP from an explicit file list (Python 3.9+)."""
import argparse
import hashlib
from pathlib import Path
import re
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]


def build(output, tag=None):
    toc = (ROOT / 'GuildCraft.toc').read_text(encoding='utf-8-sig')
    match = re.search(r'^## Version: (\d+\.\d+\.\d+(?:-test\.\d+)?)\s*$', toc, re.MULTILINE)
    if not match:
        raise ValueError('The TOC must contain a release version or a numbered test build')
    version = match.group(1)
    if tag and tag != 'v' + version:
        raise ValueError('Release tag does not match the TOC version')
    core = (ROOT / 'Core.lua').read_text(encoding='utf-8-sig')
    if not re.search(r'\bversion\s*=\s*"' + re.escape(version) + '"', core):
        raise ValueError('Core.lua and the TOC have different versions')
    files = ['GuildCraft.toc', 'README.md', 'CHANGELOG.md', 'docs/BRIDGE_API.md', 'docs/RECIPE_SKILLS.md', 'docs/LOOTCODEX.md', 'docs/SPECIALIZATIONS.md',
             'tools/export_savedvariables.py']
    files.extend(line.strip() for line in toc.splitlines() if line.strip().endswith('.lua'))
    for name in files:
        path = ROOT / name
        if not path.resolve().is_relative_to(ROOT) or not path.is_file():
            raise ValueError('Missing or unsafe package file: ' + name)
    output.mkdir(parents=True, exist_ok=True)
    archive_path = output / ('GuildCraft-' + version + '.zip')
    with ZipFile(archive_path, 'w', ZIP_DEFLATED) as archive:
        for name in files:
            archive.write(ROOT / name, 'GuildCraft/' + name)
    with ZipFile(archive_path) as archive:
        if archive.testzip() is not None:
            raise ValueError('ZIP integrity check failed')
        for name in files:
            if archive.read('GuildCraft/' + name) != (ROOT / name).read_bytes():
                raise ValueError('Packaged file mismatch: ' + name)
    checksum = hashlib.sha256(archive_path.read_bytes()).hexdigest()
    archive_path.with_suffix('.zip.sha256').write_text(
        checksum + '  ' + archive_path.name + '\n', encoding='ascii')
    print(str(archive_path) + ' (' + str(len(files)) + ' verified files)')
    return archive_path


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, default=ROOT / 'dist')
    parser.add_argument('--tag', help='Expected Git tag, e.g. v0.5.2')
    args = parser.parse_args()
    build(args.output, args.tag)
